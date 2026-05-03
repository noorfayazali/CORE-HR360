import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:hr360/services/auth_service.dart';
import 'package:hr360/models/user.dart';
import 'package:hr360/routes/app_routes.dart';

class RegistrationScreen extends StatefulWidget {
  const RegistrationScreen({super.key});

  @override
  State<RegistrationScreen> createState() => _RegistrationScreenState();
}

class _RegistrationScreenState extends State<RegistrationScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();
  final _firstNameController = TextEditingController();
  final _lastNameController = TextEditingController();
  final _collegeNameController = TextEditingController();
  final _rollNumberController = TextEditingController();
  final _branchController = TextEditingController();
  
  // SaaS tenant fields
  final _companyNameController = TextEditingController();
  final _inviteCodeController = TextEditingController();

  bool _isCreatingCompany = true;

  bool _isLoading = false;
  bool _obscurePassword = true;
  bool _obscureConfirmPassword = true;
  UserRole _selectedRole = UserRole.employee;
  String _targetModule = 'enterprise';

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final args = ModalRoute.of(context)?.settings.arguments;
    debugPrint('RegistrationScreen: didChangeDependencies args: $args (${args.runtimeType})');
    
    if (args != null && args is Map) {
      if (args.containsKey('targetModule')) {
        setState(() {
          _targetModule = args['targetModule'].toString();
          if (_targetModule == 'college') {
            _selectedRole = UserRole.candidate;
          }
        });
      }
    }
  }

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    _firstNameController.dispose();
    _lastNameController.dispose();
    _collegeNameController.dispose();
    _rollNumberController.dispose();
    _branchController.dispose();
    _companyNameController.dispose();
    _inviteCodeController.dispose();
    super.dispose();
  }

  Future<void> _handleRegistration() async {
    if (!_formKey.currentState!.validate()) return;

    // Hide keyboard
    FocusScope.of(context).unfocus();

    setState(() => _isLoading = true);

    try {
      final authService = Provider.of<AuthService>(context, listen: false);
      
      // Ensure auth service is initialized
      await authService.initialize();
      
      // Attempting to register user...
      final success = await authService.register(
        _emailController.text.trim(),
        _passwordController.text,
        _firstNameController.text.trim(),
        _lastNameController.text.trim(),
        _selectedRole,
        collegeName: _targetModule == 'college' ? _collegeNameController.text.trim() : null,
        rollNumber: _targetModule == 'college' ? _rollNumberController.text.trim() : null,
        branch: _targetModule == 'college' ? _branchController.text.trim() : null,
        companyName: _targetModule != 'college' && _isCreatingCompany ? _companyNameController.text.trim() : null,
        inviteCode: _targetModule != 'college' && !_isCreatingCompany ? _inviteCodeController.text.trim() : null,
      );

      if (!mounted) return;
      
      setState(() => _isLoading = false);

      if (success != null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Account created successfully!'),
            backgroundColor: Colors.green,
          ),
        );
        
        // Navigate to main screen after brief delay
        await Future.delayed(const Duration(seconds: 1));
        
        if (!mounted) return;
        if (!mounted) return;
        
        if (_targetModule == 'college') {
           Navigator.of(context).pushReplacementNamed(AppRoutes.collegeDashboard);
        } else {
           Navigator.of(context).pushReplacementNamed(AppRoutes.main);
        }
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Registration failed. Please try again.'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } catch (e) {
      if (!mounted) return;
      
      setState(() => _isLoading = false);
      
      String errorMessage = e.toString().replaceFirst('Exception: ', '');
      
      // Provide more user-friendly error messages
      if (errorMessage.contains('Email already registered')) {
        errorMessage = 'This email is already registered. Please use a different email or try logging in.';
      } else if (errorMessage.contains('Database is null')) {
        errorMessage = 'Unable to connect to database. Please restart the app and try again.';
      } else if (errorMessage.contains('UNIQUE constraint failed')) {
        errorMessage = 'This email is already registered. Please use a different email.';
      }
      
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(errorMessage),
          backgroundColor: Colors.red,
          duration: const Duration(seconds: 4),
        ),
      );
    }
  }

  String? _validatePassword(String? value) {
    if (value == null || value.isEmpty) {
      return 'Please enter a password';
    }

    if (!AuthService.isPasswordStrong(value)) {
      return 'Password must be at least 8 characters with uppercase, lowercase, number, and special character (!@#\$%^&*)';
    }

    return null;
  }

  String? _validateConfirmPassword(String? value) {
    if (value == null || value.isEmpty) {
      return 'Please confirm your password';
    }

    if (value != _passwordController.text) {
      return 'Passwords do not match';
    }

    return null;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Create Account'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.of(context).pop(),
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Logo and Title
              Column(
                children: [
                  Container(
                    width: 80,
                    height: 80,
                    decoration: BoxDecoration(
                      color: _targetModule == 'college' ? Colors.indigo : Theme.of(context).primaryColor,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: const Icon(
                      Icons.person_add,
                      size: 40,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'Join HR360',
                    style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                          fontWeight: FontWeight.bold,
                          color: _targetModule == 'college' ? Colors.indigo : Theme.of(context).primaryColor,
                        ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Create your account to get started',
                    style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                          color: Colors.grey[600],
                        ),
                  ),
                ],
              ),
              const SizedBox(height: 32),
              // Registration Form
              Form(
                key: _formKey,
                child: Column(
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: TextFormField(
                            controller: _firstNameController,
                            textCapitalization: TextCapitalization.words,
                            textInputAction: TextInputAction.next,
                            decoration: const InputDecoration(
                              labelText: 'First Name',
                              prefixIcon: Icon(Icons.person_outline),
                              border: OutlineInputBorder(),
                            ),
                            validator: (value) {
                              if (value == null || value.isEmpty) {
                                return 'Please enter your first name';
                              }
                              return null;
                            },
                          ),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: TextFormField(
                            controller: _lastNameController,
                            textCapitalization: TextCapitalization.words,
                            textInputAction: TextInputAction.next,
                            decoration: const InputDecoration(
                              labelText: 'Last Name',
                              prefixIcon: Icon(Icons.person_outline),
                              border: OutlineInputBorder(),
                            ),
                            validator: (value) {
                              if (value == null || value.isEmpty) {
                                return 'Please enter your last name';
                              }
                              return null;
                            },
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    TextFormField(
                      controller: _emailController,
                      keyboardType: TextInputType.emailAddress,
                      textInputAction: TextInputAction.next,
                      decoration: const InputDecoration(
                        labelText: 'Email',
                        prefixIcon: Icon(Icons.email_outlined),
                        border: OutlineInputBorder(),
                      ),
                      validator: (value) {
                        if (value == null || value.isEmpty) {
                          return 'Please enter your email';
                        }
                        if (!value.contains('@') ||
                            !value.contains('.')) {
                          return 'Please enter a valid email';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 16),
                    DropdownButtonFormField<UserRole>(
                      initialValue: _selectedRole,
                      decoration: const InputDecoration(
                        labelText: 'Role',
                        prefixIcon: Icon(Icons.work_outline),
                        border: OutlineInputBorder(),
                      ),
                      items: UserRole.values.map((role) {
                        String displayName;
                        switch (role) {
                          case UserRole.admin:
                            displayName = 'Administrator';
                            break;
                          case UserRole.hr:
                            displayName = 'HR Manager';
                            break;
                          case UserRole.manager:
                            displayName = 'Team Manager';
                            break;
                          case UserRole.employee:
                            displayName = 'Employee';
                            break;
                          case UserRole.student:
                          case UserRole.candidate:
                            displayName = _targetModule == 'college' ? 'Student' : 'Candidate';
                            break;
                        }
                        
                        // If college module, only show Candidate role or make it read-only? 
                        // For simplicity, we just filter or disable if strict.
                        // But let's just render.
                        
                        return DropdownMenuItem(
                          value: role,
                          child: Text(displayName),
                        );
                      }).where((item) {
                         if (_targetModule == 'college') {
                           return item.value == UserRole.candidate;
                         }
                         return true;
                      }).toList(),
                      onChanged: _targetModule == 'college' ? null : (UserRole? newValue) {
                        setState(() {
                          _selectedRole = newValue ?? UserRole.employee;
                        });
                      },
                    ),
                    if (_targetModule == 'college') ...[
                      const SizedBox(height: 16),
                      TextFormField(
                        controller: _collegeNameController,
                        textCapitalization: TextCapitalization.words,
                        textInputAction: TextInputAction.next,
                        decoration: const InputDecoration(
                          labelText: 'College Name',
                          prefixIcon: Icon(Icons.school_outlined),
                          border: OutlineInputBorder(),
                        ),
                        validator: (value) {
                          if (value == null || value.isEmpty) {
                            return 'Please enter your college name';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 16),
                      Row(
                        children: [
                          Expanded(
                            child: TextFormField(
                              controller: _rollNumberController,
                              textInputAction: TextInputAction.next,
                              decoration: const InputDecoration(
                                labelText: 'Roll Number',
                                prefixIcon: Icon(Icons.numbers),
                                border: OutlineInputBorder(),
                              ),
                              validator: (value) {
                                if (value == null || value.isEmpty) {
                                  return 'Please enter your roll number';
                                }
                                return null;
                              },
                            ),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: TextFormField(
                              controller: _branchController,
                              textCapitalization: TextCapitalization.words,
                              textInputAction: TextInputAction.next,
                              decoration: const InputDecoration(
                                labelText: 'Branch/Department',
                                prefixIcon: Icon(Icons.account_tree_outlined),
                                border: OutlineInputBorder(),
                              ),
                              validator: (value) {
                                if (value == null || value.isEmpty) {
                                  return 'Please enter your branch';
                                }
                                return null;
                              },
                            ),
                          ),
                        ],
                      ),
                    ],
                    
                    if (_targetModule != 'college') ...[
                      const SizedBox(height: 16),
                      // Only allow creating organizations for non-college modules
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          ChoiceChip(
                            label: const Text('Create Organization'),
                            selected: true,
                            onSelected: (bool selected) {},
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                        TextFormField(
                          controller: _companyNameController,
                          textCapitalization: TextCapitalization.words,
                          textInputAction: TextInputAction.next,
                          decoration: const InputDecoration(
                            labelText: 'Company Name',
                            prefixIcon: Icon(Icons.business_outlined),
                            border: OutlineInputBorder(),
                          ),
                          validator: (value) {
                            if (value == null || value.isEmpty) {
                              return 'Please enter your company name';
                            }
                            return null;
                          },
                        ),
                    ],
                    const SizedBox(height: 16),
                    TextFormField(
                      controller: _passwordController,
                      obscureText: _obscurePassword,
                      textInputAction: TextInputAction.next,
                      decoration: InputDecoration(
                        labelText: 'Password',
                        prefixIcon: const Icon(Icons.lock_outlined),
                        suffixIcon: IconButton(
                          icon: Icon(_obscurePassword
                              ? Icons.visibility
                              : Icons.visibility_off),
                          onPressed: () => setState(
                              () => _obscurePassword = !_obscurePassword),
                        ),
                        border: const OutlineInputBorder(),
                      ),
                      validator: _validatePassword,
                    ),
                    const SizedBox(height: 16),
                    TextFormField(
                      controller: _confirmPasswordController,
                      obscureText: _obscureConfirmPassword,
                      textInputAction: TextInputAction.done,
                      onFieldSubmitted: (_) => _handleRegistration(),
                      decoration: InputDecoration(
                        labelText: 'Confirm Password',
                        prefixIcon: const Icon(Icons.lock_outlined),
                        suffixIcon: IconButton(
                          icon: Icon(_obscureConfirmPassword
                              ? Icons.visibility
                              : Icons.visibility_off),
                          onPressed: () => setState(() =>
                              _obscureConfirmPassword =
                                  !_obscureConfirmPassword),
                        ),
                        border: const OutlineInputBorder(),
                      ),
                      validator: _validateConfirmPassword,
                    ),
                    const SizedBox(height: 24),
                    SizedBox(
                      width: double.infinity,
                      height: 50,
                      child: ElevatedButton(
                        onPressed: _isLoading ? null : _handleRegistration,
                        style: ElevatedButton.styleFrom(
                           backgroundColor: _targetModule == 'college' ? Colors.indigo : Theme.of(context).primaryColor,
                           foregroundColor: Colors.white,
                        ),
                        child: _isLoading
                            ? const SizedBox(
                                width: 20,
                                height: 20,
                                child:
                                    CircularProgressIndicator(strokeWidth: 2),
                              )
                            : const Text('Create Account'),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),
              // Password Requirements
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.grey[100],
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Password Requirements',
                      style: Theme.of(context).textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                    ),
                    const SizedBox(height: 8),
                    const Text('• At least 8 characters long'),
                    const Text('• Contains uppercase letter (A-Z)'),
                    const Text('• Contains lowercase letter (a-z)'),
                    const Text('• Contains number (0-9)'),
                    const Text('• Contains special character (!@#\$%^&*(),.?":{}|<>)'),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
