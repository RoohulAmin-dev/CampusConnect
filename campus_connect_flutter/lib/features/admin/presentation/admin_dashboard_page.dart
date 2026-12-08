import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';

import '../../../core/network/api_client.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/cc_button.dart';
import '../../../core/widgets/cc_card.dart';
import '../../../core/widgets/cc_feedback.dart';
import '../data/admin_approval_service.dart';

class AdminDashboardPage extends StatefulWidget {
  const AdminDashboardPage({required this.approvalService, super.key});

  final AdminApprovalService approvalService;

  @override
  State<AdminDashboardPage> createState() => _AdminDashboardPageState();
}

class _AdminDashboardPageState extends State<AdminDashboardPage> {
  bool _isLoading = true;
  String? _errorMessage;
  int _pendingCount = 0;

  @override
  void initState() {
    super.initState();
    _loadPendingCount();
  }

  Future<void> _loadPendingCount() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final registrations = await widget.approvalService
          .getPendingRegistrations();
      if (!mounted) return;
      setState(() {
        _pendingCount = registrations.length;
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
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Administrator Console',
          style: Theme.of(context).textTheme.headlineMedium
              ?.copyWith(fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 8),
        Text(
          'Manage the administrative work currently supported by CampusConnect.',
          style: Theme.of(context).textTheme.bodyLarge
              ?.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant),
        ),
        const SizedBox(height: 24),
        if (_isLoading)
          const CcLoadingIndicator(message: 'Loading administrator tasks…')
        else if (_errorMessage != null)
          CcErrorState(message: _errorMessage!, onRetry: _loadPendingCount)
        else
          CcCard(
            padding: const EdgeInsets.all(24),
            child: LayoutBuilder(
              builder: (context, constraints) {
                final compact = constraints.maxWidth < 560;
                final summary = Row(
                  children: [
                    Container(
                      width: 52,
                      height: 52,
                      decoration: BoxDecoration(
                        color: AppColors.indigoContainer,
                        borderRadius: BorderRadius.circular(15),
                      ),
                      child: const Icon(
                        Icons.how_to_reg_outlined,
                        color: AppColors.electricIndigo,
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Pending Registrations',
                            style: Theme.of(context).textTheme.titleLarge
                                ?.copyWith(fontWeight: FontWeight.w700),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            _pendingCount == 0
                                ? 'There are no student registrations to review.'
                                : '$_pendingCount student ${_pendingCount == 1 ? 'registration' : 'registrations'} need review.',
                            style: Theme.of(context).textTheme.bodyMedium
                                ?.copyWith(
                                  color: Theme.of(context)
                                      .colorScheme
                                      .onSurfaceVariant,
                                ),
                          ),
                        ],
                      ),
                    ),
                  ],
                );

                if (compact) {
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      summary,
                      const SizedBox(height: 20),
                      CcButton(
                        label: 'Review registrations',
                        icon: Icons.arrow_forward,
                        expand: true,
                        onPressed: () => context.go('/admin/registrations'),
                      ),
                    ],
                  );
                }

                return Row(
                  children: [
                    Expanded(child: summary),
                    const SizedBox(width: 20),
                    CcButton(
                      label: 'Review registrations',
                      icon: Icons.arrow_forward,
                      onPressed: () => context.go('/admin/registrations'),
                    ),
                  ],
                );
              },
            ),
          ),
        const SizedBox(height: 20),
        Text(
          'Only tasks backed by the current API are shown here. Additional admin workflows need corresponding backend support before they can be enabled.',
          style: Theme.of(context).textTheme.bodySmall
              ?.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant),
        ),
      ],
    );
  }
}
