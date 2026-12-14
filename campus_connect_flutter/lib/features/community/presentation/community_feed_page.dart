import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';

import '../../../core/network/api_client.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/cc_avatar.dart';
import '../../../core/widgets/cc_button.dart';
import '../../../core/widgets/cc_card.dart';
import '../../../core/widgets/cc_feedback.dart';
import '../../../core/widgets/cc_status_chip.dart';
import '../../../core/widgets/cc_text_field.dart';
import '../../messaging/data/messaging_service.dart';
import '../data/community_service.dart';
import '../models/community_comment.dart';
import '../models/community_post.dart';
import 'community_post_image_view.dart';

class CommunityFeedPage extends StatefulWidget {
  const CommunityFeedPage({
    required this.communityService,
    required this.universityCode,
    required this.canCreatePost,
    this.messagingService,
    this.currentUserId,
    super.key,
  });

  final CommunityService communityService;
  final String universityCode;
  final bool canCreatePost;
  final MessagingService? messagingService;
  final int? currentUserId;

  @override
  State<CommunityFeedPage> createState() => _CommunityFeedPageState();
}

class _CommunityFeedPageState extends State<CommunityFeedPage> {
  final _formKey = GlobalKey<FormState>();
  final _contentController = TextEditingController();
  List<CommunityPost> _posts = const [];
  final Set<int> _busyLikePostIds = {};
  final Set<int> _busyMessagePostIds = {};
  bool _isLoading = true;
  bool _isSubmitting = false;
  bool _isComposing = false;
  int _feedRequestToken = 0;
  String? _selectedCategory;
  String _draftCategory = CommunityPostCategory.campusLife;
  String? _errorMessage;
  String? _submitError;
  Uint8List? _pendingImageBytes;
  String? _pendingImageFileName;

  static const int _maximumImageSizeBytes = 5 * 1024 * 1024;
  static const Set<String> _allowedImageExtensions = {
    'jpg',
    'jpeg',
    'png',
    'webp',
  };

  @override
  void initState() {
    super.initState();
    _loadFeed();
  }

  @override
  void dispose() {
    _contentController.dispose();
    super.dispose();
  }

  Future<void> _loadFeed({bool showLoading = true}) async {
    final requestToken = ++_feedRequestToken;
    final category = _selectedCategory;
    if (showLoading) {
      setState(() {
        _isLoading = true;
        _errorMessage = null;
      });
    }

    try {
      final posts = await widget.communityService.getPosts(category: category);
      if (!mounted || requestToken != _feedRequestToken) return;
      setState(() {
        _posts = posts;
        _errorMessage = null;
        _isLoading = false;
      });
    } on ApiException catch (exception) {
      if (!mounted || requestToken != _feedRequestToken) return;
      setState(() {
        _errorMessage = exception.message;
        _isLoading = false;
      });
    }
  }

