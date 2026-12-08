import 'package:material_ui/material_ui.dart';

class CcCard extends StatelessWidget {
  const CcCard({
    required this.child,
    this.padding = const EdgeInsets.all(24),
    this.borderColor,
    this.onTap,
    super.key,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final Color? borderColor;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final decoration = BoxDecoration(
      color: Theme.of(context).colorScheme.surface,
      borderRadius: BorderRadius.circular(16),
      border: Border.all(color: borderColor ?? Theme.of(context).dividerColor),
      boxShadow: Theme.of(context).brightness == Brightness.dark
          ? null
          : const [
              BoxShadow(
                color: Color(0x0A101827),
                blurRadius: 12,
                offset: Offset(0, 4),
              ),
            ],
    );

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Ink(decoration: decoration, padding: padding, child: child),
      ),
    );
  }
}
