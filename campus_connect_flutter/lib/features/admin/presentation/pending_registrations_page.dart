import 'package:material_ui/material_ui.dart';

import '../../../core/network/api_client.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/cc_avatar.dart';
import '../../../core/widgets/cc_button.dart';
import '../../../core/widgets/cc_card.dart';
import '../../../core/widgets/cc_feedback.dart';
import '../../../core/widgets/cc_status_chip.dart';
import '../data/admin_approval_service.dart';
import '../models/pending_registration.dart';

class PendingRegistrationsPage extends StatefulWidget {
  const PendingRegistrationsPage({required this.approvalService, super.key});

  final AdminApprovalService approvalService;

  @override
  State<PendingRegistrationsPage> createState() =>
      _PendingRegistrationsPageState();
}

class _PendingRegistrationsPageState extends State<PendingRegistrationsPage> {
  List<PendingRegistration> _registrations = const [];
  bool _isLoading = true;
  String? _errorMessage;
  int? _processingUserId;

  @override
  void initState() {
    super.initState();
    _loadRegistrations();
  }

  Future<void> _loadRegistrations({bool showLoading = true}) async {
    if (showLoading) {
      setState(() {
        _isLoading = true;
        _errorMessage = null;
      });
    }

    try {
      final registrations = await widget.approvalService
          .getPendingRegistrations();
      if (!mounted) return;
      setState(() {
        _registrations = registrations;
        _errorMessage = null;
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

  Future<void> _decide(
    PendingRegistration registration, {
    required bool approve,
  }) async {
    final confirmed = await showCcConfirmationDialog(
      context,
      title: approve ? 'Approve registration?' : 'Reject registration?',
      message: approve
          ? 'Approve ${registration.fullName} to sign in to CampusConnect?'
          : 'Reject ${registration.fullName}’s registration? They will not be able to sign in.',
      confirmLabel: approve ? 'Approve' : 'Reject',
      isDestructive: !approve,
    );
    if (!confirmed || !mounted) return;

    setState(() => _processingUserId = registration.userId);
    try {
      if (approve) {
        await widget.approvalService.approve(registration.userId);
      } else {
        await widget.approvalService.reject(registration.userId);
      }
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            approve
                ? '${registration.fullName} is approved.'
                : '${registration.fullName} was rejected.',
          ),
        ),
      );
      await _loadRegistrations(showLoading: false);
    } on ApiException catch (exception) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(exception.message)));
    } finally {
      if (mounted) setState(() => _processingUserId = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Pending Registrations',
                    style: Theme.of(context).textTheme.headlineMedium
                        ?.copyWith(fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Review student accounts before granting campus access.',
                    style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            IconButton(
              key: const Key('refresh-pending-registrations'),
              tooltip: 'Refresh pending registrations',
              onPressed: _isLoading || _processingUserId != null
                  ? null
                  : () => _loadRegistrations(),
              icon: const Icon(Icons.refresh),
            ),
          ],
        ),
        const SizedBox(height: 24),
        if (_isLoading && _registrations.isEmpty)
          const SizedBox(
            height: 260,
            child: CcLoadingIndicator(
              message: 'Loading pending registrations…',
            ),
          )
        else if (_errorMessage != null && _registrations.isEmpty)
          CcErrorState(message: _errorMessage!, onRetry: _loadRegistrations)
        else if (_registrations.isEmpty)
          const CcEmptyState(
            title: 'No pending registrations',
            message: 'New student sign-ups will appear here for review.',
            icon: Icons.task_alt_outlined,
          )
        else ...[
          if (_errorMessage != null) ...[
            CcInlineError(message: _errorMessage!),
            const SizedBox(height: 16),
          ],
          for (final registration in _registrations) ...[
            _PendingRegistrationCard(
              registration: registration,
              isProcessing: _processingUserId == registration.userId,
              actionsDisabled: _processingUserId != null,
              onApprove: () => _decide(registration, approve: true),
              onReject: () => _decide(registration, approve: false),
            ),
            const SizedBox(height: 14),
          ],
        ],
      ],
    );
  }
}

class _PendingRegistrationCard extends StatelessWidget {
  const _PendingRegistrationCard({
    required this.registration,
    required this.isProcessing,
    required this.actionsDisabled,
    required this.onApprove,
    required this.onReject,
  });

  final PendingRegistration registration;
  final bool isProcessing;
  final bool actionsDisabled;
  final VoidCallback onApprove;
  final VoidCallback onReject;

  @override
  Widget build(BuildContext context) {
    final formattedDate = MaterialLocalizations.of(context)
        .formatMediumDate(registration.createdAt.toLocal());
    final departmentOrUniversity =
        registration.departmentName ?? registration.universityCode;

    return CcCard(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CcAvatar(name: registration.fullName, size: 46),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      registration.fullName,
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      registration.email,
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              const CcStatusChip(label: 'Pending', tone: CcStatusTone.warning),
            ],
          ),
          const SizedBox(height: 18),
          Wrap(
            spacing: 24,
            runSpacing: 10,
            children: [
              _RegistrationDetail(
                icon: Icons.badge_outlined,
                label: registration.registrationNo,
              ),
              _RegistrationDetail(
                icon: Icons.account_balance_outlined,
                label: departmentOrUniversity,
              ),
              _RegistrationDetail(
                icon: Icons.calendar_today_outlined,
                label: 'Registered $formattedDate',
              ),
            ],
          ),
          const SizedBox(height: 18),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              CcButton(
                label: 'Approve',
                icon: Icons.check,
                isLoading: isProcessing,
                onPressed: actionsDisabled ? null : onApprove,
              ),
              CcButton(
                label: 'Reject',
                icon: Icons.close,
                style: CcButtonStyle.secondary,
                onPressed: actionsDisabled ? null : onReject,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _RegistrationDetail extends StatelessWidget {
  const _RegistrationDetail({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 16, color: AppColors.textMuted),
        const SizedBox(width: 7),
        Text(label, style: Theme.of(context).textTheme.bodySmall),
      ],
    );
  }
}
