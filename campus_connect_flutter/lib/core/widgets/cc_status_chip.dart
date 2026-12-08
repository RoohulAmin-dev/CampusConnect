import 'package:material_ui/material_ui.dart';

import '../theme/app_colors.dart';

enum CcStatusTone { neutral, info, success, warning, danger }

class CcStatusChip extends StatelessWidget {
  const CcStatusChip({
    required this.label,
    this.tone = CcStatusTone.neutral,
    super.key,
  });

  final String label;
  final CcStatusTone tone;

  @override
  Widget build(BuildContext context) {
    final colors = switch (tone) {
      CcStatusTone.neutral => (
        background: Theme.of(context).colorScheme.surfaceContainerLow,
        foreground: Theme.of(context).colorScheme.onSurfaceVariant,
      ),
      CcStatusTone.info => (
        background: AppColors.indigoContainer,
        foreground: AppColors.indigo,
      ),
      CcStatusTone.success => (
        background: AppColors.successContainer,
        foreground: AppColors.tealInk,
      ),
      CcStatusTone.warning => (
        background: AppColors.warningContainer,
        foreground: const Color(0xFF904D00),
      ),
      CcStatusTone.danger => (
        background: AppColors.errorContainer,
        foreground: AppColors.error,
      ),
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: colors.background,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        style: Theme.of(context).textTheme.labelSmall
            ?.copyWith(color: colors.foreground, fontWeight: FontWeight.w600),
      ),
    );
  }
}