  Future<void> _createPost() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _isSubmitting = true;
      _submitError = null;
    });

    try {
      final createdPost = await widget.communityService.createPost(
        _contentController.text,
        category: _draftCategory,
      );
      if (!mounted) return;

      var imageUploadFailed = false;
      final pendingBytes = _pendingImageBytes;
      final pendingFileName = _pendingImageFileName;
      if (pendingBytes != null && pendingFileName != null) {
        try {
          await widget.communityService.uploadPostImage(
            createdPost.id,
            bytes: pendingBytes,
            fileName: pendingFileName,
          );
        } on ApiException {
          imageUploadFailed = true;
        } on FormatException {
          imageUploadFailed = true;
        }
      }
      if (!mounted) return;

      _contentController.clear();
      setState(() {
        _isComposing = false;
        _pendingImageBytes = null;
        _pendingImageFileName = null;
        if (_selectedCategory != null && _selectedCategory != _draftCategory) {
          _selectedCategory = _draftCategory;
        }
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            imageUploadFailed
                ? 'Your post has been published, but its image could not be uploaded.'
                : 'Your post has been published.',
          ),
        ),
      );
      await _loadFeed(showLoading: false);
    } on ApiException catch (exception) {
      if (mounted) setState(() => _submitError = exception.message);
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  Future<void> _pickPostImage() async {
    try {
      final result = await FilePicker.pickFiles(
        type: FileType.custom,
        allowedExtensions: _allowedImageExtensions.toList(),
      );
      if (result.isEmpty || !mounted) return;
      final file = result.first;

      final extension = file.extension?.toLowerCase();
      if (extension == null || !_allowedImageExtensions.contains(extension)) {
        setState(() => _submitError = 'Use a JPEG, PNG, or WebP image.');
        return;
      }
      final size = await file.length();
      if (size == null) {
        setState(() => _submitError = 'The file size could not be read.');
        return;
      }
      if (size > _maximumImageSizeBytes) {
        setState(() => _submitError = 'Images must be 5 MB or smaller.');
        return;
      }
      final bytes = await file.readAsBytes();
      if (bytes.isEmpty || bytes.lengthInBytes != size) {
        setState(() => _submitError = 'The file could not be read.');
        return;
      }

      if (!mounted) return;
      setState(() {
        _pendingImageBytes = bytes;
        _pendingImageFileName = file.name;
        _submitError = null;
      });
    } on ApiException catch (exception) {
      if (mounted) setState(() => _submitError = exception.message);
    }
  }

  void _clearPendingImage() {
    setState(() {
      _pendingImageBytes = null;
      _pendingImageFileName = null;
    });
  }

  Future<void> _toggleLike(CommunityPost post) async {
    if (_busyLikePostIds.contains(post.id)) return;
    setState(() => _busyLikePostIds.add(post.id));
    try {
      final engagement = await widget.communityService.setLiked(
        post.id,
        isLiked: !post.isLikedByCurrentUser,
      );
      if (!mounted) return;
      setState(() {
        _posts = _posts
            .map(
              (item) => item.id == post.id
                  ? item.copyWith(
                      likeCount: engagement.likeCount,
                      commentCount: engagement.commentCount,
                      isLikedByCurrentUser: engagement.isLikedByCurrentUser,
                    )
                  : item,
            )
            .toList(growable: false);
      });
    } on ApiException catch (exception) {
      if (mounted) _showMessage(exception.message);
    } finally {
      if (mounted) setState(() => _busyLikePostIds.remove(post.id));
    }
  }

  bool _canMessageAuthor(CommunityPost post) {
    return widget.messagingService != null &&
        post.authorUserId != 0 &&
        post.authorUserId != widget.currentUserId;
  }

  Future<void> _messageAuthor(CommunityPost post) async {
    final messagingService = widget.messagingService;
    if (messagingService == null || _busyMessagePostIds.contains(post.id)) {
      return;
    }
    setState(() => _busyMessagePostIds.add(post.id));
    try {
      final conversation = await messagingService.startConversation(
        post.authorUserId,
      );
      if (!mounted) return;
      context.go('/messages/${conversation.conversationId}');
    } on ApiException catch (exception) {
      if (mounted) _showMessage(exception.message);
    } on FormatException catch (exception) {
      if (mounted) _showMessage(exception.message);
    } finally {
      if (mounted) setState(() => _busyMessagePostIds.remove(post.id));
    }
  }

  Future<void> _openComments(CommunityPost post) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (context) => _CommunityCommentsSheet(
        communityService: widget.communityService,
        post: post,
        canComment: widget.canCreatePost,
        onCommentCountChanged: (commentCount) {
          if (!mounted) return;
          setState(() {
            _posts = _posts
                .map(
                  (item) => item.id == post.id
                      ? item.copyWith(commentCount: commentCount)
                      : item,
                )
                .toList(growable: false);
          });
        },
      ),
    );
  }

  Future<void> _reportPost(CommunityPost post) async {
    final reason = await showDialog<String>(
      context: context,
      builder: (context) => const _ReportPostDialog(),
    );
    if (reason == null || !mounted) return;

    try {
      await widget.communityService.reportPost(post.id, reason);
      if (mounted) {
        _showMessage('Your report has been submitted for review.');
      }
    } on ApiException catch (exception) {
      if (mounted) _showMessage(exception.message);
    }
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  void _openComposer() {
    setState(() {
      _isComposing = true;
      _submitError = null;
      _pendingImageBytes = null;
      _pendingImageFileName = null;
      _draftCategory = _selectedCategory ?? CommunityPostCategory.campusLife;
    });
  }

  void _selectCategory(String? category) {
    if (_selectedCategory == category) return;
    setState(() {
      _selectedCategory = category;
      _posts = const [];
      _isLoading = true;
      _errorMessage = null;
    });
    _loadFeed();
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final wideLayout = constraints.maxWidth >= 1000;
        final feed = _buildFeedContent();

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (constraints.maxWidth < 640)
              _buildCompactHeader(context)
            else
              _buildWideHeader(context),
            const SizedBox(height: 24),
            if (_isComposing) ...[
              _buildComposer(context),
              const SizedBox(height: 24),
            ],
            if (wideLayout)
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(flex: 8, child: feed),
                  const SizedBox(width: 24),
                  const Expanded(flex: 4, child: _CommunityGuidelines()),
                ],
              )
            else ...[
              feed,
              const SizedBox(height: 24),
              const _CommunityGuidelines(),
            ],
          ],
        );
      },
    );
  }

  Widget _buildWideHeader(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Expanded(child: _buildPageIntro(context)),
        if (widget.canCreatePost) ...[
          const SizedBox(width: 12),
          CcButton(
            label: 'Create Post',
            icon: Icons.add,
            onPressed: _isComposing ? null : _openComposer,
          ),
        ],
        const SizedBox(width: 8),
        _buildRefreshButton(),
      ],
    );
  }

  Widget _buildCompactHeader(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _buildPageIntro(context),
        const SizedBox(height: 16),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            if (widget.canCreatePost)
              CcButton(
                label: 'Create Post',
                icon: Icons.add,
                onPressed: _isComposing ? null : _openComposer,
                expand: true,
              ),
            _buildRefreshButton(),
          ],
        ),
      ],
    );
  }

  Widget _buildPageIntro(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Community Feed',
          style: Theme.of(context).textTheme.headlineMedium
              ?.copyWith(fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 8),
        Text(
          'Discussions, study groups, and announcements across ${widget.universityCode}.',
          style: Theme.of(context).textTheme.bodyMedium
              ?.copyWith(color: colorScheme.onSurfaceVariant, height: 1.5),
        ),
      ],
    );
  }

  Widget _buildRefreshButton() {
    return IconButton(
      key: const Key('refresh-community-feed'),
      tooltip: 'Refresh community feed',
      onPressed: _isLoading || _isSubmitting ? null : () => _loadFeed(),
      icon: const Icon(Icons.refresh),
      style: IconButton.styleFrom(
        backgroundColor: Theme.of(context).colorScheme.surfaceContainerLow,
        foregroundColor: Theme.of(context).colorScheme.onSurfaceVariant,
      ),
    );
  }

  Widget _buildComposer(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return CcCard(
      padding: const EdgeInsets.all(24),
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Create a post',
                    style: Theme.of(context).textTheme.titleLarge
                        ?.copyWith(fontWeight: FontWeight.w700),
                  ),
                ),
                const SizedBox(width: 8),
                IconButton(
                  tooltip: 'Close post composer',
                  onPressed: _isSubmitting
                      ? null
                      : () => setState(() => _isComposing = false),
                  icon: const Icon(Icons.close),
                  style: IconButton.styleFrom(
                    backgroundColor: colorScheme.surfaceContainerLow,
                    foregroundColor: colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Text(
              'Share an update, question, or announcement with your university community.',
              style: Theme.of(context).textTheme.bodyMedium
                  ?.copyWith(color: colorScheme.onSurfaceVariant, height: 1.5),
            ),
            const SizedBox(height: 24),
            _CategorySelector(
              selectedCategory: _draftCategory,
              onCategoryChanged: (category) =>
                  setState(() => _draftCategory = category),
              isEnabled: !_isSubmitting,
            ),
            const SizedBox(height: 16),
            CcTextField(
              key: const Key('community-post-content'),
              controller: _contentController,
              label: 'What would you like to share?',
              hint: 'Write something meaningful for your community...',
              minLines: 4,
              maxLines: 8,
              maxLength: 3000,
              textInputAction: TextInputAction.newline,
              validator: (value) {
                final content = value?.trim() ?? '';
                if (content.isEmpty) return 'Write something before posting.';
                if (content.length > 3000) {
                  return 'Posts must be 3,000 characters or fewer.';
                }
                return null;
              },
            ),
            const SizedBox(height: 16),
            if (_pendingImageBytes != null)
              Row(
                children: [
                  const Icon(Icons.image_outlined, size: 20),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      _pendingImageFileName ?? 'Image attached',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close),
                    tooltip: 'Remove image',
                    onPressed: _isSubmitting ? null : _clearPendingImage,
                  ),
                ],
              )
            else
              Align(
                alignment: Alignment.centerLeft,
                child: CcButton(
                  key: const Key('add-post-image-button'),
                  label: 'Add image',
                  icon: Icons.add_photo_alternate_outlined,
                  style: CcButtonStyle.secondary,
                  onPressed: _isSubmitting ? null : _pickPostImage,
                ),
              ),
            if (_submitError != null) ...[
              const SizedBox(height: 12),
              CcInlineError(message: _submitError!),
            ],
            const SizedBox(height: 20),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                TextButton(
                  onPressed: _isSubmitting
                      ? null
                      : () => setState(() => _isComposing = false),
                  child: const Text('Cancel'),
                ),
                const SizedBox(width: 12),
                CcButton(
                  label: 'Publish Post',
                  icon: Icons.send_outlined,
                  isLoading: _isSubmitting,
                  onPressed: _isSubmitting ? null : _createPost,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFeedContent() {
    if (_isLoading && _posts.isEmpty) {
      return const SizedBox(
        height: 280,
        child: CcLoadingIndicator(message: 'Loading community posts…'),
      );
    }
    if (_errorMessage != null && _posts.isEmpty) {
      return CcErrorState(message: _errorMessage!, onRetry: () => _loadFeed());
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _CategoryFilterChips(
          selectedCategory: _selectedCategory,
          onCategorySelected: _selectCategory,
          postCount: _posts.length,
        ),
        if (_errorMessage != null) ...[
          const SizedBox(height: 12),
          CcInlineError(message: _errorMessage!),
        ],
        const SizedBox(height: 20),
        if (_isLoading && _posts.isNotEmpty) const LinearProgressIndicator(),
        if (_posts.isEmpty)
          CcEmptyState(
            title: 'No posts yet',
            message: _selectedCategory == null
                ? 'Be the first to share something with your community.'
                : 'No posts in this category yet.',
            icon: Icons.forum_outlined,
            actionLabel: widget.canCreatePost ? 'Create a post' : null,
            onAction: widget.canCreatePost ? _openComposer : null,
          )
        else
          for (final post in _posts) ...[
            _CommunityPostCard(
              communityService: widget.communityService,
              post: post,
              canInteract: widget.canCreatePost,
              isLiking: _busyLikePostIds.contains(post.id),
              onLike: () => _toggleLike(post),
              onOpenComments: () => _openComments(post),
              onReport: () => _reportPost(post),
              onMessage: _canMessageAuthor(post)
                  ? () => _messageAuthor(post)
                  : null,
              isMessaging: _busyMessagePostIds.contains(post.id),
            ),
            const SizedBox(height: 20),
          ],
      ],
    );
  }
}

