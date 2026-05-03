const functions = require('firebase-functions');
const admin = require('firebase-admin');

admin.initializeApp();

exports.sendNotificationOnMessage = functions.firestore
    .document('messages/{msgId}')
    .onCreate(async (snap, context) => {
        const messageData = snap.data();

        // Assuming messages have receiver_id, title, and body
        const receiverId = messageData.receiver_id;
        const title = messageData.title || 'New HR Alert';
        const body = messageData.body || 'You have received a new message.';
        const type = messageData.type || 'alert';
        const msgId = context.params.msgId;

        if (!receiverId) {
            console.log('No receiver_id found for message:', msgId);
            return null;
        }

        try {
            // Fetch the user's FCM token
            const userDoc = await admin.firestore().collection('users').doc(receiverId).get();

            if (!userDoc.exists) {
                console.log('User document not found for receiver:', receiverId);
                return null;
            }

            const userData = userDoc.data();
            const fcmToken = userData.fcm_token;

            if (!fcmToken) {
                console.log('No FCM token found for user:', receiverId);
                return null;
            }

            // Construct push notification payload
            const payload = {
                notification: {
                    title: title,
                    body: body,
                },
                data: {
                    messageId: msgId,
                    type: type,
                }
            };

            // Send to the device
            const response = await admin.messaging().sendToDevice(fcmToken, payload);
            console.log('Successfully sent message:', response);

            return response;

        } catch (error) {
            console.error('Error sending notification:', error);
            return null;
        }
    });

// Need to make sure the end of the file doesn't have duplicate exports or missing brackets.


exports.assignTenantClaim = functions.https.onCall(async (data, context) => {
    // Check if the user is authenticated.
    if (!context.auth) {
        throw new functions.https.HttpsError(
            'unauthenticated',
            'You must be signed in to assign a tenant ID.'
        );
    }

    const uid = context.auth.uid;
    const requestedTenantId = data.tenantId;
    const isOwner = data.isOwner; // Tells us if they are creating the org

    if (!requestedTenantId) {
        throw new functions.https.HttpsError(
            'invalid-argument',
            'The function must be called with a "tenantId" argument.'
        );
    }

    try {
        // Here we could verify if the user is genuinely allowed to join this tenant.
        // For example, checking if the tenant exists, or if they have the correct invite code.
        // For now, based on the flow, we assume the client validated the invite code or just created the org.

        const newClaims = {
            tenant_id: requestedTenantId,
        };

        // Add an admin role if they created it
        if (isOwner) {
            newClaims.role = 'Admin';
        }

        // Apply the custom claim to the user
        await admin.auth().setCustomUserClaims(uid, newClaims);

        return {
            success: true,
            message: `Successfully assigned tenant_id ${requestedTenantId} to user ${uid}`
        };
    } catch (error) {
        console.error('Error setting custom claims:', error);
        throw new functions.https.HttpsError(
            'internal',
            'Failed to assign tenant ID due to an internal error.'
        );
    }
});

exports.createEmployeeAccount = functions.https.onCall(async (data, context) => {
    // Check if the user is authenticated.
    if (!context.auth) {
        throw new functions.https.HttpsError(
            'unauthenticated',
            'You must be signed in to create an employee account.'
        );
    }

    const uid = context.auth.uid;

    try {
        // Validate caller permissions
        const callerRecord = await admin.auth().getUser(uid);
        const callerClaims = callerRecord.customClaims || {};

        if (callerClaims.role !== 'Admin' && callerClaims.role !== 'HR') {
            throw new functions.https.HttpsError(
                'permission-denied',
                'Only Admins or HR can create employee accounts.'
            );
        }

        const employeeData = data.employee;
        if (!employeeData || !employeeData.email || !employeeData.firstName || !employeeData.lastName) {
            throw new functions.https.HttpsError(
                'invalid-argument',
                'Missing required employee details (email, firstName, lastName).'
            );
        }

        const tenantId = data.tenantId || callerClaims.tenant_id;
        const role = data.role || 'EMPLOYEE';

        // Generate password
        const generatedPassword = Math.random().toString(36).slice(-8) + Math.random().toString(36).toUpperCase().slice(-4) + '1!';

        // Create user
        const newAuthUser = await admin.auth().createUser({
            email: employeeData.email,
            password: generatedPassword,
            displayName: `${employeeData.firstName} ${employeeData.lastName}`
        });

        // Set custom claims
        await admin.auth().setCustomUserClaims(newAuthUser.uid, {
            tenant_id: tenantId,
            role: role
        });

        // Create Firestore user document
        await admin.firestore().collection('users').doc(newAuthUser.uid).set({
            uid: newAuthUser.uid,
            first_name: employeeData.firstName,
            last_name: employeeData.lastName,
            email: employeeData.email,
            role: role,
            designation: employeeData.designation || '',
            phone: employeeData.phone || '',
            tenant_id: tenantId,
            must_change_password: true,
            created_at: admin.firestore.FieldValue.serverTimestamp(),
            updated_at: admin.firestore.FieldValue.serverTimestamp()
        });

        return {
            success: true,
            uid: newAuthUser.uid,
            password: generatedPassword
        };

    } catch (error) {
        console.error('Error creating employee account:', error);

        let message = 'Failed to create employee account.';
        if (error.code === 'auth/email-already-exists') {
            message = 'The provided email is already in use by an existing user.';
        }

        throw new functions.https.HttpsError(
            'internal',
            message
        );
    }
});
