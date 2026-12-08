import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/theme_controller.dart';
import '../../../core/widgets/cc_card.dart';
import '../../../core/widgets/cc_feedback.dart';
import '../../auth/presentation/session_controller.dart';

class SettingsPage extends StatelessWidget {
  const SettingsPage({
    required this.session,
    required this.themeController,
    super.key,
  });

  final SessionController session;
  final ThemeController themeController;

  @override
  Widget build(BuildContext context) {
    final user = session.user;
    if (user == null) return const SizedBox.shrink();

    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 820),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            CcCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Appearance',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Choose how CampusConnect looks on this device.',
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 18),
                  RadioGroup<ThemeMode>(
                    groupValue: themeController.themeMode,
                    onChanged: (value) {
                      if (value != null) _selectTheme(value);
                    },
                    child: LayoutBuilder(
                      builder: (context, constraints) {
                        final columns = constraints.maxWidth >= 540 ? 2 : 1;
                        const spacing = 12.0;
                        final itemWidth =
                            (constraints.maxWidth - spacing * (columns - 1)) /
                            columns;
                        return Wrap(
                          spacing: spacing,
                          runSpacing: spacing,
                          children: [
                            SizedBox(
                              width: itemWidth,
                              child: _ThemeOption(
                                title: 'Light mode',
                                description:
                                    'Cloud surfaces and clear contrast',
                                icon: Icons.light_mode_outlined,
                                value: ThemeMode.light,
                                selected:
                                    themeController.themeMode ==
                                    ThemeMode.light,
                                onTap: () => _selectTheme(ThemeMode.light),
                              ),
                            ),
                            SizedBox(
                              width: itemWidth,
                              child: _ThemeOption(
                                title: 'Dark mode',
                                description: 'A comfortable low-light palette',
                                icon: Icons.dark_mode_outlined,
                                value: ThemeMode.dark,
                                selected:
                                    themeController.themeMode == ThemeMode.dark,
                                onTap: () => _selectTheme(ThemeMode.dark),
                              ),
                            ),
                          ],
                        );
                      },
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            CcCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'University account',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Your identity details are provided by your university account.',
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 18),
                  const Divider(height: 1),
                  const SizedBox(height: 14),
                  _AccountSetting(label: 'Name', value: user.fullName),
                  _AccountSetting(label: 'Email', value: user.email),
                  _AccountSetting(
                    label: 'University',
                    value: user.universityCode,
                  ),
                  _AccountSetting(
                    label: 'Role',
                    value: user.roles.isEmpty
                        ? 'Campus member'
                        : user.roles.map(_formatRole).join(', '),
                    isLast: true,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            CcCard(
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final compact = constraints.maxWidth < 520;
                  final content = Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Session',
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Sign out of CampusConnect on this browser.',
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  );
                  final signOutButton = OutlinedButton.icon(
                    onPressed: () => _confirmSignOut(context),
                    icon: const Icon(Icons.logout, size: 18),
                    label: const Text('Sign out'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Theme.of(context).colorScheme.error,
                      side: BorderSide(
                        color: Theme.of(context).colorScheme.error,
                      ),
                    ),
                  );

                  if (compact) {
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        content,
                        const SizedBox(height: 16),
                        Align(
                          alignment: Alignment.centerLeft,
                          child: signOutButton,
                        ),
                      ],
                    );
                  }
                  return Row(
                    children: [
                      Expanded(child: content),
                      const SizedBox(width: 16),
                      signOutButton,
                    ],
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _selectTheme(ThemeMode themeMode) {
    if (themeController.themeMode == themeMode) return;
    themeController.toggle();
  }

  Future<void> _confirmSignOut(BuildContext context) async {
    final shouldSignOut = await showCcConfirmationDialog(
      context,
      title: 'Sign out?',
      message: 'You can sign back in with your university account at any time.',
      confirmLabel: 'Sign out',
      isDestructive: true,
    );
    if (!shouldSignOut || !context.mounted) return;
    await session.signOut();
    if (context.mounted) context.go('/auth/login');
  }

  String _formatRole(String role) {
    return switch (role) {
      'DepartmentRepresentative' => 'Department Representative',
      'Administrator' => 'Administrator',
      'Student' => 'Student',
      _ => role,
    };
  }
}

class _ThemeOption extends StatelessWidget {
  const _ThemeOption({
    required this.title,
    required this.description,
    required this.icon,
    required this.value,
    required this.selected,
    required this.onTap,
  });

  final String title;
  final String description;
  final IconData icon;
  final ThemeMode value;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Material(
      color: selected
          ? colorScheme.primaryContainer.withValues(alpha: 0.45)
          : colorScheme.surface,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          constraints: const BoxConstraints(minHeight: 88),
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: selected
                  ? colorScheme.primary
                  : Theme.of(context).dividerColor,
              width: selected ? 2 : 1,
            ),
          ),
          child: Row(
            children: [
              Radio<ThemeMode>(value: value),
              Icon(icon, color: colorScheme.primary),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      title,
                      style: Theme.of(context).textTheme.titleSmall
                          ?.copyWith(fontWeight: FontWeight.w700),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      description,
                      style: Theme.of(context).textTheme.bodySmall
                          ?.copyWith(color: colorScheme.onSurfaceVariant),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _AccountSetting extends StatelessWidget {
  const _AccountSetting({
    required this.label,
    required this.value,
    this.isLast = false,
  });

  final String label;
  final String value;
  final bool isLast;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(top: 12, bottom: isLast ? 0 : 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 120,
            child: Text(
              label,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              value,
              textAlign: TextAlign.end,
              style: Theme.of(context).textTheme.bodyMedium
                  ?.copyWith(fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
  }
}