class _CategoryFilterChips extends StatelessWidget {
  const _CategoryFilterChips({
    required this.selectedCategory,
    required this.onCategorySelected,
    required this.postCount,
  });

  final String? selectedCategory;
  final ValueChanged<String?> onCategorySelected;
  final int postCount;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final categories = [
      (null, 'All Posts'),
      (
        CommunityPostCategory.announcements,
        CommunityPostCategory.labelFor(CommunityPostCategory.announcements),
      ),
      (
        CommunityPostCategory.studyGroups,
        CommunityPostCategory.labelFor(CommunityPostCategory.studyGroups),
      ),
      (
        CommunityPostCategory.campusLife,
        CommunityPostCategory.labelFor(CommunityPostCategory.campusLife),
      ),
    ];

    return Wrap(
      spacing: 8,
      runSpacing: 8,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        for (final (category, label) in categories)
          ChoiceChip(
            label: Text(label),
            selected: selectedCategory == category,
            onSelected: (_) => onCategorySelected(category),
            backgroundColor: colorScheme.surface,
            selectedColor: AppColors.indigoContainer,
            labelStyle: WidgetStateTextStyle.resolveWith((states) {
              if (states.contains(WidgetState.selected)) {
                return TextStyle(
                  color: AppColors.indigo,
                  fontWeight: FontWeight.w600,
                );
              }
              return TextStyle(
                color: colorScheme.onSurfaceVariant,
                fontWeight: FontWeight.w500,
              );
            }),
            side: BorderSide(color: Theme.of(context).dividerColor),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(999),
            ),
            elevation: 0,
            shadowColor: Colors.transparent,
          ),
        const SizedBox(width: 8),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(
            color: colorScheme.surfaceContainerLow,
            borderRadius: BorderRadius.circular(999),
            border: Border.all(color: Theme.of(context).dividerColor),
          ),
          child: Text(
            '$postCount ${postCount == 1 ? 'post' : 'posts'}',
            style: Theme.of(context).textTheme.labelMedium?.copyWith(
              color: colorScheme.onSurfaceVariant,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
      ],
    );
  }
}

