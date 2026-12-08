import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';

import '../../../core/network/api_client.dart';
import '../../../core/widgets/cc_button.dart';
import '../../../core/widgets/cc_card.dart';
import '../../../core/widgets/cc_feedback.dart';
import '../../../core/widgets/cc_status_chip.dart';
import '../data/complaint_service.dart';
import '../data/complaint_values.dart';
import '../models/complaint.dart';
import 'complaint_presentation_helpers.dart';

class MyComplaintsPage extends StatefulWidget {
  const MyComplaintsPage({required this.complaintService, super.key});

  final ComplaintService complaintService;

  @override
  State<MyComplaintsPage> createState() => _MyComplaintsPageState();
}

class _MyComplaintsPageState extends State<MyComplaintsPage> {
  List<Complaint> _complaints = const [];
  bool _isLoading = true;
  String? _errorMessage;
  String _selectedCategory = 'All';
  String _selectedStatus = 'All';

  @override
  void initState() {
    super.initState();
    _loadComplaints();
  }

  Future<void> _loadComplaints() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });
    try {
      final complaints = await widget.complaintService.getMyComplaints();
      if (!mounted) return;
      setState(() {
        _complaints = complaints;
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

  List<Complaint> get _filteredComplaints {
    return _complaints
        .where((complaint) {
          final matchesCategory =
              _selectedCategory == 'All' ||
              complaint.category == _selectedCategory;
          final matchesStatus =
              _selectedStatus == 'All' || complaint.status == _selectedStatus;
          return matchesCategory && matchesStatus;
        })
        .toList(growable: false);
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final wideLayout = constraints.maxWidth >= 1100;
        final content = Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _buildHeader(context, compact: constraints.maxWidth < 640),
            const SizedBox(height: 20),
            _buildFilters(context, constraints.maxWidth),
            const SizedBox(height: 20),
            if (_isLoading)
              const SizedBox(
                height: 220,
                child: CcLoadingIndicator(message: 'Loading your complaints…'),
              )
            else if (_errorMessage != null)
              CcErrorState(message: _errorMessage!, onRetry: _loadComplaints)
            else if (wideLayout)
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(flex: 8, child: _buildComplaintList(context)),
                  const SizedBox(width: 24),
                  const Expanded(flex: 4, child: _ComplaintLifecycle()),
                ],
              )
            else ...[
              _buildComplaintList(context),
              const SizedBox(height: 20),
              const _ComplaintLifecycle(),
            ],
          ],
        );
        if (constraints.maxHeight.isFinite) {
          return SingleChildScrollView(child: content);
        }
        return content;
      },
    );
  }

  Widget _buildHeader(BuildContext context, {required bool compact}) {
    final title = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'My Complaints',
          style: Theme.of(context).textTheme.headlineMedium
              ?.copyWith(fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 6),
        Text(
          'Track your submitted complaints and department updates.',
          style: Theme.of(context).textTheme.bodyMedium
              ?.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant),
        ),
      ],
    );
    final actions = Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        CcButton(
          label: 'Submit Complaint',
          icon: Icons.add,
          onPressed: () => context.go('/complaints/submit'),
        ),
        IconButton(
          key: const Key('refresh-my-complaints'),
          tooltip: 'Refresh complaints',
          onPressed: _isLoading ? null : _loadComplaints,
          icon: const Icon(Icons.refresh),
        ),
      ],
    );

    if (compact) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [title, const SizedBox(height: 16), actions],
      );
    }
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Expanded(child: title),
        actions,
      ],
    );
  }

  Widget _buildFilters(BuildContext context, double maxWidth) {
    final filterWidth = maxWidth < 640
        ? (maxWidth > 32 ? maxWidth - 32 : maxWidth)
        : (maxWidth / 2 - 20).clamp(220.0, 320.0).toDouble();
    return CcCard(
      padding: const EdgeInsets.all(16),
      child: Wrap(
        spacing: 14,
        runSpacing: 12,
        children: [
          SizedBox(
            width: filterWidth,
            child: DropdownButtonFormField<String>(
              initialValue: _selectedCategory,
              isExpanded: true,
              menuMaxHeight: 320,
              decoration: const InputDecoration(labelText: 'Category'),
              items: [
                const DropdownMenuItem(
                  value: 'All',
                  child: Text('All categories'),
                ),
                for (final category in complaintCategories)
                  DropdownMenuItem(
                    value: category,
                    child: Text(category, overflow: TextOverflow.ellipsis),
                  ),
              ],
              onChanged: (value) {
                if (value != null) {
                  setState(() => _selectedCategory = value);
                }
              },
            ),
          ),
          SizedBox(
            width: filterWidth,
            child: DropdownButtonFormField<String>(
              initialValue: _selectedStatus,
              isExpanded: true,
              menuMaxHeight: 320,
              decoration: const InputDecoration(labelText: 'Status'),
              items: [
                const DropdownMenuItem(
                  value: 'All',
                  child: Text('All statuses'),
                ),
                for (final status in complaintStatuses)
                  DropdownMenuItem(value: status, child: Text(status)),
              ],
              onChanged: (value) {
                if (value != null) {
                  setState(() => _selectedStatus = value);
                }
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildComplaintList(BuildContext context) {
    final complaints = _filteredComplaints;
    if (complaints.isEmpty && _complaints.isEmpty) {
      return CcEmptyState(
        title: 'No complaints yet',
        message: 'When you submit a campus complaint, its status and updates will appear here.',
        icon: Icons.support_agent_outlined,
        actionLabel: 'Submit a complaint',
        onAction: () => context.go('/complaints/submit'),
      );
    }
    if (complaints.isEmpty) {
      return CcEmptyState(
        title: 'No matching complaints',
        message: 'Try adjusting the category or status filters.',
        icon: Icons.filter_alt_off_outlined,
        actionLabel: 'Clear filters',
        onAction: () {
          setState(() {
            _selectedCategory = 'All';
            _selectedStatus = 'All';
          });
        },
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: Text(
            '${complaints.length} ${complaints.length == 1 ? 'complaint' : 'complaints'}',
            style: Theme.of(context).textTheme.labelLarge,
          ),
        ),
        for (final complaint in complaints) ...[
          _ComplaintCard(
            complaint: complaint,
            onTap: () => context.go('/complaints/${complaint.id}'),
          ),
          const SizedBox(height: 14),
        ],
      ],
    );
  }
}

class _ComplaintCard extends StatelessWidget {
  const _ComplaintCard({required this.complaint, required this.onTap});

  final Complaint complaint;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return CcCard(
      onTap: onTap,
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 8,
            runSpacing: 8,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    '#${complaint.id}',
                    style: Theme.of(context).textTheme.labelMedium?.copyWith(
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                  const SizedBox(width: 10),
                  CcStatusChip(label: complaint.category),
                ],
              ),
              CcStatusChip(
                label: complaint.status,
                tone: complaintStatusTone(complaint.status),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Text(
            complaint.title,
            style: Theme.of(context).textTheme.titleMedium
                ?.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 6),
          Text(
            complaint.description,
            maxLines: 3,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 16),
          Divider(height: 1, color: Theme.of(context).dividerColor),
          const SizedBox(height: 12),
          Wrap(
            spacing: 18,
            runSpacing: 8,
            children: [
              _ComplaintMeta(
                icon: Icons.account_balance_outlined,
                label: complaint.departmentName,
              ),
              _ComplaintMeta(
                icon: Icons.calendar_today_outlined,
                label: 'Submitted ${formatComplaintDate(complaint.createdAt)}',
              ),
            ],
          ),
          const SizedBox(height: 12),
          Align(
            alignment: Alignment.centerRight,
            child: Text(
              'View details  →',
              style: Theme.of(context).textTheme.labelLarge
                  ?.copyWith(color: Theme.of(context).colorScheme.primary),
            ),
          ),
        ],
      ),
    );
  }
}

class _ComplaintMeta extends StatelessWidget {
  const _ComplaintMeta({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(
          icon,
          size: 16,
          color: Theme.of(context).colorScheme.onSurfaceVariant,
        ),
        const SizedBox(width: 6),
        Text(
          label,
          style: Theme.of(context).textTheme.bodySmall
              ?.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant),
        ),
      ],
    );
  }
}

class _ComplaintLifecycle extends StatelessWidget {
  const _ComplaintLifecycle();

  @override
  Widget build(BuildContext context) {
    return CcCard(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Complaint Lifecycle',
            style: Theme.of(context).textTheme.titleMedium
                ?.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 16),
          for (var index = 0; index < complaintStatuses.length; index++) ...[
            if (index > 0) const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: Text(
                    '${index + 1}. ${_statusDescription(complaintStatuses[index])}',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                  ),
                ),
                CcStatusChip(
                  label: complaintStatuses[index],
                  tone: complaintStatusTone(complaintStatuses[index]),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  String _statusDescription(String status) {
    return switch (status) {
      'Submitted' => 'Received',
      'UnderReview' => 'Initial review',
      'Assigned' => 'Routed to department',
      'InProgress' => 'Resolution underway',
      'Resolved' => 'Marked resolved',
      'Closed' => 'Closed',
      _ => status,
    };
  }
}
