import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';

import '../../../core/network/api_client.dart';
import '../../../core/widgets/cc_button.dart';
import '../../../core/widgets/cc_card.dart';
import '../../../core/widgets/cc_feedback.dart';
import '../../../core/widgets/cc_text_field.dart';
import '../data/complaint_service.dart';
import '../data/complaint_values.dart';

class SubmitComplaintPage extends StatefulWidget {
  const SubmitComplaintPage({required this.complaintService, super.key});

  final ComplaintService complaintService;

  @override
  State<SubmitComplaintPage> createState() => _SubmitComplaintPageState();
}

class _SubmitComplaintPageState extends State<SubmitComplaintPage> {
  final _formKey = GlobalKey<FormState>();
  final _departmentIdController = TextEditingController();
  final _titleController = TextEditingController();
  final _descriptionController = TextEditingController();
  String? _category;
  String? _errorMessage;
  bool _isSubmitting = false;

  @override
  void dispose() {
    _departmentIdController.dispose();
    _titleController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    final departmentId = int.parse(_departmentIdController.text.trim());
    final category = _category;
    if (category == null) return;

    setState(() {
      _isSubmitting = true;
      _errorMessage = null;
    });
    try {
      await widget.complaintService.submitComplaint(
        departmentId: departmentId,
        title: _titleController.text,
        description: _descriptionController.text,
        category: category,
      );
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
                    CcTextField(
                      key: const Key('complaint-department-id'),
                      controller: _departmentIdController,
                      label: 'Department ID',
                      hint: 'Enter the numeric department ID',
                      keyboardType: TextInputType.number,
                      prefixIcon: Icons.account_balance_outlined,
                      validator: (value) {
                        final id = int.tryParse(value?.trim() ?? '');
                        if (id == null || id <= 0) {
                          return 'Enter a valid department ID.';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 14),
                    Text(
                      'The current API does not provide a department directory. '
                      'Use an active department ID from your university.',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                    ),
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
}