class _CategorySelector extends StatelessWidget {
  const _CategorySelector({
    required this.selectedCategory,
    required this.onCategoryChanged,
    required this.isEnabled,
  });

  final String selectedCategory;
  final ValueChanged<String> onCategoryChanged;
  final bool isEnabled;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final categories = CommunityPostCategory.values;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Category',
          style: Theme.of(context).textTheme.labelMedium?.copyWith(
            fontWeight: FontWeight.w600,
            color: colorScheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: 10),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final category in categories)
              _CategoryOptionChip(
                label: CommunityPostCategory.labelFor(category),
                isSelected: selectedCategory == category,
                onTap: isEnabled ? () => onCategoryChanged(category) : null,
              ),
          ],
        ),
      ],
    );
  }
}

class _CategoryOptionChip extends StatelessWidget {
  const _CategoryOptionChip({
    required this.label,
    required this.isSelected,
    this.onTap,
  });

  final String label;
  final bool isSelected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(999),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          decoration: BoxDecoration(
            color: isSelected ? AppColors.indigoContainer : colorScheme.surface,
            borderRadius: BorderRadius.circular(999),
            border: Border.all(
              color: isSelected
                  ? AppColors.indigo
                  : Theme.of(context).dividerColor,
              width: isSelected ? 2 : 1,
            ),
          ),
          child: Text(
            label,
            style: Theme.of(context).textTheme.labelMedium?.copyWith(
              color: isSelected
                  ? AppColors.indigo
                  : colorScheme.onSurfaceVariant,
              fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
            ),
          ),
        ),
      ),
    );
  }
}

