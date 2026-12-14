import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';

import '../../../core/network/api_client.dart';
import '../../../core/widgets/cc_button.dart';
import '../../../core/widgets/cc_card.dart';
import '../../../core/widgets/cc_feedback.dart';
import '../../../core/widgets/cc_status_chip.dart';
import '../data/complaint_service.dart';
import '../models/complaint_details.dart';
import 'complaint_evidence_view.dart';
import 'complaint_presentation_helpers.dart';

class ComplaintDetailsPage extends StatefulWidget {
  const ComplaintDetailsPage({
    required this.complaintService,
    required this.complaintId,
    super.key,
  });

  final ComplaintService complaintService;
  final int complaintId;

  @override
  State<ComplaintDetailsPage> createState() => _ComplaintDetailsPageState();
}

class _ComplaintDetailsPageState extends State<ComplaintDetailsPage> {
  ComplaintDetails? _details;
  String? _errorMessage;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadDetails();
  }

  Future<void> _loadDetails() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });
    try {
      if (widget.complaintId <= 0) {
        throw const ApiException(message: 'The complaint ID is invalid.');
      }
      final details = await widget.complaintService.getComplaintDetails(
        widget.complaintId,
      );
      if (!mounted) return;
      setState(() {
        _details = details;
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

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Align(
          alignment: Alignment.centerLeft,
          child: CcButton(
            label: 'Back to My Complaints',
            icon: Icons.arrow_back,
            style: CcButtonStyle.quiet,
            onPressed: () => context.go('/complaints'),
          ),
        ),
        const SizedBox(height: 12),
        if (_isLoading)
          const SizedBox(
            height: 260,
            child: CcLoadingIndicator(message: 'Loading complaint details…'),
          )
        else if (_errorMessage != null)
          CcErrorState(message: _errorMessage!, onRetry: _loadDetails)
        else if (_details != null)
          _buildDetails(context, _details!),
      ],
    );
  }

  Widget _buildDetails(BuildContext context, ComplaintDetails details) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        CcCard(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Wrap(
                spacing: 8,
                runSpacing: 8,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Text(
                    '#${details.id}',
                    style: Theme.of(context).textTheme.labelLarge?.copyWith(
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                  ),
                  CcStatusChip(label: details.category),
                  CcStatusChip(
                    label: details.status,
                    tone: complaintStatusTone(details.status),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Text(
                details.title,
                style: Theme.of(context).textTheme.headlineSmall
                    ?.copyWith(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 12),
              Text(
                details.description,
                style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                  height: 1.55,
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
        if (details.attachments.isNotEmpty) ...[
          const SizedBox(height: 20),
          _buildEvidence(context, details),
        ],
        const SizedBox(height: 20),
        LayoutBuilder(
          builder: (context, constraints) {
            final wideLayout = constraints.maxWidth >= 950;
            final information = Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _buildAssignmentDetails(context, details),
                const SizedBox(height: 20),
                _buildOfficialResponses(context, details),
              ],
            );
            final history = _buildHistory(context, details);
            if (wideLayout) {
              return Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(flex: 8, child: information),
                  const SizedBox(width: 20),
                  Expanded(flex: 5, child: history),
                ],
              );
            }
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [information, const SizedBox(height: 20), history],
            );
          },
        ),
      ],
    );
  }

  Widget _buildEvidence(BuildContext context, ComplaintDetails details) {
    return CcCard(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Evidence Images',
            style: Theme.of(context).textTheme.titleMedium
                ?.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 14),
          Wrap(
            spacing: 12,
            runSpacing: 12,
            children: [
              for (final attachment in details.attachments)
                SizedBox(
                  key: ValueKey('complaint-evidence-${attachment.id}'),
                  width: 280,
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: ComplaintEvidenceView(
                      complaintService: widget.complaintService,
                      imageUrl: attachment.imageUrl,
                      height: 180,
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildAssignmentDetails(
    BuildContext context,
    ComplaintDetails details,
  ) {
    return CcCard(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Assignment Details',
            style: Theme.of(context).textTheme.titleMedium
                ?.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 16),
          _DetailRow(label: 'Department', value: details.departmentName),
          const SizedBox(height: 12),
          _DetailRow(
            label: 'Submitted',
            value: formatComplaintDate(details.createdAt),
          ),
          const SizedBox(height: 12),
          _DetailRow(label: 'Priority', value: details.priority),
          if (details.updatedAt != null) ...[
            const SizedBox(height: 12),
            _DetailRow(
              label: 'Last updated',
              value: formatComplaintDate(details.updatedAt!, includeTime: true),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildHistory(BuildContext context, ComplaintDetails details) {
    return CcCard(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Complaint History',
            style: Theme.of(context).textTheme.titleMedium
                ?.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 16),
          _HistoryItem(
            title: 'Submitted',
            subtitle:
                'You · ${formatComplaintDate(details.createdAt, includeTime: true)}',
            isLast: details.statusHistory.isEmpty,
          ),
          for (var index = 0; index < details.statusHistory.length; index++)
            _HistoryItem(
              entry: details.statusHistory[index],
              isLast: index == details.statusHistory.length - 1,
            ),
        ],
      ),
    );
  }

  Widget _buildOfficialResponses(
    BuildContext context,
    ComplaintDetails details,
  ) {
    return CcCard(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Official Responses',
            style: Theme.of(context).textTheme.titleMedium
                ?.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 14),
          if (details.officialResponses.isEmpty)
            Text(
              'No official responses have been added yet.',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            )
          else
            for (
              var index = 0;
              index < details.officialResponses.length;
              index++
            ) ...[
              if (index > 0) const SizedBox(height: 14),
              _OfficialResponseCard(response: details.officialResponses[index]),
            ],
        ],
      ),
    );
  }
}

class _DetailRow extends StatelessWidget {
  const _DetailRow({required this.label, required this.value});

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

class _HistoryItem extends StatelessWidget {
  const _HistoryItem({
    required this.isLast,
    this.title,
    this.subtitle,
    this.entry,
  });

  final String? title;
  final String? subtitle;
  final bool isLast;
  final ComplaintHistoryEntry? entry;

  @override
  Widget build(BuildContext context) {
    final history = entry;
    final titleText = history == null
        ? title ?? ''
        : history.previousStatus == null
        ? history.status
        : '${history.previousStatus} → ${history.status}';
    final subtitleText = history == null
        ? subtitle ?? ''
        : '${history.changedByName} · ${formatComplaintDate(history.changedAt, includeTime: true)}';

    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            width: 22,
            child: Column(
              children: [
                Container(
                  width: 10,
                  height: 10,
                  decoration: BoxDecoration(
                    color: Theme.of(context).colorScheme.primary,
                    shape: BoxShape.circle,
                  ),
                ),
                if (!isLast)
                  Expanded(
                    child: Container(
                      width: 2,
                      color: Theme.of(context).dividerColor,
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(bottom: 18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    titleText,
                    style: Theme.of(context).textTheme.labelLarge,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    subtitleText,
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                  ),
                  if (history?.remarks case final remarks?) ...[
                    const SizedBox(height: 6),
                    Text(remarks, style: Theme.of(context).textTheme.bodySmall),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _OfficialResponseCard extends StatelessWidget {
  const _OfficialResponseCard({required this.response});

  final OfficialComplaintResponse response;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            response.representativeName,
            style: Theme.of(context).textTheme.labelLarge,
          ),
          const SizedBox(height: 4),
          Text(
            formatComplaintDate(response.createdAt, includeTime: true),
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 10),
          Text(
            response.responseText,
            style: Theme.of(context).textTheme.bodyMedium,
          ),
        ],
      ),
    );
  }
}
