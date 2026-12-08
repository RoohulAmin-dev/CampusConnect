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
  bool _isLoading = true;
  bool _isSubmitting = false;
  bool _isComposing = false;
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
    if (showLoading) {
      setState(() {
        _isLoading = true;
        _errorMessage = null;
      });
    }

    try {
      final posts = await widget.communityService.getPosts();
      if (!mounted) return;
      setState(() {
        _posts = posts;
        _errorMessage = null;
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

  Future<void> _createPost() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _isSubmitting = true;
      _submitError = null;
    });

    try {
      await widget.communityService.createPost(_contentController.text);
      if (!mounted) return;
      _contentController.clear();
      setState(() => _isComposing = false);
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

  void _openComposer() {
    setState(() {
      _isComposing = true;
      _submitError = null;
    });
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
    if (_posts.isEmpty) {
      return CcEmptyState(
        title: 'No posts yet',
        message: 'Be the first to share something with your community.',
        icon: Icons.forum_outlined,
        actionLabel: widget.canCreatePost ? 'Create a post' : null,
        onAction: widget.canCreatePost ? _openComposer : null,
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            const CcStatusChip(label: 'All Posts', tone: CcStatusTone.info),
            const Spacer(),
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
        for (final post in _posts) ...[
          _CommunityPostCard(post: post),
          const SizedBox(height: 16),
        ],
      ],
    );
  }
}

class _CommunityPostCard extends StatelessWidget {
  const _CommunityPostCard({required this.post});

  final CommunityPost post;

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
            ],
          ),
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
        ],
      ),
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