class _CommunityPostCard extends StatefulWidget {
  const _CommunityPostCard({
    required this.communityService,
    required this.post,
    required this.canInteract,
    required this.isLiking,
    required this.onLike,
    required this.onOpenComments,
    required this.onReport,
    this.onMessage,
    this.isMessaging = false,
  });

  final CommunityService communityService;
  final CommunityPost post;
  final bool canInteract;
  final bool isLiking;
  final VoidCallback onLike;
  final VoidCallback onOpenComments;
  final VoidCallback onReport;
  final VoidCallback? onMessage;
  final bool isMessaging;

  @override
  State<_CommunityPostCard> createState() => _CommunityPostCardState();
}

class _CommunityPostCardState extends State<_CommunityPostCard> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final post = widget.post;
    final localDate = post.createdAt.toLocal();
    final formattedDate = MaterialLocalizations.of(context)
        .formatMediumDate(localDate);
    final formattedTime = MaterialLocalizations.of(context)
        .formatTimeOfDay(TimeOfDay.fromDateTime(localDate));
    final title = post.title?.trim();
    final colorScheme = Theme.of(context).colorScheme;

    return MouseRegion(
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: CcCard(
        borderColor: _hovered
            ? AppColors.indigo
            : Theme.of(context).dividerColor,
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _PostHeader(
              authorName: post.authorName,
              formattedDate: formattedDate,
              formattedTime: formattedTime,
              category: post.category,
              canInteract: widget.canInteract,
              onReport: widget.onReport,
            ),
            if (title != null && title.isNotEmpty) ...[
              const SizedBox(height: 16),
              Text(
                title,
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  height: 1.3,
                ),
              ),
            ],
            const SizedBox(height: 14),
            SelectableText(
              post.content,
              style: Theme.of(context).textTheme.bodyMedium
                  ?.copyWith(height: 1.5, color: colorScheme.onSurface),
            ),
            if (post.imageUrl != null) ...[
              const SizedBox(height: 14),
              ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: CommunityPostImageView(
                  communityService: widget.communityService,
                  imageUrl: post.imageUrl!,
                ),
              ),
            ],
            const SizedBox(height: 20),
            Container(height: 1, color: Theme.of(context).dividerColor),
            const SizedBox(height: 16),
            _PostActions(
              post: post,
              canInteract: widget.canInteract,
              isLiking: widget.isLiking,
              onLike: widget.onLike,
              onOpenComments: widget.onOpenComments,
              onMessage: widget.onMessage,
              isMessaging: widget.isMessaging,
            ),
          ],
        ),
      ),
    );
  }
}

class _PostHeader extends StatelessWidget {
  const _PostHeader({
    required this.authorName,
    required this.formattedDate,
    required this.formattedTime,
    required this.category,
    required this.canInteract,
    required this.onReport,
  });

  final String authorName;
  final String formattedDate;
  final String formattedTime;
  final String? category;
  final bool canInteract;
  final VoidCallback onReport;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        CcAvatar(name: authorName, size: 40),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                authorName,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.titleSmall
                    ?.copyWith(fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 7),
              Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Text(
                    '$formattedDate · $formattedTime',
                    style: Theme.of(context).textTheme.bodySmall
                        ?.copyWith(color: colorScheme.onSurfaceVariant),
                  ),
                  if (category != null) ...[
                    const SizedBox(width: 10),
                    CcStatusChip(
                      label: CommunityPostCategory.labelFor(category!),
                      tone: _categoryTone(category!),
                    ),
                  ],
                ],
              ),
            ],
          ),
        ),
        if (canInteract) _ReportButton(onReport: onReport),
      ],
    );
  }

  CcStatusTone _categoryTone(String category) {
    switch (category) {
      case CommunityPostCategory.announcements:
        return CcStatusTone.info;
      case CommunityPostCategory.studyGroups:
        return CcStatusTone.success;
      case CommunityPostCategory.campusLife:
        return CcStatusTone.warning;
      default:
        return CcStatusTone.neutral;
    }
  }
}

