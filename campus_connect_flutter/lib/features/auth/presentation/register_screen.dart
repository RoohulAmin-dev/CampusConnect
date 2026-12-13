import 'package:file_picker/file_picker.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';

import '../../../core/config/app_config.dart';
import '../../../core/network/api_client.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/cc_button.dart';
import '../../../core/widgets/cc_card.dart';
import '../../../core/widgets/cc_feedback.dart';
import '../../../core/widgets/cc_status_chip.dart';
import '../../../core/widgets/cc_text_field.dart';
import '../models/department.dart';
import 'session_controller.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({required this.session, super.key});

  final SessionController session;

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  static const _maximumImageSizeBytes = 5 * 1024 * 1024;
  static const _allowedImageExtensions = {'jpg', 'jpeg', 'png', 'webp'};

  final _formKey = GlobalKey<FormState>();
  final _registrationNo = TextEditingController();
  final _fullName = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _isSubmitting = false;
  bool _obscurePassword = true;
  String? _errorMessage;
  String? _successMessage;
  String? _accountStatus;

  List<Department> _departments = const [];
  bool _isLoadingDepartments = false;
  String? _departmentError;
  Department? _selectedDepartment;

  Uint8List? _profileImageBytes;
  String? _profileImageFileName;
  String? _profileImageError;

  @override
  void initState() {
    super.initState();
    _loadDepartments();
  }

  @override
  void dispose() {
    _registrationNo.dispose();
    _fullName.dispose();
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _loadDepartments() async {
    setState(() {
      _isLoadingDepartments = true;
      _departmentError = null;
    });

    try {
      final departments = await widget.session.apiClient.getList(
        'api/departments',
        queryParameters: {'universityCode': AppConfig.universityCode},
      );
      if (!mounted) return;
      final parsed = departments.map(Department.fromJson).toList(growable: false);
      setState(() {
        _departments = parsed;
        _isLoadingDepartments = false;
        if (_selectedDepartment != null &&
            !parsed.any((d) => d.departmentId == _selectedDepartment!.departmentId)) {
          _selectedDepartment = null;
        }
      });
    } on ApiException catch (exception) {
      if (!mounted) return;
      setState(() {
        _departments = const [];
        _selectedDepartment = null;
        _departmentError = exception.message;
        _isLoadingDepartments = false;
      });
    } on FormatException catch (exception) {
      if (!mounted) return;
      setState(() {
        _departments = const [];
        _selectedDepartment = null;
        _departmentError = exception.message;
        _isLoadingDepartments = false;
      });
    }
  }

  Future<void> _pickProfileImage() async {
    try {
      final result = await FilePicker.pickFiles(
        type: FileType.custom,
        allowedExtensions: _allowedImageExtensions.toList(),
      );
      if (result.isEmpty || !mounted) return;
      final file = result.first;

      final extension = file.extension?.toLowerCase();
      if (extension == null || !_allowedImageExtensions.contains(extension)) {
        setState(
          () => _profileImageError = 'Use a JPEG, PNG, or WebP image.',
        );
        return;
      }
      final size = await file.length();
      if (size == null) {
        setState(
          () => _profileImageError = 'The file size could not be read.',
        );
        return;
      }
      if (size > _maximumImageSizeBytes) {
        setState(
          () => _profileImageError = 'Images must be 5 MB or smaller.',
        );
        return;
      }
      final bytes = await file.readAsBytes();
      if (bytes.isEmpty || bytes.lengthInBytes != size) {
        setState(() => _profileImageError = 'The file could not be read.');
        return;
      }

      setState(() {
        _profileImageBytes = bytes;
        _profileImageFileName = file.name;
        _profileImageError = null;
      });
    } on PlatformException catch (exception) {
      if (mounted) {
        setState(
          () => _profileImageError =
              exception.message ?? 'The image picker could not be opened.',
        );
      }
    }
  }

  Future<void> _register() async {
    if (!_formKey.currentState!.validate()) return;
    
    // Validate department selection is required
    if (_selectedDepartment == null) {
      if (_departments.isEmpty) {
        setState(() => _errorMessage = 'No departments available. Please contact administration.');
      } else if (_departmentError != null) {
        setState(() => _errorMessage = 'Unable to load departments. Please try again.');
      } else {
        setState(() => _errorMessage = 'Please select a department.');
      }
      return;
    }

    setState(() {
      _isSubmitting = true;
      _errorMessage = null;
      _successMessage = null;
      _accountStatus = null;
    });

    try {
      // Normalize registration number: trim and uppercase NUN segment
      final normalizedRegNo = _normalizeRegistrationNo(_registrationNo.text);
      final result = await widget.session.register(
        universityCode: AppConfig.universityCode,
        registrationNo: normalizedRegNo,
        fullName: _fullName.text,
        email: _email.text,
        password: _password.text,
        departmentId: _selectedDepartment!.departmentId,
        profileImageBytes: _profileImageBytes,
        profileImageFileName: _profileImageFileName,
      );
      if (!mounted) return;
      setState(() {
        _successMessage = result.message;
        _accountStatus = result.accountStatus;
      });
    } on ApiException catch (exception) {
      if (mounted) setState(() => _errorMessage = exception.message);
    } on FormatException catch (exception) {
      if (mounted) setState(() => _errorMessage = exception.message);
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_successMessage != null && _accountStatus?.toLowerCase() == 'pending') {
      return _PendingApprovalConfirmation();
    }

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 28),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 600),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      IconButton(
                        tooltip: 'Back to sign in',
                        onPressed: () => context.go('/auth/login'),
                        icon: const Icon(Icons.arrow_back),
                      ),
                      const SizedBox(width: 8),
                      Container(
                        width: 38,
                        height: 38,
                        decoration: BoxDecoration(
                          color: AppColors.electricIndigo,
                          borderRadius: BorderRadius.circular(11),
                        ),
                        child: const Icon(
                          Icons.hub_outlined,
                          color: Colors.white,
                          size: 21,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Text(
                        'CampusConnect',
                        style: Theme.of(context).textTheme.titleLarge
                            ?.copyWith(fontWeight: FontWeight.w700),
                      ),
                    ],
                  ),
                  const SizedBox(height: 32),
                  Text(
                    'Create your student account',
                    style: Theme.of(context).textTheme.headlineLarge,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Use your university details to join your campus community.',
                    style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                        ),
                  ),
                  const SizedBox(height: 24),
                  CcCard(
                    child: Form(
                      key: _formKey,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Container(
                            padding: const EdgeInsets.all(16),
                            decoration: BoxDecoration(
                              color: Theme.of(context).colorScheme.primaryContainer.withValues(alpha: 0.3),
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: Theme.of(context).colorScheme.primary.withValues(alpha: 0.2),
                              ),
                            ),
                            child: Row(
                              children: [
                                Icon(
                                  Icons.account_balance_outlined,
                                  color: Theme.of(context).colorScheme.primary,
                                  size: 24,
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        AppConfig.universityName,
                                        style: Theme.of(context).textTheme.titleMedium?.copyWith(
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                      Text(
                                        'University Code: ${AppConfig.universityCode}',
                                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 16),
                          _buildProfileImageField(context),
                          const SizedBox(height: 16),
                          _buildDepartmentField(context),
                          const SizedBox(height: 16),
                          CcTextField(
                            controller: _registrationNo,
                            label: 'Registration number',
                            hint: 'Example: 242-NUN-0092',
                            prefixIcon: Icons.badge_outlined,
                            textInputAction: TextInputAction.next,
                            validator: _validateRegistrationNo,
                          ),
                          const SizedBox(height: 16),
                          CcTextField(
                            controller: _fullName,
                            label: 'Full name',
                            textCapitalization: TextCapitalization.words,
                            prefixIcon: Icons.person_outline,
                            textInputAction: TextInputAction.next,
                            validator: (value) => _required(
                              value,
                              'Enter your full name.',
                              maxLength: 120,
                            ),
                          ),
                          const SizedBox(height: 16),
                          CcTextField(
                            controller: _email,
                            label: 'Email',
                            keyboardType: TextInputType.emailAddress,
                            autofillHints: const [AutofillHints.email],
                            prefixIcon: Icons.mail_outline,
                            textInputAction: TextInputAction.next,
                            validator: _validateEmail,
                          ),
                          const SizedBox(height: 16),
                          CcTextField(
                            controller: _password,
                            label: 'Password',
                            obscureText: _obscurePassword,
                            autofillHints: const [AutofillHints.newPassword],
                            prefixIcon: Icons.lock_outline,
                            textInputAction: TextInputAction.done,
                            suffixIcon: IconButton(
                              tooltip: _obscurePassword
                                  ? 'Show password'
                                  : 'Hide password',
                              onPressed: () => setState(
                                () => _obscurePassword = !_obscurePassword,
                              ),
                              icon: Icon(
                                _obscurePassword
                                    ? Icons.visibility_outlined
                                    : Icons.visibility_off_outlined,
                              ),
                            ),
                            validator: (value) {
                              final requiredError = _required(
                                value,
                                'Create a password.',
                                maxLength: 128,
                              );
                              if (requiredError != null) return requiredError;
                              if (value!.length < 8) {
                                return 'Use at least 8 characters.';
                              }
                              return null;
                            },
                          ),
                          if (_errorMessage != null) ...[
                            const SizedBox(height: 8),
                            CcInlineError(message: _errorMessage!),
                          ],
                          if (_successMessage != null) ...[
                            const SizedBox(height: 8),
                            Container(
                              padding: const EdgeInsets.all(16),
                              decoration: BoxDecoration(
                                color: AppColors.successContainer,
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  if (_accountStatus != null)
                                    CcStatusChip(
                                      label: _accountStatus!,
                                      tone: CcStatusTone.warning,
                                    ),
                                  const SizedBox(height: 10),
                                  Text(
                                    _successMessage!,
                                    style: Theme.of(context)
                                        .textTheme
                                        .bodyMedium,
                                  ),
                                ],
                              ),
                            ),
                          ],
                          const SizedBox(height: 18),
                          CcButton(
                            label: 'Create student account',
                            onPressed: _register,
                            isLoading: _isSubmitting,
                            icon: Icons.arrow_forward,
                            expand: true,
                          ),
                          if (_successMessage != null) ...[
                            const SizedBox(height: 10),
                            CcButton(
                              label: 'Go to sign in',
                              style: CcButtonStyle.secondary,
                              onPressed: () => context.go('/auth/login'),
                              expand: true,
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 18),
                  Text(
                    'New accounts require university administrator approval before sign-in.',
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                        ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildProfileImageField(BuildContext context) {
    final hasImage = _profileImageBytes != null;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            CircleAvatar(
              radius: 28,
              backgroundImage: hasImage
                  ? MemoryImage(_profileImageBytes!)
                  : null,
              child: hasImage
                  ? null
                  : const Icon(Icons.person_outline, size: 28),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Profile picture (optional)',
                    style: Theme.of(context).textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    hasImage
                        ? _profileImageFileName ?? ''
                        : 'JPEG, PNG, or WebP, up to 5 MB.',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          children: [
            TextButton.icon(
              key: const Key('register-profile-image-button'),
              onPressed: _pickProfileImage,
              icon: const Icon(Icons.photo_camera_outlined, size: 18),
              label: Text(hasImage ? 'Change picture' : 'Add picture'),
            ),
            if (hasImage)
              TextButton(
                onPressed: () {
                  setState(() {
                    _profileImageBytes = null;
                    _profileImageFileName = null;
                    _profileImageError = null;
                  });
                },
                child: const Text('Remove'),
              ),
          ],
        ),
        if (_profileImageError != null) ...[
          const SizedBox(height: 4),
          Text(
            _profileImageError!,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: Theme.of(context).colorScheme.error,
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildDepartmentField(BuildContext context) {
    if (_departments.isEmpty && !_isLoadingDepartments && _departmentError == null) {
      return const Padding(
        padding: EdgeInsets.only(bottom: 8),
        child: CcInlineError(message: 'No departments found for this university.'),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (_isLoadingDepartments)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 12),
            child: Center(child: CircularProgressIndicator()),
          )
        else if (_departmentError != null)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: CcInlineError(message: _departmentError!),
          )
        else
          DropdownButtonFormField<Department>(
            key: const Key('department-dropdown'),
            initialValue: _selectedDepartment,
            isExpanded: true,
            decoration: InputDecoration(
              labelText: 'Department',
              prefixIcon: const Icon(Icons.school_outlined),
              helperText: 'Select your department',
            ),
            items: [
              for (final department in _departments)
                DropdownMenuItem<Department>(
                  value: department,
                  child: Text('${department.departmentName} (${department.departmentCode})'),
                ),
            ],
            onChanged: (value) => setState(() => _selectedDepartment = value),
            validator: (value) {
              if (value == null) {
                return 'Please select a department.';
              }
              return null;
            },
          ),
      ],
    );
  }
}

class _PendingApprovalConfirmation extends StatelessWidget {
  const _PendingApprovalConfirmation();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 560),
              child: CcCard(
                padding: const EdgeInsets.all(32),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 68,
                      height: 68,
                      decoration: BoxDecoration(
                        color: AppColors.successContainer,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: const Icon(
                        Icons.mark_email_read_outlined,
                        color: AppColors.tealInk,
                        size: 34,
                      ),
                    ),
                    const SizedBox(height: 22),
                    const CcStatusChip(
                      label: 'Pending approval',
                      tone: CcStatusTone.warning,
                    ),
                    const SizedBox(height: 16),
                    Text(
                      'Your registration has been submitted successfully.',
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.headlineSmall
                          ?.copyWith(fontWeight: FontWeight.w700),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'An administrator must approve your account before you can log in. Please return after your registration has been reviewed.',
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                        height: 1.5,
                      ),
                    ),
                    const SizedBox(height: 26),
                    CcButton(
                      label: 'Return to Login',
                      icon: Icons.login,
                      expand: true,
                      onPressed: () => context.go('/auth/login'),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

String? _required(String? value, String message, {required int maxLength}) {
  final trimmed = value?.trim() ?? '';
  if (trimmed.isEmpty) return message;
  if (trimmed.length > maxLength) {
    return 'Must be $maxLength characters or fewer.';
  }
  return null;
}

String? _validateRegistrationNo(String? value) {
  final requiredError = _required(
    value,
    'Enter your registration number.',
    maxLength: 40,
  );
  if (requiredError != null) return requiredError;
  
  final trimmed = value!.trim();
  // Pattern: XXX-NUN-XXXX (3 digits, hyphen, NUN, hyphen, 4 digits)
  // Case-insensitive for NUN
  final pattern = RegExp(r'^\d{3}-[Nn][Uu][Nn]-\d{4}$');
  if (!pattern.hasMatch(trimmed)) {
    return 'Registration number must be in format XXX-NUN-XXXX (e.g., 242-NUN-0092).';
  }
  return null;
}

String _normalizeRegistrationNo(String value) {
  final trimmed = value.trim();
  // Split by hyphen and uppercase the middle segment (NUN)
  final parts = trimmed.split('-');
  if (parts.length == 3) {
    return '${parts[0]}-${parts[1].toUpperCase()}-${parts[2]}';
  }
  return trimmed;
}

String? _validateEmail(String? value) {
  final requiredError = _required(
    value,
    'Enter your email address.',
    maxLength: 150,
  );
  if (requiredError != null) return requiredError;
  if (!RegExp(r'^[^@\s]+@(?:[A-Za-z0-9](?:[A-Za-z0-9-]*[A-Za-z0-9])?\.)+(?:[A-Za-z]{2,}|xn--[A-Za-z0-9](?:[A-Za-z0-9-]*[A-Za-z0-9])?)$').hasMatch(value!.trim())) {
    return 'Enter a valid email address (e.g., student@gmail.com).';
  }
  return null;
}
