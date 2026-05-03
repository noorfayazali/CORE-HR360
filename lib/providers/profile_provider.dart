import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hr360/models/employee_json_serializable.dart';
import 'package:hr360/services/profile_service.dart';

// StateNotifier for managing profile state
class ProfileNotifier extends StateNotifier<AsyncValue<Employee>> {
  final ProfileService _profileService;
  
  ProfileNotifier(this._profileService) : super(const AsyncValue.loading());

  Future<void> loadProfile() async {
    try {
      state = const AsyncValue.loading();
       final employee = await _profileService.getCurrentUserProfile();
       if (employee != null) {
         // Create Employee mapping manually since we have the User model
         final emp = Employee(
            id: employee.id,
            userId: employee.id,
            employeeId: employee.tenantId ?? '',
            firstName: employee.firstName,
            lastName: employee.lastName,
            email: employee.email,
            phoneNumber: employee.phoneNumber ?? '',
            dateOfBirth: DateTime.now(),
            gender: 'Unknown',
            maritalStatus: MaritalStatus.single, // Or appropriate enum value, e.g., 'Unknown' usually maps to single or other if defined
            address: '',
            city: '',
            state: '',
            postalCode: '',
            country: '',
            department: '',
            designation: '',
            joiningDate: employee.createdAt,
            employmentType: EmploymentType.fullTime, // Or appropriate enum value
            salary: 0.0,
            createdAt: employee.createdAt,
            updatedAt: employee.createdAt, // fallback if lastLogin is missing
            personalDetails: {},
            emergencyContactName: '',
            emergencyContactPhone: '',
         );
         state = AsyncValue.data(emp);
       } else {
         state = AsyncValue.error('Profile not found', StackTrace.current);
       }
    } catch (e, stack) {
      state = AsyncValue.error(e, stack);
    }
  }

  Future<void> updateProfile({
    required String firstName,
    required String lastName,
    required String email,
    required String phone,
    required String department,
    required String designation,
  }) async {
    try {
      final currentEmployee = state.value;
      if (currentEmployee == null) return;

      // Create updated employee manually since copyWith might not exist
      final updatedEmployee = Employee(
        id: currentEmployee.id,
        userId: currentEmployee.userId,
        employeeId: currentEmployee.employeeId,
        firstName: firstName,
        lastName: lastName,
        email: email,
        phoneNumber: phone,
        dateOfBirth: currentEmployee.dateOfBirth,
        gender: currentEmployee.gender,
        maritalStatus: currentEmployee.maritalStatus,
        address: currentEmployee.address,
        city: currentEmployee.city,
        state: currentEmployee.state,
        postalCode: currentEmployee.postalCode,
        country: currentEmployee.country,
        department: department,
        designation: designation,
        joiningDate: currentEmployee.joiningDate,
        employmentType: currentEmployee.employmentType,
        salary: currentEmployee.salary,
        createdAt: currentEmployee.createdAt,
        updatedAt: DateTime.now(),
        personalDetails: currentEmployee.personalDetails,
        emergencyContactName: currentEmployee.emergencyContactName,
        emergencyContactPhone: currentEmployee.emergencyContactPhone,
      );

      state = const AsyncValue.loading();
      
      // Call ProfileService's update profile logic
      final success = await _profileService.updateProfile(
         firstName: firstName,
         lastName: lastName,
         phone: phone,
      );
      
      if (success) {
        state = AsyncValue.data(updatedEmployee);
      } else {
        state = AsyncValue.error('Failed to update profile', StackTrace.current);
      }
    } catch (e, stack) {
      state = AsyncValue.error(e, stack);
    }
  }
}

// Provider definition
final profileProvider = StateNotifierProvider<ProfileNotifier, AsyncValue<Employee>>((ref) {
  final profileService = ref.watch(profileServiceProvider);
  return ProfileNotifier(profileService);
});

// Service provider
final profileServiceProvider = Provider<ProfileService>((ref) {
  return ProfileService();
});

// Database service provider (Deprecated/Removed for this context)
// final databaseServiceProvider = Provider<UnifiedDatabaseService>((ref) {
//   return UnifiedDatabaseService();
// });