class _ReportButton extends StatelessWidget {
  const _ReportButton({required this.onReport});

  final VoidCallback onReport;

  @override
  Widget build(BuildContext context) {
    return PopupMenuButton<String>(
      tooltip: 'Post options',
      onSelected: (_) => onReport(),
      itemBuilder: (context) => const [
        PopupMenuItem(value: 'report', child: Text('Report post')),
      ],
      icon: Icon(
        Icons.flag_outlined,
        color: Theme.of(context).colorScheme.onSurfaceVariant,
        size: 22,
      ),
      iconColor: Theme.of(context).colorScheme.onSurfaceVariant,
    );
  }
}

class _PostActions extends StatelessWidget {
  const _PostActions({
    required this.post,
    required this.canInteract,
    required this.isLiking,
    required this.onLike,
    required this.onOpenComments,
    this.onMessage,
    this.isMessaging = false,
  });

  final CommunityPost post;
  final bool canInteract;
  final bool isLiking;
  final VoidCallback onLike;
  final VoidCallback onOpenComments;
  final VoidCallback? onMessage;
  final bool isMessaging;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final likeColor = post.isLikedByCurrentUser
        ? (isDark ? const Color(0xFFFF6B6B) : AppColors.error)
        : Theme.of(context).colorScheme.onSurfaceVariant;

    return Row(
      children: [
        if (canInteract) ...[
          _ActionButton(
            buttonKey: Key('like-post-${post.id}'),
            icon: post.isLikedByCurrentUser
                ? Icons.favorite
                : Icons.favorite_border,
            label: 'Like (${post.likeCount})',
            color: likeColor,
            isLoading: isLiking,
            onPressed: onLike,
            isActive: post.isLikedByCurrentUser,
          ),
          const SizedBox(width: 10),
        ],
        _ActionButton(
          buttonKey: Key('comments-post-${post.id}'),
          icon: Icons.mode_comment_outlined,
          label: 'Comments (${post.commentCount})',
          color: Theme.of(context).colorScheme.onSurfaceVariant,
          onPressed: onOpenComments,
        ),
        if (onMessage != null) ...[
          const SizedBox(width: 10),
          _ActionButton(
            buttonKey: Key('message-post-${post.id}'),
            icon: Icons.chat_bubble_outline,
            label: 'Message',
            color: Theme.of(context).colorScheme.onSurfaceVariant,
            isLoading: isMessaging,
            onPressed: onMessage,
          ),
        ],
        const Spacer(),
        if (!canInteract)
          Text(
            'Sign in to interact',
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
      ],
    );
  }
}

class _ActionButton extends StatelessWidget {
  const _ActionButton({
    required this.icon,
    required this.label,
    required this.color,
    this.isLoading = false,
    this.onPressed,
    this.isActive = false,
    this.buttonKey,
  });

  final IconData icon;
  final String label;
  final Color color;
  final bool isLoading;
  final VoidCallback? onPressed;
  final bool isActive;
  final Key? buttonKey;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      key: buttonKey,
      onTap: isLoading ? null : onPressed,
      borderRadius: BorderRadius.circular(999),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: isActive ? color.withValues(alpha: 0.10) : Colors.transparent,
          borderRadius: BorderRadius.circular(999),
          border: isActive
              ? Border.all(color: color.withValues(alpha: 0.25))
              : null,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (isLoading)
              SizedBox(
                width: 18,
                height: 18,
                child: CircularProgressIndicator(strokeWidth: 2, color: color),
              )
            else
              Icon(icon, size: 18, color: color),
            const SizedBox(width: 6),
            Text(
              label,
              style: Theme.of(context).textTheme.labelMedium?.copyWith(
                color: color,
                fontWeight: isActive ? FontWeight.w600 : FontWeight.w500,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CommunityCommentsSheet extends StatefulWidget {
  const _CommunityCommentsSheet({
    required this.communityService,
    required this.post,
    required this.canComment,
    required this.onCommentCountChanged,
  });

  final CommunityService communityService;
  final CommunityPost post;
  final bool canComment;
  final ValueChanged<int> onCommentCountChanged;

  @override
  State<_CommunityCommentsSheet> createState() =>
      _CommunityCommentsSheetState();
}

class _CommunityCommentsSheetState extends State<_CommunityCommentsSheet> {
  final _commentController = TextEditingController();
  List<CommunityComment> _comments = const [];
  int _commentCount = 0;
  int _loadedCommentCount = 0;
  bool _isLoading = true;
  bool _isSubmitting = false;
  bool _isLoadingMore = false;
  bool _hasMoreComments = true;
  String? _errorMessage;
  String? _submitError;

  @override
  void initState() {
    super.initState();
    _commentCount = widget.post.commentCount;
    _loadComments();
  }

  @override
  void dispose() {
    _commentController.dispose();
    super.dispose();
  }

  Future<void> _loadComments({bool loadMore = false}) async {
    setState(() {
      if (loadMore) {
        _isLoadingMore = true;
      } else {
        _isLoading = true;
      }
      _errorMessage = null;
    });
    try {
      final comments = await widget.communityService.getComments(
        widget.post.id,
        skip: loadMore ? _loadedCommentCount : 0,
      );
      if (!mounted) return;
      setState(() {
        _comments = loadMore ? _mergeComments(comments) : comments;
        _loadedCommentCount = loadMore
            ? _loadedCommentCount + comments.length
            : comments.length;
        _hasMoreComments = comments.length == 50;
        _isLoading = false;
        _isLoadingMore = false;
        _errorMessage = null;
      });
    } on ApiException catch (exception) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _isLoadingMore = false;
        _errorMessage = exception.message;
      });
    }
  }

