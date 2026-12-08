import 'package:material_ui/material_ui.dart';

import '../../../core/network/api_client.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/cc_avatar.dart';
import '../../../core/widgets/cc_button.dart';
import '../../../core/widgets/cc_card.dart';
import '../../../core/widgets/cc_feedback.dart';
import '../../../core/widgets/cc_status_chip.dart';
import '../../../core/widgets/cc_text_field.dart';
import '../data/community_service.dart';
import '../models/community_comment.dart';
import '../models/community_post.dart';

class CommunityFeedPage extends StatefulWidget {
  const CommunityFeedPage({
    required this.communityService,
    required this.universityCode,
    required this.canCreatePost,
    super.key,
  });

  final CommunityService communityService;
  final String universityCode;
  final bool canCreatePost;

  @override
  State<CommunityFeedPage> createState() => _CommunityFeedPageState();
}

class _CommunityFeedPageState extends State<CommunityFeedPage> {
  final _formKey = GlobalKey<FormState>();
  final _contentController = TextEditingController();
  List<CommunityPost> _posts = const [];
  final Set<int> _busyLikePostIds = {};
  bool _isLoading = true;
  bool _isSubmitting = false;
  bool _isComposing = false;
  int _feedRequestToken = 0;
  String? _selectedCategory;
  String _draftCategory = CommunityPostCategory.campusLife;
  String? _errorMessage;
  String? _submitError;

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
      await widget.communityService.createPost(
        _contentController.text,
        category: _draftCategory,
      );
      if (!mounted) return;
      _contentController.clear();
      setState(() {
        _isComposing = false;
        if (_selectedCategory != null && _selectedCategory != _draftCategory) {
          _selectedCategory = _draftCategory;
        }
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Your post has been published.')),
      );
      await _loadFeed(showLoading: false);
    } on ApiException catch (exception) {
      if (mounted) setState(() => _submitError = exception.message);
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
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

  Future<void> _openComments(CommunityPost post) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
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
        final wideLayout = constraints.maxWidth >= 1100;
        final feed = _buildFeedContent();
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (constraints.maxWidth < 640)
              _buildCompactHeader(context)
            else
              _buildWideHeader(context),
            const SizedBox(height: 20),
            if (_isComposing) ...[
              _buildComposer(context),
              const SizedBox(height: 20),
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
              const SizedBox(height: 20),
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
        if (widget.canCreatePost)
          CcButton(
            label: 'Create Post',
            icon: Icons.add,
            onPressed: _isComposing ? null : _openComposer,
          ),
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
              ),
            _buildRefreshButton(),
          ],
        ),
      ],
    );
  }

  Widget _buildPageIntro(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Community Feed',
          style: Theme.of(context).textTheme.headlineMedium
              ?.copyWith(fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 6),
        Text(
          'Recent posts from your ${widget.universityCode} community.',
          style: Theme.of(context).textTheme.bodyMedium
              ?.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant),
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
    );
  }

  Widget _buildComposer(BuildContext context) {
    return CcCard(
      padding: const EdgeInsets.all(20),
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
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                ),
                IconButton(
                  tooltip: 'Close post composer',
                  onPressed: _isSubmitting
                      ? null
                      : () => setState(() => _isComposing = false),
                  icon: const Icon(Icons.close),
                ),
              ],
            ),
            const SizedBox(height: 8),
            DropdownButtonFormField<String>(
              key: const Key('community-post-category'),
              initialValue: _draftCategory,
              decoration: const InputDecoration(labelText: 'Category'),
              items: [
                for (final category in CommunityPostCategory.values)
                  DropdownMenuItem(
                    value: category,
                    child: Text(CommunityPostCategory.labelFor(category)),
                  ),
              ],
              onChanged: _isSubmitting
                  ? null
                  : (category) {
                      if (category != null) {
                        setState(() => _draftCategory = category);
                      }
                    },
            ),
            const SizedBox(height: 12),
            CcTextField(
              key: const Key('community-post-content'),
              controller: _contentController,
              label: 'What would you like to share?',
              hint: 'Share an update with your university community...',
              minLines: 3,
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
            if (_submitError != null) ...[
              const SizedBox(height: 12),
              CcInlineError(message: _submitError!),
            ],
            const SizedBox(height: 16),
            Align(
              alignment: Alignment.centerRight,
              child: CcButton(
                label: 'Publish Post',
                icon: Icons.send_outlined,
                isLoading: _isSubmitting,
                onPressed: _isSubmitting ? null : _createPost,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFeedContent() {
    if (_isLoading && _posts.isEmpty) {
      return const SizedBox(
        height: 240,
        child: CcLoadingIndicator(message: 'Loading community posts…'),
      );
    }
    if (_errorMessage != null && _posts.isEmpty) {
      return CcErrorState(message: _errorMessage!, onRetry: () => _loadFeed());
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          spacing: 8,
          runSpacing: 8,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            _categoryFilterChip(label: 'All Posts', category: null),
            for (final category in CommunityPostCategory.values)
              _categoryFilterChip(
                label: CommunityPostCategory.labelFor(category),
                category: category,
              ),
            Text(
              '${_posts.length} ${_posts.length == 1 ? 'post' : 'posts'}',
              style: Theme.of(context).textTheme.labelMedium?.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
        if (_errorMessage != null) ...[
          const SizedBox(height: 12),
          CcInlineError(message: _errorMessage!),
        ],
        const SizedBox(height: 16),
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
              post: post,
              canInteract: widget.canCreatePost,
              isLiking: _busyLikePostIds.contains(post.id),
              onLike: () => _toggleLike(post),
              onOpenComments: () => _openComments(post),
              onReport: () => _reportPost(post),
            ),
            const SizedBox(height: 16),
          ],
      ],
    );
  }

  Widget _categoryFilterChip({required String label, String? category}) {
    return ChoiceChip(
      label: Text(label),
      selected: _selectedCategory == category,
      onSelected: (_) => _selectCategory(category),
    );
  }
}

