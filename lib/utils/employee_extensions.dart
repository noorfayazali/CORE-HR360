import 'package:hr360/models/employee_json_serializable.dart';

extension EmployeeExtensions on Employee {
  String? get phone => phoneNumber;
  
  String get joinDate => joiningDate.toString();
  
  String? get managerName => managerId;
  
  String? get location => address;
  
  String? get emergencyContact => emergencyContactPhone;
}