  Future<void> _submitComment() async {
    final commentText = _commentController.text.trim();
    if (commentText.isEmpty || commentText.length > 1000) return;
    setState(() {
      _isSubmitting = true;
      _submitError = null;
    });
    try {
      final comment = await widget.communityService.createComment(
        widget.post.id,
        commentText,
      );
      if (!mounted) return;
      setState(() {
        _comments = _mergeComments([comment]);
        _commentController.clear();
        _commentCount++;
      });
      widget.onCommentCountChanged(_commentCount);
    } on ApiException catch (exception) {
      if (mounted) setState(() => _submitError = exception.message);
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  List<CommunityComment> _mergeComments(Iterable<CommunityComment> additions) {
    final commentsById = <int, CommunityComment>{
      for (final comment in _comments) comment.id: comment,
    };
    for (final comment in additions) {
      commentsById[comment.id] = comment;
    }
    return commentsById.values.toList()..sort((left, right) {
      final dateOrder = left.createdAt.compareTo(right.createdAt);
      return dateOrder == 0 ? left.id.compareTo(right.id) : dateOrder;
    });
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;
    final availableHeight = MediaQuery.sizeOf(context).height - bottomInset;
    final height = availableHeight * .82;
    final commentText = _commentController.text.trim();
    final canSubmitComment =
        !_isSubmitting && commentText.isNotEmpty && commentText.length <= 1000;
    final colorScheme = Theme.of(context).colorScheme;

    return Padding(
      padding: EdgeInsets.only(bottom: bottomInset),
      child: SizedBox(
        height: height,
        child: Material(
          color: colorScheme.surface,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 16, 12, 12),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Comments',
                        style: Theme.of(context).textTheme.titleLarge
                            ?.copyWith(fontWeight: FontWeight.w700),
                      ),
                    ),
                    IconButton(
                      tooltip: 'Close comments',
                      onPressed: () => Navigator.pop(context),
                      icon: const Icon(Icons.close),
                      style: IconButton.styleFrom(
                        backgroundColor: colorScheme.surfaceContainerLow,
                      ),
                    ),
                  ],
                ),
              ),
              Container(height: 1, color: Theme.of(context).dividerColor),
              if (widget.post.imageUrl != null)
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: CommunityPostImageView(
                      communityService: widget.communityService,
                      imageUrl: widget.post.imageUrl!,
                      height: 200,
                    ),
                  ),
                ),
              Expanded(child: _buildCommentList(context)),
              if (widget.canComment) ...[
                Container(height: 1, color: Theme.of(context).dividerColor),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      TextField(
                        key: const Key('community-comment-input'),
                        controller: _commentController,
                        maxLength: 1000,
                        maxLines: 3,
                        minLines: 1,
                        decoration: InputDecoration(
                          labelText: 'Add a comment',
                          alignLabelWithHint: true,
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: BorderSide(
                              color: Theme.of(context).dividerColor,
                            ),
                          ),
                          focusedBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: const BorderSide(
                              color: AppColors.electricIndigo,
                              width: 2,
                            ),
                          ),
                          filled: true,
                          fillColor: colorScheme.surfaceContainerLow,
                        ),
                        onChanged: (_) => setState(() {}),
                      ),
                      if (_submitError != null) ...[
                        const SizedBox(height: 8),
                        CcInlineError(message: _submitError!),
                      ],
                      Align(
                        alignment: Alignment.centerRight,
                        child: CcButton(
                          label: 'Comment',
                          icon: Icons.send_outlined,
                          isLoading: _isSubmitting,
                          onPressed: canSubmitComment ? _submitComment : null,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildCommentList(BuildContext context) {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_errorMessage != null && _comments.isEmpty) {
      return CcErrorState(
        message: _errorMessage!,
        onRetry: () => _loadComments(),
      );
    }
    if (_comments.isEmpty) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.mode_comment_outlined,
              size: 48,
              color: Theme.of(context).colorScheme.onSurfaceVariant
                  .withValues(alpha: 0.5),
            ),
            const SizedBox(height: 12),
            Text(
              'No comments yet',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'Start the discussion by adding a comment.',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      );
    }
    final hasError = _errorMessage != null;
    final hasLoadMore = _hasMoreComments && _comments.isNotEmpty;
    return ListView.separated(
      padding: const EdgeInsets.all(16),
      itemCount: _comments.length + (hasError ? 1 : 0) + (hasLoadMore ? 1 : 0),
      separatorBuilder: (_, _) => const SizedBox(height: 16),
      itemBuilder: (context, index) {
        if (hasError && index == 0) {
          return CcInlineError(message: _errorMessage!);
        }
        final commentIndex = hasError ? index - 1 : index;
        if (commentIndex == _comments.length && hasLoadMore) {
          return Center(
            child: _isLoadingMore
                ? const CircularProgressIndicator()
                : TextButton(
                    onPressed: () => _loadComments(loadMore: true),
                    child: const Text('Load older comments'),
                  ),
          );
        }
        final comment = _comments[commentIndex];
        return _CommentTile(comment: comment);
      },
    );
  }
}

