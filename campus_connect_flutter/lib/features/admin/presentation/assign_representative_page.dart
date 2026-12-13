import 'package:material_ui/material_ui.dart';

import '../../../core/network/api_client.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/cc_button.dart';
import '../../../core/widgets/cc_card.dart';
import '../../../core/widgets/cc_feedback.dart';
import '../../../core/widgets/cc_status_chip.dart';
import '../../../core/widgets/cc_text_field.dart';
import '../data/admin_approval_service.dart';
import '../models/eligible_student_for_representative.dart';
import '../../auth/models/department.dart';
import '../../auth/presentation/session_controller.dart';

class DepartmentRepresentativeAssignmentPage extends StatefulWidget {
  const DepartmentRepresentativeAssignmentPage({
    required this.approvalService,
    required this.sessionController,
    super.key,
  });

  final AdminApprovalService approvalService;
  final SessionController sessionController;

  @override
  State<DepartmentRepresentativeAssignmentPage> createState() =>
      _DepartmentRepresentativeAssignmentPageState();
}

class _DepartmentRepresentativeAssignmentPageState
    extends State<DepartmentRepresentativeAssignmentPage> {
  final _formKey = GlobalKey<FormState>();

  List<EligibleStudentForRepresentative> _eligibleStudents = const [];
  List<EligibleStudentForRepresentative> _filteredStudents = const [];
  bool _isLoadingStudents = false;
  String? _studentsError;
  EligibleStudentForRepresentative? _selectedStudent;

  List<Department> _departments = const [];
  bool _isLoadingDepartments = false;
  String? _departmentError;
  Department? _selectedDepartment;
  bool _isSubmitting = false;
  String? _successMessage;
  String? _errorMessage;

  final _searchController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  void initState() {
    super.initState();
    _loadStudents();
    _loadDepartments();
  }

  Future<void> _loadStudents() async {
    setState(() {
      _isLoadingStudents = true;
      _studentsError = null;
    });

    try {
      final students = await widget.approvalService.getEligibleStudentsForRepresentative();
      if (!mounted) return;
      setState(() {
        _eligibleStudents = students;
        _filteredStudents = students;
        _isLoadingStudents = false;
      });
    } on ApiException catch (exception) {
      if (!mounted) return;
      setState(() {
        _eligibleStudents = const [];
        _filteredStudents = const [];
        _studentsError = exception.message;
        _isLoadingStudents = false;
      });
    } on FormatException catch (exception) {
      if (!mounted) return;
      setState(() {
        _eligibleStudents = const [];
        _filteredStudents = const [];
        _studentsError = exception.message;
        _isLoadingStudents = false;
      });
    }
  }

  Future<void> _loadDepartments() async {
    final universityCode = widget.sessionController.user?.universityCode;
    if (universityCode == null || universityCode.isEmpty) {
      setState(() {
        _departments = const [];
        _departmentError = 'Unable to determine university code.';
        _isLoadingDepartments = false;
      });
      return;
    }

    setState(() {
      _isLoadingDepartments = true;
      _departmentError = null;
    });

    try {
      final departments = await widget.sessionController.apiClient.getList(
        'api/departments',
        queryParameters: {'universityCode': universityCode},
      );
      if (!mounted) return;
      final parsed = departments.map(Department.fromJson).toList(growable: false);
      setState(() {
        _departments = parsed;
        _isLoadingDepartments = false;
      });
    } on ApiException catch (exception) {
      if (!mounted) return;
      setState(() {
        _departments = const [];
        _departmentError = exception.message;
        _isLoadingDepartments = false;
      });
    } on FormatException catch (exception) {
      if (!mounted) return;
      setState(() {
        _departments = const [];
        _departmentError = exception.message;
        _isLoadingDepartments = false;
      });
    }
  }

  void _filterStudents(String query) {
    setState(() {
      if (query.trim().isEmpty) {
        _filteredStudents = _eligibleStudents;
      } else {
        final lowerQuery = query.toLowerCase();
        _filteredStudents = _eligibleStudents
            .where((student) =>
                student.fullName.toLowerCase().contains(lowerQuery) ||
                student.email.toLowerCase().contains(lowerQuery) ||
                (student.departmentName?.toLowerCase().contains(lowerQuery) ?? false))
            .toList(growable: false);
      }
    });
  }

  Future<void> _assignRepresentative() async {
    if (!_formKey.currentState!.validate()) return;
    if (_selectedStudent == null) {
      setState(() => _errorMessage = 'Please select a student.');
      return;
    }
    if (_selectedDepartment == null) {
      setState(() => _errorMessage = 'Please select a department.');
      return;
    }

    setState(() {
      _isSubmitting = true;
      _errorMessage = null;
      _successMessage = null;
    });

    try {
      final response = await widget.approvalService.assignRepresentative(
        userId: _selectedStudent!.userId,
        departmentId: _selectedDepartment!.departmentId,
      );
      if (!mounted) return;
      setState(() {
        _successMessage =
            '${response.roleName} role assigned to ${_selectedStudent!.fullName} for ${response.departmentName}.';
        _selectedStudent = null;
        _selectedDepartment = null;
        _searchController.clear();
        _filterStudents('');
      });
      await _loadStudents();
    } on ApiException catch (exception) {
      if (!mounted) return;
      setState(() => _errorMessage = exception.message);
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Assign Department Representative',
          style: Theme.of(context).textTheme.headlineMedium
              ?.copyWith(fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 8),
        Text(
          'Select an approved student and assign them as a Department Representative. The student must have an approved account and the Student role.',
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
                _buildStudentSearchField(),
                const SizedBox(height: 16),
                if (_isLoadingStudents)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 12),
                    child: Center(child: CircularProgressIndicator()),
                  )
                else if (_studentsError != null)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: CcInlineError(message: _studentsError!),
                  )
                else if (_filteredStudents.isEmpty)
                  _buildEmptyStudentsState()
                else
                  _buildStudentDropdown(),
                const SizedBox(height: 16),
                _buildDepartmentField(context),
                const SizedBox(height: 16),
                if (_errorMessage != null) ...[
                  CcInlineError(message: _errorMessage!),
                  const SizedBox(height: 16),
                ],
                if (_successMessage != null) ...[
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: AppColors.successContainer,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        CcStatusChip(
                          label: 'Assignment successful',
                          tone: CcStatusTone.success,
                        ),
                        const SizedBox(height: 10),
                        Text(
                          _successMessage!,
                          style: Theme.of(context).textTheme.bodyMedium,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                ],
                CcButton(
                  label: 'Assign Representative',
                  icon: Icons.assignment_ind_outlined,
                  isLoading: _isSubmitting,
                  onPressed: _isSubmitting ? null : _assignRepresentative,
                  expand: true,
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildStudentSearchField() {
    return CcTextField(
      controller: _searchController,
      label: 'Search Students',
      prefixIcon: Icons.search,
      hint: 'Type to filter by name, email, or department',
      onChanged: _filterStudents,
    );
  }

  Widget _buildEmptyStudentsState() {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Center(
        child: Column(
          children: [
            Icon(
              Icons.people_outline,
              size: 48,
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
            const SizedBox(height: 12),
            Text(
              'No eligible students found',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
            ),
            const SizedBox(height: 4),
            Text(
              'All approved students with the Student role already have the DepartmentRepresentative role, or no approved students exist.',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStudentDropdown() {
    return DropdownButtonFormField<EligibleStudentForRepresentative>(
      key: const Key('student-dropdown'),
      initialValue: _selectedStudent,
      isExpanded: true,
      decoration: InputDecoration(
        labelText: 'Select Student',
        prefixIcon: const Icon(Icons.person_outline),
        helperText: '${_filteredStudents.length} eligible student(s)',
      ),
      items: [
        for (final student in _filteredStudents)
          DropdownMenuItem<EligibleStudentForRepresentative>(
            value: student,
            child: _StudentDropdownItem(student: student),
          ),
      ],
      onChanged: (value) => setState(() => _selectedStudent = value),
      validator: (value) {
        if (value == null) {
          return 'Please select a student.';
        }
        return null;
      },
    );
  }

  Widget _buildDepartmentField(BuildContext context) {
    if (_departments.isEmpty && !_isLoadingDepartments && _departmentError == null) {
      return const SizedBox.shrink();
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
              helperText: 'Select the department for this representative',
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

class _StudentDropdownItem extends StatelessWidget {
  const _StudentDropdownItem({required this.student});

  final EligibleStudentForRepresentative student;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            student.fullName,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  fontWeight: FontWeight.w500,
                ),
          ),
          Text(
            student.email,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
          ),
          if (student.departmentName != null)
            Text(
              'Department: ${student.departmentName}',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: Theme.of(context).colorScheme.primary,
                  ),
            ),
        ],
      ),
    );
  }
}