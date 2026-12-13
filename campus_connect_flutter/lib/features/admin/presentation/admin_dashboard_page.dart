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
        const SizedBox(height: 4),
        Text(
          'Manage the administrative work currently supported by CampusConnect.',
          style: Theme.of(context).textTheme.bodyLarge
              ?.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant),
        ),
        const SizedBox(height: 16),
        if (_isLoading)
          const CcLoadingIndicator(message: 'Loading administrator tasks…')
        else if (_errorMessage != null)
          CcErrorState(message: _errorMessage!, onRetry: _loadPendingCount)
        else
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              CcCard(
                padding: const EdgeInsets.all(16),
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    final compact = constraints.maxWidth < 560;
                    final summary = Row(
                      children: [
                        Container(
                          width: 48,
                          height: 48,
                          decoration: BoxDecoration(
                            color: AppColors.indigoContainer,
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: const Icon(
                            Icons.how_to_reg_outlined,
                            color: AppColors.electricIndigo,
                            size: 22,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Pending Registrations',
                                style: Theme.of(context).textTheme.titleMedium
                                    ?.copyWith(fontWeight: FontWeight.w700),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                _pendingCount == 0
                                    ? 'There are no student registrations to review.'
                                    : '$_pendingCount student ${_pendingCount == 1 ? 'registration' : 'registrations'} need review.',
                                style: Theme.of(context).textTheme.bodySmall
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
                          const SizedBox(height: 16),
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
                        const SizedBox(width: 16),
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
              const SizedBox(height: 12),
              CcCard(
                padding: const EdgeInsets.all(16),
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    final compact = constraints.maxWidth < 560;
                    final summary = Row(
                      children: [
                        Container(
                          width: 48,
                          height: 48,
                          decoration: BoxDecoration(
                            color: AppColors.indigoContainer,
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: const Icon(
                            Icons.assignment_ind_outlined,
                            color: AppColors.electricIndigo,
                            size: 22,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Manage Representatives',
                                style: Theme.of(context).textTheme.titleMedium
                                    ?.copyWith(fontWeight: FontWeight.w700),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                'Assign Department Representatives from approved students.',
                                style: Theme.of(context).textTheme.bodySmall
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
                          const SizedBox(height: 16),
                          CcButton(
                            label: 'Manage representatives',
                            icon: Icons.arrow_forward,
                            expand: true,
                            onPressed: () => context.go('/admin/representatives'),
                          ),
                        ],
                      );
                    }

                    return Row(
                      children: [
                        Expanded(child: summary),
                        const SizedBox(width: 16),
                        CcButton(
                          label: 'Manage representatives',
                          icon: Icons.arrow_forward,
                          onPressed: () => context.go('/admin/representatives'),
                        ),
                      ],
                    );
                  },
                ),
              ),
            ],
          ),
        const SizedBox(height: 16),
        Text(
          'Administrator workflows are limited to currently implemented API endpoints.',
          style: Theme.of(context).textTheme.bodySmall
              ?.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant),
        ),
      ],
    );
  }
}
