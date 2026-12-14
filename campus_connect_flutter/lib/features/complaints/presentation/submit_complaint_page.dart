import 'package:file_picker/file_picker.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';

import '../../../core/network/api_client.dart';
import '../../../core/widgets/cc_button.dart';
import '../../../core/widgets/cc_card.dart';
import '../../../core/widgets/cc_feedback.dart';
import '../../../core/widgets/cc_text_field.dart';
import '../../auth/models/department.dart';
import '../../auth/presentation/session_controller.dart';
import '../data/complaint_service.dart';
import '../data/complaint_values.dart';

class SubmitComplaintPage extends StatefulWidget {
  const SubmitComplaintPage({
    required this.complaintService,
    required this.sessionController,
    super.key,
  });

  final ComplaintService complaintService;
  final SessionController sessionController;

  @override
  State<SubmitComplaintPage> createState() => _SubmitComplaintPageState();
}

class _SubmitComplaintPageState extends State<SubmitComplaintPage> {
  static const _maximumEvidenceSizeBytes = 5 * 1024 * 1024;
  static const _allowedEvidenceExtensions = {'jpg', 'jpeg', 'png', 'webp'};

  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _descriptionController = TextEditingController();
  String? _category;
  String? _errorMessage;
  bool _isSubmitting = false;

  List<Department> _departments = const [];
  bool _isLoadingDepartments = false;
  String? _departmentError;
  Department? _selectedDepartment;
  Uint8List? _evidenceBytes;
  String? _evidenceFileName;
  String? _evidenceError;