class _CommunityPostCard extends StatelessWidget {
  const _CommunityPostCard({
    required this.post,
    required this.canInteract,
    required this.isLiking,
    required this.onLike,
    required this.onOpenComments,
    required this.onReport,
  });

  final CommunityPost post;
  final bool canInteract;
  final bool isLiking;
  final VoidCallback onLike;
  final VoidCallback onOpenComments;
  final VoidCallback onReport;

  @override
  Widget build(BuildContext context) {
    final localDate = post.createdAt.toLocal();
    final formattedDate = MaterialLocalizations.of(context)
        .formatMediumDate(localDate);
    final formattedTime = MaterialLocalizations.of(context)
        .formatTimeOfDay(TimeOfDay.fromDateTime(localDate));
    final title = post.title?.trim();

    return CcCard(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              CcAvatar(name: post.authorName, size: 42),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      post.authorName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.titleMedium
                          ?.copyWith(fontWeight: FontWeight.w600),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      '$formattedDate · $formattedTime',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              if (canInteract)
                PopupMenuButton<String>(
                  tooltip: 'Post options',
                  onSelected: (_) => onReport(),
                  itemBuilder: (context) => const [
                    PopupMenuItem(value: 'report', child: Text('Report post')),
                  ],
                ),
            ],
          ),
          if (post.category != null) ...[
            const SizedBox(height: 12),
            Align(
              alignment: Alignment.centerLeft,
              child: CcStatusChip(
                label: CommunityPostCategory.labelFor(post.category!),
                tone: CcStatusTone.info,
              ),
            ),
          ],
          if (title != null && title.isNotEmpty) ...[
            const SizedBox(height: 16),
            Text(
              title,
              style: Theme.of(context).textTheme.titleMedium
                  ?.copyWith(fontWeight: FontWeight.w700),
            ),
          ],
          const SizedBox(height: 12),
          SelectableText(
            post.content,
            style: Theme.of(context).textTheme.bodyMedium
                ?.copyWith(height: 1.55, color: AppColors.textMuted),
          ),
          const Divider(height: 28),
          Wrap(
            spacing: 8,
            runSpacing: 4,
            children: [
              if (canInteract)
                TextButton.icon(
                  key: Key('like-post-${post.id}'),
                  onPressed: isLiking ? null : onLike,
                  icon: isLiking
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : Icon(
                          post.isLikedByCurrentUser
                              ? Icons.favorite
                              : Icons.favorite_border,
                          color: post.isLikedByCurrentUser
                              ? Theme.of(context).colorScheme.error
                              : null,
                        ),
                  label: Text('Like (${post.likeCount})'),
                ),
              TextButton.icon(
                key: Key('comments-post-${post.id}'),
                onPressed: onOpenComments,
                icon: const Icon(Icons.mode_comment_outlined),
                label: Text('Comments (${post.commentCount})'),
              ),
            ],
          ),
        ],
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

  List<CommunityComment> _mergeComments(
    Iterable<CommunityComment> additions,
  ) {
    final commentsById = <int, CommunityComment>{
      for (final comment in _comments) comment.id: comment,
    };
    for (final comment in additions) {
      commentsById[comment.id] = comment;
    }
    return commentsById.values.toList()
      ..sort((left, right) {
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
    return Padding(
      padding: EdgeInsets.only(bottom: bottomInset),
      child: SizedBox(
        height: height,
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
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                  ),
                  IconButton(
                    tooltip: 'Close comments',
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.close),
                  ),
                ],
              ),
            ),
            const Divider(height: 1),
            Expanded(child: _buildCommentList(context)),
            if (widget.canComment) ...[
              const Divider(height: 1),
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
                      decoration: const InputDecoration(
                        labelText: 'Add a comment',
                        alignLabelWithHint: true,
                        border: OutlineInputBorder(),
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
      return const Center(
        child: Text('No comments yet. Start the discussion.'),
      );
    }
    final hasError = _errorMessage != null;
    final hasLoadMore = _hasMoreComments && _comments.isNotEmpty;
    return ListView.separated(
      padding: const EdgeInsets.all(16),
      itemCount: _comments.length + (hasError ? 1 : 0) + (hasLoadMore ? 1 : 0),
      separatorBuilder: (_, _) => const Divider(height: 20),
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
        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            CcAvatar(name: comment.authorName, size: 36),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    comment.authorName,
                    style: Theme.of(context).textTheme.titleSmall
                        ?.copyWith(fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 4),
                  Text(comment.commentText),
                  const SizedBox(height: 4),
                  Text(
                    MaterialLocalizations.of(context)
                        .formatMediumDate(comment.createdAt.toLocal()),
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
          ],
        );
      },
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
          Text(
            'Community Guidelines',
            style: Theme.of(context).textTheme.titleMedium
                ?.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 10),
          Text(
            'Keep discussions respectful and relevant to your university community.',
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              height: 1.55,
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}
