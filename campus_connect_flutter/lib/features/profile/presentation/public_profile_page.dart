import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';

import '../../../core/network/api_client.dart';
import '../../../core/widgets/cc_authenticated_avatar.dart';
import '../../../core/widgets/cc_button.dart';
import '../../../core/widgets/cc_card.dart';
import '../../../core/widgets/cc_feedback.dart';
import '../../../core/widgets/cc_status_chip.dart';
import '../../auth/presentation/session_controller.dart';
import '../../messaging/data/messaging_service.dart';
import '../data/user_profile_service.dart';
import '../models/public_user_profile.dart';

class PublicProfilePage extends StatefulWidget {
  const PublicProfilePage({
    required this.userProfileService,
    required this.session,
    required this.userId,
    this.messagingService,
    super.key,
  });

  final UserProfileService userProfileService;
  final SessionController session;
  final int userId;
  final MessagingService? messagingService;

  @override
  State<PublicProfilePage> createState() => _PublicProfilePageState();
}

class _PublicProfilePageState extends State<PublicProfilePage> {
  PublicUserProfile? _profile;
  String? _errorMessage;
  String? _messageErrorMessage;
  bool _isLoading = true;
  bool _isStartingMessage = false;

  @override
  void initState() {
    super.initState();
    _loadProfile();
  }

  Future<void> _loadProfile() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });
    try {
      final profile = await widget.userProfileService.getPublicProfile(
        widget.userId,
      );
      if (!mounted) return;
      setState(() {
        _profile = profile;
        _isLoading = false;
      });
    } on ApiException catch (exception) {
      if (!mounted) return;
      setState(() {
        _errorMessage = exception.statusCode == 404
            ? 'This profile is not available.'
            : exception.message;
        _isLoading = false;
      });
    } on FormatException catch (exception) {
      if (!mounted) return;
      setState(() {
        _errorMessage = exception.message;
        _isLoading = false;
      });
    }
  }

  Future<void> _startMessage() async {
    final messagingService = widget.messagingService;
    if (messagingService == null || _isStartingMessage) return;
    setState(() {
      _isStartingMessage = true;
      _messageErrorMessage = null;
    });
    try {
      final conversation = await messagingService.startConversation(
        widget.userId,
      );
      if (!mounted) return;
      context.go('/messages/${conversation.conversationId}');
    } on ApiException catch (exception) {
      if (!mounted) return;
      setState(() {
        _messageErrorMessage = exception.message;
        _isStartingMessage = false;
      });
    } on FormatException catch (exception) {
      if (!mounted) return;
      setState(() {
        _messageErrorMessage = exception.message;
        _isStartingMessage = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Center(
        child: CcLoadingIndicator(message: 'Loading profile…'),
      );
    }

    final profile = _profile;
    if (profile == null) {
      return Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1040),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              CcInlineError(message: _errorMessage ?? 'Profile unavailable.'),
              const SizedBox(height: 12),
              CcButton(
                label: 'Retry',
                style: CcButtonStyle.secondary,
                icon: Icons.refresh,
                onPressed: _loadProfile,
              ),
            ],
          ),
        ),
      );
    }

    final isOwnProfile = widget.session.user?.userId == profile.userId;
    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 1040),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            CcCard(
              padding: const EdgeInsets.all(24),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  CcAuthenticatedAvatar(
                    name: profile.fullName,
                    imageUrl: profile.profileImageUrl,
                    apiClient: widget.session.apiClient,
                    refreshToken: widget.session.profileImageVersion,
                    size: 84,
                  ),
                  const SizedBox(width: 20),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          profile.fullName,
                          style: Theme.of(context).textTheme.headlineSmall
                              ?.copyWith(fontWeight: FontWeight.w700),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          profile.universityName,
                          style: Theme.of(context).textTheme.bodyLarge
                              ?.copyWith(
                                color: Theme.of(context)
                                    .colorScheme
                                    .onSurfaceVariant,
                              ),
                        ),
                        if (profile.departmentName != null) ...[
                          const SizedBox(height: 2),
                          Text(
                            profile.departmentName!,
                            style: Theme.of(context).textTheme.bodyMedium
                                ?.copyWith(
                                  color: Theme.of(context)
                                      .colorScheme
                                      .onSurfaceVariant,
                                ),
                          ),
                        ],
                        if (isOwnProfile) ...[
                          const SizedBox(height: 12),
                          CcButton(
                            label: 'Edit profile',
                            style: CcButtonStyle.secondary,
                            icon: Icons.edit_outlined,
                            onPressed: () => context.go('/profile/edit'),
                          ),
                        ] else if (widget.messagingService != null) ...[
                          const SizedBox(height: 12),
                          CcButton(
                            label: _isStartingMessage ? 'Opening…' : 'Message',
                            style: CcButtonStyle.secondary,
                            icon: Icons.chat_bubble_outline,
                            isLoading: _isStartingMessage,
                            onPressed: _isStartingMessage
                                ? null
                                : _startMessage,
                          ),
                          if (_messageErrorMessage != null) ...[
                            const SizedBox(height: 8),
                            CcInlineError(message: _messageErrorMessage!),
                          ],
                        ],
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            CcCard(
              padding: const EdgeInsets.all(24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('About', style: Theme.of(context).textTheme.titleLarge),
                  const SizedBox(height: 18),
                  Wrap(
                    spacing: 24,
                    runSpacing: 18,
                    children: [
                      if (profile.degreeProgram != null)
                        _PublicField(
                          label: 'Degree program',
                          value: profile.degreeProgram!,
                          icon: Icons.school_outlined,
                        ),
                      if (profile.semester != null)
                        _PublicField(
                          label: 'Semester',
                          value: 'Semester ${profile.semester}',
                          icon: Icons.layers_outlined,
                        ),
                      if (profile.graduationYear != null)
                        _PublicField(
                          label: 'Graduation year',
                          value: '${profile.graduationYear}',
                          icon: Icons.event_outlined,
                        ),
                    ],
                  ),
                  if (profile.bio != null) ...[
                    const SizedBox(height: 20),
                    Text(
                      profile.bio!,
                      style: Theme.of(context).textTheme.bodyLarge,
                    ),
                  ],
                  if (profile.skills.isNotEmpty) ...[
                    const SizedBox(height: 20),
                    Text(
                      'Skills',
                      style: Theme.of(context).textTheme.titleSmall
                          ?.copyWith(fontWeight: FontWeight.w600),
                    ),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        for (final skill in profile.skills)
                          CcStatusChip(label: skill),
                      ],
                    ),
                  ],
                  if (profile.degreeProgram == null &&
                      profile.semester == null &&
                      profile.graduationYear == null &&
                      profile.bio == null &&
                      profile.skills.isEmpty)
                    Text(
                      'No additional profile details have been added yet.',
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PublicField extends StatelessWidget {
  const _PublicField({
    required this.label,
    required this.value,
    required this.icon,
  });

  final String label;
  final String value;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 220,
      child: Row(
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
      ),
    );
  }
}
