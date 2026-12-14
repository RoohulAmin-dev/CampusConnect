import 'package:material_ui/material_ui.dart';

import '../../../core/network/api_client.dart';
import '../../../core/widgets/cc_button.dart';
import '../../../core/widgets/cc_card.dart';
import '../../../core/widgets/cc_feedback.dart';
import '../../../core/widgets/cc_status_chip.dart';
import '../../../core/widgets/cc_text_field.dart';
import '../data/complaint_service.dart';
import '../data/complaint_values.dart';
import '../models/department_complaint.dart';
import 'complaint_evidence_view.dart';
import 'complaint_presentation_helpers.dart';

class DepartmentComplaintsPage extends StatefulWidget {
  const DepartmentComplaintsPage({required this.complaintService, super.key});

  final ComplaintService complaintService;

  @override
  State<DepartmentComplaintsPage> createState() =>
      _DepartmentComplaintsPageState();
}

class _DepartmentComplaintsPageState extends State<DepartmentComplaintsPage> {
  final _searchController = TextEditingController();
  final _remarksController = TextEditingController();
  final _responseController = TextEditingController();

  List<DepartmentComplaint> _complaints = const [];
  int? _selectedComplaintId;
  String? _statusFilter;
  String? _categoryFilter;
  String? _statusDraft;
  String? _errorMessage;
  String? _actionError;
  String? _processingAction;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadComplaints();
  }

  @override
  void dispose() {
    _searchController.dispose();
    _remarksController.dispose();
    _responseController.dispose();
    super.dispose();
  }

  List<DepartmentComplaint> _filterComplaints(
    List<DepartmentComplaint> complaints, {
    bool ignoreCategoryFilter = false,
  }) {
    final search = _searchController.text.trim().toLowerCase();
    return complaints
        .where((complaint) {
          if (_statusFilter != null && complaint.status != _statusFilter) {
            return false;
          }
          if (!ignoreCategoryFilter &&
              _categoryFilter != null &&
              complaint.category != _categoryFilter) {
            return false;
          }
          if (search.isNotEmpty &&
              !complaint.title.toLowerCase().contains(search) &&
              !complaint.description.toLowerCase().contains(search) &&
              !complaint.studentName.toLowerCase().contains(search)) {
            return false;
          }
          return true;
        })
        .toList(growable: false);
  }

  List<DepartmentComplaint> get _visibleComplaints =>
      _filterComplaints(_complaints);

  DepartmentComplaint? get _selectedComplaint {
    for (final complaint in _visibleComplaints) {
      if (complaint.id == _selectedComplaintId) return complaint;
    }
    return null;
  }

  List<String> get _categories {
    final categories = _complaints.map((item) => item.category).toSet().toList()
      ..sort();
    return categories;
  }

  Future<void> _loadComplaints() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });
    try {
      final complaints = await widget.complaintService
          .getDepartmentComplaints();
      if (!mounted) return;
      final categories = complaints.map((item) => item.category).toSet();
      final clearCategoryFilter =
          _categoryFilter != null && !categories.contains(_categoryFilter);
      final filtered = _filterComplaints(
        complaints,
        ignoreCategoryFilter: clearCategoryFilter,
      );
      DepartmentComplaint? selected;
      for (final complaint in filtered) {
        if (complaint.id == _selectedComplaintId) {
          selected = complaint;
          break;
        }
      }
      selected ??= filtered.isEmpty ? null : filtered.first;
      setState(() {
        _complaints = complaints;
        if (clearCategoryFilter) {
          _categoryFilter = null;
        }
        _selectedComplaintId = selected?.id;
        _statusDraft = selected?.status;
        _isLoading = false;
      });
    } on ApiException catch (exception) {
      if (!mounted) return;
      setState(() {
        _errorMessage = exception.message;
        _isLoading = false;
      });
    }
  }

  void _updateFilters({
    String? status,
    String? category,
    bool updateStatus = false,
    bool updateCategory = false,
  }) {
    setState(() {
      if (updateStatus) _statusFilter = status;
      if (updateCategory) _categoryFilter = category;

      final filtered = _visibleComplaints;
      final stillVisible = filtered.any(
        (complaint) => complaint.id == _selectedComplaintId,
      );
      if (!stillVisible) {
        final next = filtered.isEmpty ? null : filtered.first;
        _selectedComplaintId = next?.id;
        _statusDraft = next?.status;
        _remarksController.clear();
        _responseController.clear();
        _actionError = null;
      }
    });
  }

  void _selectComplaint(DepartmentComplaint complaint) {
    setState(() {
      _selectedComplaintId = complaint.id;
      _statusDraft = complaint.status;
      _remarksController.clear();
      _responseController.clear();
      _actionError = null;
    });
  }

  Future<void> _updateStatus(DepartmentComplaint complaint) async {
    final status = _statusDraft;
    if (status == null || status == complaint.status) return;
    setState(() {
      _processingAction = 'status';
      _actionError = null;
    });
    try {
      await widget.complaintService.updateComplaintStatus(
        complaintId: complaint.id,
        status: status,
        remarks: _remarksController.text,
      );
      if (!mounted) return;
      await _loadComplaints();
      if (!mounted) return;
      _remarksController.clear();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Complaint status updated.')),
      );
    } on ApiException catch (exception) {
      if (mounted) setState(() => _actionError = exception.message);
    } finally {
      if (mounted) setState(() => _processingAction = null);
    }
  }

  Future<void> _sendResponse(DepartmentComplaint complaint) async {
    final responseText = _responseController.text.trim();
    if (responseText.isEmpty) {
      setState(() => _actionError = 'Enter an official response.');
      return;
    }
    if (responseText.length > 2000) {
      setState(
        () => _actionError = 'The response must be 2,000 characters or fewer.',
      );
      return;
    }

    setState(() {
      _processingAction = 'response';
      _actionError = null;
    });
    try {
      await widget.complaintService.addOfficialResponse(
        complaintId: complaint.id,
        responseText: responseText,
      );
      if (!mounted) return;
      await _loadComplaints();
      if (!mounted) return;
      _responseController.clear();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Official response sent to the student.')),
      );
    } on ApiException catch (exception) {
      if (mounted) setState(() => _actionError = exception.message);
    } finally {
      if (mounted) setState(() => _processingAction = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _buildHeader(context),
        const SizedBox(height: 18),
        _buildFilters(context),
        const SizedBox(height: 18),
        if (_isLoading)
          const SizedBox(
            height: 260,
            child: CcLoadingIndicator(
              message: 'Loading department complaints…',
            ),
          )
        else if (_errorMessage != null)
          CcErrorState(message: _errorMessage!, onRetry: _loadComplaints)
        else
          _buildWorkspace(context),
      ],
    );
  }

  Widget _buildHeader(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Department Complaint Queue',
                style: Theme.of(context).textTheme.headlineMedium
                    ?.copyWith(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 6),
              Text(
                'Review complaints assigned to your department and respond to students.',
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 12),
              CcStatusChip(
                label:
                    '${_complaints.length} ${_complaints.length == 1 ? 'complaint' : 'complaints'} in queue',
                tone: CcStatusTone.info,
              ),
            ],
          ),
        ),
        const SizedBox(width: 8),
        IconButton(
          key: const Key('refresh-department-complaints'),
          tooltip: 'Refresh department complaints',
          onPressed: _isLoading || _processingAction != null
              ? null
              : _loadComplaints,
          icon: const Icon(Icons.refresh),
        ),
      ],
    );
  }

  Widget _buildFilters(BuildContext context) {
    return CcCard(
      padding: const EdgeInsets.all(16),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final compact = constraints.maxWidth < 640;
          final searchWidth = compact
              ? constraints.maxWidth
              : constraints.maxWidth * 0.4;
          final filterWidth = compact
              ? constraints.maxWidth
              : (constraints.maxWidth - searchWidth - 28) / 2;
          return Wrap(
            spacing: 14,
            runSpacing: 12,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              SizedBox(
                width: searchWidth,
                child: CcTextField(
                  key: const Key('department-complaint-search'),
                  controller: _searchController,
                  label: 'Search complaints',
                  hint: 'Search title, description, or student',
                  prefixIcon: Icons.search,
                  maxLength: 120,
                  onChanged: (_) => _updateFilters(),
                ),
              ),
              SizedBox(
                width: filterWidth,
                child: DropdownButtonFormField<String?>(
                  key: const Key('department-complaint-status-filter'),
                  initialValue: _statusFilter,
                  isExpanded: true,
                  decoration: const InputDecoration(labelText: 'Status'),
                  items: [
                    const DropdownMenuItem<String?>(
                      value: null,
                      child: Text('All statuses'),
                    ),
                    for (final status in complaintStatuses)
                      DropdownMenuItem<String?>(
                        value: status,
                        child: Text(status),
                      ),
                  ],
                  onChanged: (value) =>
                      _updateFilters(status: value, updateStatus: true),
                ),
              ),
              SizedBox(
                width: filterWidth,
                child: DropdownButtonFormField<String?>(
                  key: const Key('department-complaint-category-filter'),
                  initialValue: _categoryFilter,
                  isExpanded: true,
                  decoration: const InputDecoration(labelText: 'Category'),
                  items: [
                    const DropdownMenuItem<String?>(
                      value: null,
                      child: Text('All categories'),
                    ),
                    for (final category in _categories)
                      DropdownMenuItem<String?>(
                        value: category,
                        child: Text(category),
                      ),
                  ],
                  onChanged: (value) =>
                      _updateFilters(category: value, updateCategory: true),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildWorkspace(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final complaintList = _buildComplaintList(context);
        final details = _selectedComplaint == null
            ? CcEmptyState(
                title: _complaints.isEmpty
                    ? 'No complaints in your department'
                    : 'No complaints match these filters',
                message: _complaints.isEmpty
                    ? 'New department complaints will appear here.'
                    : 'Adjust or clear the filters to find a complaint.',
                icon: Icons.inbox_outlined,
                actionLabel: _complaints.isNotEmpty ? 'Clear filters' : null,
                onAction: _complaints.isNotEmpty ? _clearFilters : null,
              )
            : _buildComplaintDetails(context, _selectedComplaint!);

        if (constraints.maxWidth >= 1000) {
          return Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(flex: 7, child: complaintList),
              const SizedBox(width: 20),
              Expanded(flex: 5, child: details),
            ],
          );
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [complaintList, const SizedBox(height: 18), details],
        );
      },
    );
  }

  Widget _buildComplaintList(BuildContext context) {
    final complaints = _visibleComplaints;
    if (complaints.isEmpty) {
      final hasFilters =
          _statusFilter != null ||
          _categoryFilter != null ||
          _searchController.text.trim().isNotEmpty;
      return CcEmptyState(
        title: hasFilters ? 'No matching complaints' : 'No complaints yet',
        message: hasFilters
            ? 'Try another status, category, or search term.'
            : 'New complaints assigned to your department will appear here.',
        icon: Icons.inbox_outlined,
        actionLabel: hasFilters ? 'Clear filters' : null,
        onAction: hasFilters ? _clearFilters : null,
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'Assigned Complaints',
          style: Theme.of(context).textTheme.titleLarge
              ?.copyWith(fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 12),
        for (var index = 0; index < complaints.length; index++) ...[
          if (index > 0) const SizedBox(height: 12),
          _ComplaintQueueCard(
            key: ValueKey('department-complaint-${complaints[index].id}'),
            complaint: complaints[index],
            selected: complaints[index].id == _selectedComplaintId,
            onTap: () => _selectComplaint(complaints[index]),
          ),
        ],
      ],
    );
  }

  Widget _buildComplaintDetails(
    BuildContext context,
    DepartmentComplaint complaint,
  ) {
    final isProcessing = _processingAction != null;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        CcCard(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Wrap(
                spacing: 8,
                runSpacing: 8,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Text(
                    '#CMP-${complaint.id}',
                    style: Theme.of(context).textTheme.labelLarge?.copyWith(
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                  ),
                  CcStatusChip(label: complaint.category),
                  CcStatusChip(
                    label: complaint.status,
                    tone: complaintStatusTone(complaint.status),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Text(
                complaint.title,
                style: Theme.of(context).textTheme.titleLarge
                    ?.copyWith(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 10),
              Text(
                complaint.description,
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  height: 1.5,
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 16),
              Divider(height: 1, color: Theme.of(context).dividerColor),
              const SizedBox(height: 14),
              _ComplaintInfoRow(label: 'Student', value: complaint.studentName),
              const SizedBox(height: 10),
              _ComplaintInfoRow(label: 'Priority', value: complaint.priority),
              const SizedBox(height: 10),
              _ComplaintInfoRow(
                label: 'Submitted',
                value: formatComplaintDate(
                  complaint.createdAt,
                  includeTime: true,
                ),
              ),
              if (complaint.attachments.isNotEmpty) ...[
                const SizedBox(height: 16),
                Divider(height: 1, color: Theme.of(context).dividerColor),
                const SizedBox(height: 14),
                Text(
                  'Evidence Images',
                  style: Theme.of(context).textTheme.titleMedium
                      ?.copyWith(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 12,
                  runSpacing: 12,
                  children: [
                    for (final attachment in complaint.attachments)
                      SizedBox(
                        key: ValueKey('department-evidence-${attachment.id}'),
                        width: 240,
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(12),
                          child: ComplaintEvidenceView(
                            complaintService: widget.complaintService,
                            imageUrl: attachment.imageUrl,
                            height: 160,
                          ),
                        ),
                      ),
                  ],
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 14),
        _buildHistoryAvailabilityNote(context),
        const SizedBox(height: 14),
        CcCard(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Update Complaint Status',
                style: Theme.of(context).textTheme.titleMedium
                    ?.copyWith(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 14),
              DropdownButtonFormField<String>(
                key: ValueKey('status-update-${complaint.id}'),
                initialValue: _statusDraft ?? complaint.status,
                isExpanded: true,
                decoration: const InputDecoration(
                  labelText: 'Complaint status',
                ),
                items: [
                  for (final status in complaintStatuses)
                    DropdownMenuItem(value: status, child: Text(status)),
                ],
                onChanged: isProcessing
                    ? null
                    : (status) => setState(() => _statusDraft = status),
              ),
              const SizedBox(height: 14),
              CcTextField(
                key: const Key('department-status-remarks'),
                controller: _remarksController,
                label: 'Status remarks (optional)',
                hint: 'Add context for this status change',
                maxLength: 1000,
                minLines: 2,
                maxLines: 4,
                textCapitalization: TextCapitalization.sentences,
              ),
              if (_actionError != null) ...[
                const SizedBox(height: 12),
                CcInlineError(message: _actionError!),
              ],
              const SizedBox(height: 12),
              CcButton(
                key: const Key('update-department-complaint-status'),
                label: 'Update status',
                icon: Icons.sync_outlined,
                expand: true,
                isLoading: _processingAction == 'status',
                onPressed:
                    isProcessing ||
                        (_statusDraft ?? complaint.status) == complaint.status
                    ? null
                    : () => _updateStatus(complaint),
              ),
              const SizedBox(height: 22),
              Divider(height: 1, color: Theme.of(context).dividerColor),
              const SizedBox(height: 18),
              Text(
                'Official Response to Student',
                style: Theme.of(context).textTheme.titleMedium
                    ?.copyWith(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 12),
              CcTextField(
                key: const Key('department-official-response'),
                controller: _responseController,
                label: 'Response',
                hint: 'Write a clear update or resolution for the student.',
                minLines: 4,
                maxLines: 7,
                maxLength: 2000,
                textCapitalization: TextCapitalization.sentences,
              ),
              const SizedBox(height: 12),
              CcButton(
                key: const Key('send-department-official-response'),
                label: 'Send official response',
                icon: Icons.send_outlined,
                expand: true,
                isLoading: _processingAction == 'response',
                onPressed: isProcessing ? null : () => _sendResponse(complaint),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildHistoryAvailabilityNote(BuildContext context) {
    return CcCard(
      padding: const EdgeInsets.all(16),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            Icons.info_outline,
            color: Theme.of(context).colorScheme.primary,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              'The representative API does not provide complaint history or previously sent responses. This view shows the current complaint details and student name returned by the department queue.',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _clearFilters() {
    _searchController.clear();
    setState(() {
      _statusFilter = null;
      _categoryFilter = null;
      final next = _complaints.isEmpty ? null : _complaints.first;
      _selectedComplaintId = next?.id;
      _statusDraft = next?.status;
      _remarksController.clear();
      _responseController.clear();
      _actionError = null;
    });
  }
}

class _ComplaintQueueCard extends StatelessWidget {
  const _ComplaintQueueCard({
    required this.complaint,
    required this.selected,
    required this.onTap,
    super.key,
  });

  final DepartmentComplaint complaint;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return CcCard(
      onTap: onTap,
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            spacing: 8,
            runSpacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(
                '#CMP-${complaint.id}',
                style: Theme.of(context).textTheme.labelMedium?.copyWith(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
              ),
              CcStatusChip(label: complaint.category),
              CcStatusChip(
                label: complaint.status,
                tone: complaintStatusTone(complaint.status),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            complaint.title,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(context).textTheme.titleMedium
                ?.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 6),
          Text(
            'Submitted by ${complaint.studentName} · ${formatComplaintDate(complaint.createdAt)}',
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 12),
          Divider(height: 1, color: Theme.of(context).dividerColor),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: Text(
                  selected
                      ? 'Selected for review'
                      : 'Priority: ${complaint.priority}',
                  style: Theme.of(context).textTheme.labelMedium?.copyWith(
                    color: selected
                        ? Theme.of(context).colorScheme.primary
                        : Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                ),
              ),
              Icon(
                Icons.arrow_forward,
                size: 18,
                color: Theme.of(context).colorScheme.primary,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _ComplaintInfoRow extends StatelessWidget {
  const _ComplaintInfoRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Text(
            label,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
        ),
        const SizedBox(width: 12),
        Flexible(
          child: Text(
            value,
            textAlign: TextAlign.end,
            style: Theme.of(context).textTheme.labelLarge,
          ),
        ),
      ],
    );
  }
}
