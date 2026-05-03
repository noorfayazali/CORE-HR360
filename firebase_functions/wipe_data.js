const admin = require('firebase-admin');

// Ensure correct service account or default credentials
// Using GOOGLE_APPLICATION_CREDENTIALS if set, or application default
admin.initializeApp({
  projectId: "core-hr360-858b2" // From previous logs: project_id=core-hr360-858b2
});

const db = admin.firestore();
const auth = admin.auth();

async function deleteQueryBatch(db, query, resolve) {
  const snapshot = await query.get();

  const batchSize = snapshot.size;
  if (batchSize === 0) {
    // When there are no documents left, we are done
    resolve();
    return;
  }

  // Delete documents in a batch
  const batch = db.batch();
  snapshot.docs.forEach((doc) => {
    batch.delete(doc.ref);
  });
  await batch.commit();

  // Recurse on the next process tick, to avoid
  // exploding the stack.
  process.nextTick(() => {
    deleteQueryBatch(db, query, resolve);
  });
}

async function deleteCollection(db, collectionPath, batchSize) {
  const collectionRef = db.collection(collectionPath);
  const query = collectionRef.orderBy('__name__').limit(batchSize);

  return new Promise((resolve, reject) => {
    deleteQueryBatch(db, query, resolve).catch(reject);
  });
}

async function wipeFirestore() {
  console.log("Wiping Firestore collections...");
  const collections = ['users', 'employees', 'companies', 'messages', 'leaves', 'leave_requests', 'leave_types'];
  for (const coll of collections) {
    console.log(`Deleting collection: ${coll}`);
    await deleteCollection(db, coll, 100);
  }
}

async function wipeAuth() {
  console.log("Wiping Firebase Auth Users...");
  
  let nextPageToken;
  do {
    const listUsersResult = await auth.listUsers(1000, nextPageToken);
    const uids = listUsersResult.users.map((userRecord) => userRecord.uid);
    if (uids.length > 0) {
      const deleteUsersResult = await auth.deleteUsers(uids);
      console.log(`Successfully deleted ${deleteUsersResult.successCount} users.`);
      console.log(`Failed to delete ${deleteUsersResult.failureCount} users.`);
      deleteUsersResult.errors.forEach((err) => {
        console.log(err.error.toJSON());
      });
    }
    nextPageToken = listUsersResult.pageToken;
  } while (nextPageToken);
}

async function main() {
  try {
    await wipeFirestore();
    await wipeAuth();
    console.log("Wipe complete!");
    process.exit(0);
  } catch (err) {
    console.error("Error wiping data:", err);
    process.exit(1);
  }
}

main();