  @override
  void initState() {
    super.initState();
    _loadDepartments();
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  Future<void> _loadDepartments() async {
    final universityCode = widget.sessionController.user?.universityCode;
    if (universityCode == null || universityCode.isEmpty) {
      setState(() {
        _departments = const [];
        _departmentError = 'Unable to determine university.';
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
      final parsed = departments
          .map(Department.fromJson)
          .toList(growable: false);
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

  Future<void> _pickEvidenceImage() async {
    try {
      final result = await FilePicker.pickFiles(
        type: FileType.custom,
        allowedExtensions: _allowedEvidenceExtensions.toList(),
      );
      if (result.isEmpty || !mounted) return;
      final file = result.first;

      final extension = file.extension?.toLowerCase();
      if (extension == null ||
          !_allowedEvidenceExtensions.contains(extension)) {
        setState(() => _evidenceError = 'Use a JPEG, PNG, or WebP image.');
        return;
      }
      final size = await file.length();
      if (size == null) {
        setState(() => _evidenceError = 'The file size could not be read.');
        return;
      }
      if (size > _maximumEvidenceSizeBytes) {
        setState(
          () => _evidenceError = 'Evidence images must be 5 MB or smaller.',
        );
        return;
      }
      final bytes = await file.readAsBytes();
      if (bytes.isEmpty || bytes.lengthInBytes != size) {
        setState(() => _evidenceError = 'The file could not be read.');
        return;
      }

      setState(() {
        _evidenceBytes = bytes;
        _evidenceFileName = file.name;
        _evidenceError = null;
      });
    } on PlatformException catch (exception) {
      if (mounted) {
        setState(
          () => _evidenceError =
              exception.message ?? 'The image picker could not be opened.',
        );
      }
    }
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    final category = _category;
    if (category == null) return;
    if (_selectedDepartment == null) {
      setState(() => _errorMessage = 'Please select a department.');
      return;
    }

    setState(() {
      _isSubmitting = true;
      _errorMessage = null;
    });
    try {
      final complaint = await widget.complaintService.submitComplaint(
        departmentId: _selectedDepartment!.departmentId,
        title: _titleController.text,
        description: _descriptionController.text,
        category: category,
      );
      final evidenceBytes = _evidenceBytes;
      final evidenceFileName = _evidenceFileName;
      if (evidenceBytes != null && evidenceFileName != null) {
        try {
          await widget.complaintService.uploadEvidenceImage(
            complaintId: complaint.id,
            bytes: evidenceBytes,
            fileName: evidenceFileName,
          );
        } on ApiException {
          if (!mounted) return;
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text(
                'Your complaint was submitted, but the evidence image could not be uploaded.',
              ),
            ),
          );
          context.go('/complaints');
          return;
        }
      }
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Your complaint has been submitted.')),
      );
      context.go('/complaints');
    } on ApiException catch (exception) {
      if (mounted) setState(() => _errorMessage = exception.message);
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final content = Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Align(
              alignment: Alignment.centerLeft,
              child: CcButton(
                label: 'Back to My Complaints',
                icon: Icons.arrow_back,
                style: CcButtonStyle.quiet,
                onPressed: _isSubmitting
                    ? null
                    : () => context.go('/complaints'),
              ),
            ),
            const SizedBox(height: 12),
            Text(
              'Submit Complaint',
              style: Theme.of(context).textTheme.headlineMedium
                  ?.copyWith(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 6),
            Text(
              'Tell the relevant department what needs attention.',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 20),
            CcCard(
              padding: const EdgeInsets.all(24),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _buildDepartmentField(context),
                    const SizedBox(height: 18),
                    DropdownButtonFormField<String>(
                      key: const Key('complaint-category'),
                      initialValue: _category,
                      isExpanded: true,
                      menuMaxHeight: 320,
                      decoration: const InputDecoration(
                        labelText: 'Category',
                        prefixIcon: Icon(Icons.category_outlined),
                      ),
                      hint: const Text('Select a category'),
                      items: [
                        for (final category in complaintCategories)
                          DropdownMenuItem(
                            value: category,
                            child: Text(
                              category,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                      ],
                      validator: (value) =>
                          value == null ? 'Select a complaint category.' : null,
                      onChanged: _isSubmitting
                          ? null
                          : (value) => setState(() => _category = value),
                    ),
                    const SizedBox(height: 18),
                    CcTextField(
                      controller: _titleController,
                      label: 'Complaint title',
                      hint: 'Summarize the issue',
                      maxLength: 200,
                      textCapitalization: TextCapitalization.sentences,
                      validator: (value) {
                        final title = value?.trim() ?? '';
                        if (title.isEmpty) return 'Enter a complaint title.';
                        if (title.length > 200) {
                          return 'The title must be 200 characters or fewer.';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 18),
                    CcTextField(
                      controller: _descriptionController,
                      label: 'Description',
                      hint: 'Include the details the department needs to understand the issue.',
                      minLines: 5,
                      maxLines: 10,
                      maxLength: 3000,
                      textCapitalization: TextCapitalization.sentences,
                      validator: (value) {
                        final description = value?.trim() ?? '';
                        if (description.isEmpty) {
                          return 'Describe the issue before submitting.';
                        }
                        if (description.length > 3000) {
                          return 'The description must be 3,000 characters or fewer.';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 18),
                    _buildEvidenceField(context),
                    if (_errorMessage != null) ...[
                      const SizedBox(height: 14),
                      CcInlineError(message: _errorMessage!),
                    ],
                    const SizedBox(height: 20),
                    Align(
                      alignment: Alignment.centerRight,
                      child: CcButton(
                        key: const Key('submit-complaint-button'),
                        label: 'Submit Complaint',
                        icon: Icons.send_outlined,
                        isLoading: _isSubmitting,
                        onPressed: _isSubmitting ? null : _submit,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        );
        if (constraints.maxHeight.isFinite) {
          return SingleChildScrollView(child: content);
        }
        return content;
      },
    );
  }

  Widget _buildEvidenceField(BuildContext context) {
    final bytes = _evidenceBytes;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'Evidence image (optional)',
          style: Theme.of(context).textTheme.titleSmall
              ?.copyWith(fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: 4),
        Text(
          'JPEG, PNG, or WebP, up to 5 MB.',
          style: Theme.of(context).textTheme.bodySmall
              ?.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant),
        ),
        if (bytes != null) ...[
          const SizedBox(height: 12),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: Image.memory(
                  bytes,
                  key: const Key('complaint-evidence-preview'),
                  width: 120,
                  height: 90,
                  fit: BoxFit.cover,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  _evidenceFileName ?? 'Evidence image',
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
              ),
              IconButton(
                key: const Key('complaint-evidence-remove'),
                tooltip: 'Remove evidence image',
                onPressed: _isSubmitting
                    ? null
                    : () => setState(() {
                        _evidenceBytes = null;
                        _evidenceFileName = null;
                        _evidenceError = null;
                      }),
                icon: const Icon(Icons.close),
              ),
            ],
          ),
        ],
        if (_evidenceError != null) ...[
          const SizedBox(height: 10),
          CcInlineError(message: _evidenceError!),
        ],
        const SizedBox(height: 10),
        Align(
          alignment: Alignment.centerLeft,
          child: CcButton(
            key: const Key('complaint-evidence-button'),
            label: bytes == null ? 'Attach image' : 'Change image',
            icon: Icons.photo_library_outlined,
            style: CcButtonStyle.quiet,
            onPressed: _isSubmitting ? null : _pickEvidenceImage,
          ),
        ),
      ],
    );
  }

  Widget _buildDepartmentField(BuildContext context) {
    if (_isLoadingDepartments) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 12),
        child: Center(child: CircularProgressIndicator()),
      );
    }

    if (_departmentError != null) {
      return Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: CcInlineError(message: _departmentError!),
      );
    }

    if (_departments.isEmpty) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 12),
        child: Text('No departments available for your university.'),
      );
    }

    return DropdownButtonFormField<Department>(
      key: const Key('complaint-department-dropdown'),
      initialValue: _selectedDepartment,
      isExpanded: true,
      decoration: InputDecoration(
        labelText: 'Department',
        prefixIcon: const Icon(Icons.school_outlined),
        helperText: 'Select the department for this complaint',
      ),
      items: [
        for (final department in _departments)
          DropdownMenuItem<Department>(
            value: department,
            child: Text(
              '${department.departmentName} (${department.departmentCode})',
            ),
          ),
      ],
      onChanged: _isSubmitting
          ? null
          : (value) => setState(() => _selectedDepartment = value),
      validator: (value) {
        if (value == null) {
          return 'Please select a department.';
        }
        return null;
      },
    );
  }
}
