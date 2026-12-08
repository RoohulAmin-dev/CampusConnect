import 'package:material_ui/material_ui.dart';

enum CcButtonStyle { primary, secondary, quiet, danger }

class CcButton extends StatelessWidget {
  const CcButton({
    required this.label,
    required this.onPressed,
    this.icon,
    this.style = CcButtonStyle.primary,
    this.isLoading = false,
    this.expand = false,
    super.key,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final CcButtonStyle style;
  final bool isLoading;
  final bool expand;

  @override
  Widget build(BuildContext context) {
    final child = Row(
      mainAxisSize: expand ? MainAxisSize.max : MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        if (isLoading)
          const SizedBox(
            width: 18,
            height: 18,
            child: CircularProgressIndicator(strokeWidth: 2),
          )
        else if (icon != null)
          Icon(icon, size: 18),
        if (isLoading || icon != null) const SizedBox(width: 9),
        Text(label),
      ],
    );
    final handler = isLoading ? null : onPressed;

    return switch (style) {
      CcButtonStyle.primary => FilledButton(onPressed: handler, child: child),
      CcButtonStyle.secondary => OutlinedButton(
        onPressed: handler,
        child: child,
      ),
      CcButtonStyle.quiet => TextButton(onPressed: handler, child: child),
      CcButtonStyle.danger => FilledButton(
        onPressed: handler,
        style: FilledButton.styleFrom(
          backgroundColor: Theme.of(context).colorScheme.error,
          foregroundColor: Theme.of(context).colorScheme.onError,
        ),
        child: child,
      ),
    };
  }
}
