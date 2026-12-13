import 'package:file_picker/file_picker.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';

import '../../../core/network/api_client.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/cc_authenticated_avatar.dart';
import '../../../core/widgets/cc_card.dart';
import '../../auth/presentation/session_controller.dart';

class ProfilePage extends StatefulWidget {
  const ProfilePage({required this.session, super.key});

  final SessionController session;

  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  static const _maximumImageSizeBytes = 5 * 1024 * 1024;
  static const _allowedImageExtensions = {'jpg', 'jpeg', 'png', 'webp'};

  bool _isUploading = false;
  String? _uploadError;
  String? _uploadSuccess;

  @override
  void initState() {
    super.initState();
    widget.session.addListener(_onSessionChanged);
  }

  @override
  void dispose() {
    widget.session.removeListener(_onSessionChanged);
    super.dispose();
  }

  void _onSessionChanged() {
    if (mounted) setState(() {});
  }

  Future<void> _pickAndUploadImage() async {
    try {
      final result = await FilePicker.pickFiles(
        type: FileType.custom,
        allowedExtensions: _allowedImageExtensions.toList(),
      );
      if (result.isEmpty || !mounted) return;
      final file = result.first;

      final extension = file.extension?.toLowerCase();
      if (extension == null || !_allowedImageExtensions.contains(extension)) {
        setState(() => _uploadError = 'Use a JPEG, PNG, or WebP image.');
        return;
      }
      final size = await file.length();
      if (size == null) {
        setState(
          () => _uploadError = 'The file size could not be read.',
        );
        return;
      }
      if (size > _maximumImageSizeBytes) {
        setState(
          () => _uploadError = 'Images must be 5 MB or smaller.',
        );
        return;
      }
      final bytes = await file.readAsBytes();
      if (bytes.isEmpty || bytes.lengthInBytes != size) {
        setState(() => _uploadError = 'The file could not be read.');
        return;
      }

      setState(() {
        _isUploading = true;
        _uploadError = null;
        _uploadSuccess = null;
      });
      await widget.session.uploadProfileImage(
        bytes: bytes,
        fileName: file.name,
      );
      if (!mounted) return;
      setState(() {
        _isUploading = false;
        _uploadSuccess = 'Profile picture updated.';
      });
    } on PlatformException catch (exception) {
      if (mounted) {
        setState(() {
          _isUploading = false;
          _uploadError =
              exception.message ?? 'The image picker could not be opened.';
        });
      }
    } on ApiException catch (exception) {
      if (mounted) {
        setState(() {
          _isUploading = false;
          _uploadError = exception.message;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = widget.session.user;
    if (user == null) return const SizedBox.shrink();
    final roles = user.roles.map(_formatRole).toList();

    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 1040),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            CcCard(
              padding: const EdgeInsets.all(24),
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final compact = constraints.maxWidth < 520;
                  return Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          CcAuthenticatedAvatar(
                            name: user.fullName,
                            imageUrl: user.profileImageUrl,
                            apiClient: widget.session.apiClient,
                            refreshToken: widget.session.profileImageVersion,
                            size: compact ? 64 : 84,
                          ),
                          const SizedBox(height: 6),
                          TextButton.icon(
                            onPressed: _isUploading
                                ? null
                                : _pickAndUploadImage,
                            icon: _isUploading
                                ? const SizedBox(
                                    width: 16,
                                    height: 16,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                    ),
                                  )
                                : const Icon(
                                    Icons.photo_camera_outlined,
                                    size: 18,
                                  ),
                            label: Text(
                              _isUploading
                                  ? 'Uploading...'
                                  : user.profileImageUrl == null
                                  ? 'Add picture'
                                  : 'Change picture',
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(width: 20),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Wrap(
                              spacing: 8,
                              runSpacing: 8,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              children: [
                                Text(
                                  user.fullName,
                                  style: Theme.of(context)
                                      .textTheme
                                      .headlineSmall
                                      ?.copyWith(fontWeight: FontWeight.w700),
                                ),
                                for (final role in roles)
                                  _RoleChip(label: role),
                              ],
                            ),
                            const SizedBox(height: 8),
                            Text(
                              user.email,
                              style: Theme.of(context).textTheme.bodyLarge
                                  ?.copyWith(
                                    color: Theme.of(context)
                                        .colorScheme
                                        .onSurfaceVariant,
                                  ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'University account · ${user.universityCode}',
                              style: Theme.of(context).textTheme.bodyMedium
                                  ?.copyWith(
                                    color: Theme.of(context)
                                        .colorScheme
                                        .onSurfaceVariant,
                                  ),
                            ),
                            if (_uploadError != null) ...[
                              const SizedBox(height: 8),
                              Text(
                                _uploadError!,
                                style: Theme.of(context).textTheme.bodyMedium
                                    ?.copyWith(
                                      color: Theme.of(
                                        context,
                                      ).colorScheme.error,
                                    ),
                              ),
                            ],
                            if (_uploadSuccess != null) ...[
                              const SizedBox(height: 8),
                              Text(
                                _uploadSuccess!,
                                style: Theme.of(context).textTheme.bodyMedium
                                    ?.copyWith(
                                      color: Theme.of(
                                        context,
                                      ).colorScheme.primary,
                                    ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ],
                  );
                },
              ),
            ),
            const SizedBox(height: 20),
            CcCard(
              padding: const EdgeInsets.all(24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Account details',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  const SizedBox(height: 18),
                  LayoutBuilder(
                    builder: (context, constraints) {
                      final columns = constraints.maxWidth >= 640 ? 2 : 1;
                      final spacing = 16.0;
                      final itemWidth =
                          (constraints.maxWidth - spacing * (columns - 1)) /
                          columns;
                      return Wrap(
                        spacing: spacing,
                        runSpacing: 18,
                        children: [
                          SizedBox(
                            width: itemWidth,
                            child: _AccountField(
                              label: 'Registration number',
                              value: user.registrationNo,
                              icon: Icons.badge_outlined,
                            ),
                          ),
                          SizedBox(
                            width: itemWidth,
                            child: _AccountField(
                              label: 'University',
                              value: user.universityCode,
                              icon: Icons.account_balance_outlined,
                            ),
                          ),
                          SizedBox(
                            width: itemWidth,
                            child: _AccountField(
                              label: 'Department',
                              value:
                                  user.departmentId?.toString() ??
                                  'Not assigned',
                              icon: Icons.domain_outlined,
                            ),
                          ),
                          SizedBox(
                            width: itemWidth,
                            child: _AccountField(
                              label: 'CampusConnect ID',
                              value: user.userId.toString(),
                              icon: Icons.fingerprint_outlined,
                            ),
                          ),
                        ],
                      );
                    },
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            Text(
              'Explore your campus',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 12),
            LayoutBuilder(
              builder: (context, constraints) {
                final columns = constraints.maxWidth >= 800
                    ? 3
                    : constraints.maxWidth >= 520
                    ? 2
                    : 1;
                const spacing = 16.0;
                final itemWidth =
                    (constraints.maxWidth - spacing * (columns - 1)) / columns;
                return Wrap(
                  spacing: spacing,
                  runSpacing: spacing,
                  children: [
                    SizedBox(
                      width: itemWidth,
                      child: _ExploreCard(
                        title: 'Community',
                        description: 'Read what is happening on campus.',
                        icon: Icons.forum_outlined,
                        onTap: () => context.go('/community'),
                      ),
                    ),
                    SizedBox(
                      width: itemWidth,
                      child: _ExploreCard(
                        title: 'Marketplace',
                        description: 'Browse items shared by students.',
                        icon: Icons.storefront_outlined,
                        onTap: () => context.go('/marketplace'),
                      ),
                    ),
                    SizedBox(
                      width: itemWidth,
                      child: _ExploreCard(
                        title: 'ProjectMates',
                        description: 'Discover campus projects and teams.',
                        icon: Icons.groups_outlined,
                        onTap: () => context.go('/projectmates'),
                      ),
                    ),
                  ],
                );
              },
            ),
          ],
        ),
      ),
    );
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

class _RoleChip extends StatelessWidget {
  const _RoleChip({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: AppColors.indigoContainer,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        style: Theme.of(context).textTheme.labelSmall
            ?.copyWith(color: AppColors.indigo, fontWeight: FontWeight.w600),
      ),
    );
  }
}

class _AccountField extends StatelessWidget {
  const _AccountField({
    required this.label,
    required this.value,
    required this.icon,
  });

  final String label;
  final String value;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 20, color: Theme.of(context).colorScheme.primary),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                value,
                style: Theme.of(context).textTheme.titleSmall
                    ?.copyWith(fontWeight: FontWeight.w600),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _ExploreCard extends StatelessWidget {
  const _ExploreCard({
    required this.title,
    required this.description,
    required this.icon,
    required this.onTap,
  });

  final String title;
  final String description;
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return CcCard(
      onTap: onTap,
      padding: const EdgeInsets.all(18),
      child: Row(
        children: [
          Icon(icon, color: Theme.of(context).colorScheme.primary),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: Theme.of(context).textTheme.titleSmall
                      ?.copyWith(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 4),
                Text(description, style: Theme.of(context).textTheme.bodySmall),
              ],
            ),
          ),
          const SizedBox(width: 8),
          const Icon(Icons.arrow_forward, size: 18),
        ],
      ),
    );
  }
}