class _CommentTile extends StatelessWidget {
  const _CommentTile({required this.comment});

  final CommunityComment comment;

  @override
  Widget build(BuildContext context) {
    final localDate = comment.createdAt.toLocal();
    final formattedDate = MaterialLocalizations.of(context)
        .formatMediumDate(localDate);
    final colorScheme = Theme.of(context).colorScheme;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        CcAvatar(name: comment.authorName, size: 32),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Text(
                    comment.authorName,
                    style: Theme.of(context).textTheme.titleSmall
                        ?.copyWith(fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      formattedDate,
                      style: Theme.of(context).textTheme.bodySmall
                          ?.copyWith(color: colorScheme.onSurfaceVariant),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                comment.commentText,
                style: Theme.of(context).textTheme.bodyMedium
                    ?.copyWith(height: 1.5),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _ReportPostDialog extends StatefulWidget {
  const _ReportPostDialog();

  @override
  State<_ReportPostDialog> createState() => _ReportPostDialogState();
}

class _ReportPostDialogState extends State<_ReportPostDialog> {
  final _reasonController = TextEditingController();

  @override
  void dispose() {
    _reasonController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final reason = _reasonController.text.trim();
    return AlertDialog(
      title: const Text('Report post'),
      content: TextField(
        controller: _reasonController,
        autofocus: true,
        maxLength: 500,
        maxLines: 4,
        decoration: const InputDecoration(
          labelText: 'Why are you reporting this post?',
          alignLabelWithHint: true,
        ),
        onChanged: (_) => setState(() {}),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: reason.isEmpty
              ? null
              : () => Navigator.pop(context, reason),
          child: const Text('Submit report'),
        ),
      ],
    );
  }
}

class _CommunityGuidelines extends StatelessWidget {
  const _CommunityGuidelines();

  @override
  Widget build(BuildContext context) {
    return CcCard(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: AppColors.indigoContainer,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(
                  Icons.gavel_outlined,
                  size: 20,
                  color: AppColors.indigo,
                ),
              ),
              const SizedBox(width: 12),
              Text(
                'Community Guidelines',
                style: Theme.of(context).textTheme.titleMedium
                    ?.copyWith(fontWeight: FontWeight.w700),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            'Keep discussions respectful and relevant to your university community. '
            'Use the flag icon to report inappropriate posts for moderation.',
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              height: 1.55,
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.surfaceContainerLow,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Theme.of(context).dividerColor),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Remember',
                  style: Theme.of(context).textTheme.labelMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 8),
                _GuidelineItem('Be respectful and constructive'),
                _GuidelineItem('Stay on topic for your university'),
                _GuidelineItem('No spam, harassment, or inappropriate content'),
                _GuidelineItem('Report violations using the flag icon'),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _GuidelineItem extends StatelessWidget {
  const _GuidelineItem(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.check_circle_outline, size: 16, color: AppColors.teal),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              text,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                height: 1.5,
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
