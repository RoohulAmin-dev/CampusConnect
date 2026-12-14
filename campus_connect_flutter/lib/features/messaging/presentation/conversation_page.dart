import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';

import '../../../core/network/api_client.dart';
import '../../../core/widgets/cc_authenticated_avatar.dart';
import '../../../core/widgets/cc_button.dart';
import '../../../core/widgets/cc_card.dart';
import '../../../core/widgets/cc_feedback.dart';
import '../../auth/presentation/session_controller.dart';
import '../data/messaging_service.dart';
import '../models/chat_message.dart';
import '../models/conversation.dart';

class ConversationPage extends StatefulWidget {
  const ConversationPage({
    required this.messagingService,
    required this.session,
    required this.conversationId,
    super.key,
  });

  final MessagingService messagingService;
  final SessionController session;
  final int conversationId;

  @override
  State<ConversationPage> createState() => _ConversationPageState();
}

class _ConversationPageState extends State<ConversationPage> {
  static const int _pageSize = 50;
  static const int _maximumContentLength = 2000;

  final _scrollController = ScrollController();
  final _textController = TextEditingController();

  ConversationDetails? _details;
  List<ChatMessage> _messages = const [];
  String? _errorMessage;
  String? _sendErrorMessage;
  bool _isLoading = true;
  bool _isSending = false;
  bool _isLoadingEarlier = false;
  bool _hasMore = false;

  @override
  void initState() {
    super.initState();
    _loadInitial();
  }

  @override
  void dispose() {
    _scrollController.dispose();
    _textController.dispose();
    super.dispose();
  }

  Future<void> _loadInitial() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });
    try {
      final details = await widget.messagingService.getConversation(
        widget.conversationId,
        skip: 0,
        take: _pageSize,
      );
      if (!mounted) return;
      setState(() {
        _details = details;
        _messages = List<ChatMessage>.of(details.messages);
        _hasMore = details.messages.length == _pageSize;
        _isLoading = false;
      });
      await _markAsRead();
      _scrollToBottom();
    } on ApiException catch (exception) {
      if (!mounted) return;
      setState(() {
        _errorMessage = exception.statusCode == 404
            ? 'This conversation is not available.'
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

  Future<void> _loadEarlier() async {
    if (_isLoadingEarlier || !_hasMore) return;
    final previousExtent = _scrollController.hasClients
        ? _scrollController.position.maxScrollExtent
        : 0.0;
    setState(() => _isLoadingEarlier = true);
    try {
      final details = await widget.messagingService.getConversation(
        widget.conversationId,
        skip: _messages.length,
        take: _pageSize,
      );
      if (!mounted) return;
      setState(() {
        _messages = [...details.messages, ..._messages];
        _hasMore = details.messages.length == _pageSize;
        _isLoadingEarlier = false;
      });
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!_scrollController.hasClients) return;
        final newExtent = _scrollController.position.maxScrollExtent;
        final currentPixels = _scrollController.position.pixels;
        _scrollController.jumpTo(currentPixels + (newExtent - previousExtent));
      });
    } on ApiException catch (exception) {
      if (!mounted) return;
      setState(() {
        _errorMessage = exception.message;
        _isLoadingEarlier = false;
      });
    } on FormatException catch (exception) {
      if (!mounted) return;
      setState(() {
        _errorMessage = exception.message;
        _isLoadingEarlier = false;
      });
    }
  }

  Future<void> _send() async {
    final content = _textController.text.trim();
    if (content.isEmpty ||
        content.length > _maximumContentLength ||
        _isSending) {
      return;
    }

    setState(() {
      _isSending = true;
      _sendErrorMessage = null;
    });
    try {
      final message = await widget.messagingService.sendMessage(
        widget.conversationId,
        content,
      );
      if (!mounted) return;
      setState(() {
        _messages = [..._messages, message];
        _isSending = false;
      });
      _textController.clear();
      await _markAsRead();
      _scrollToBottom();
    } on ApiException catch (exception) {
      if (!mounted) return;
      setState(() {
        _sendErrorMessage = exception.message;
        _isSending = false;
      });
    } on FormatException catch (exception) {
      if (!mounted) return;
      setState(() {
        _sendErrorMessage = exception.message;
        _isSending = false;
      });
    }
  }

  Future<void> _markAsRead() async {
    try {
      await widget.messagingService.markConversationRead(widget.conversationId);
    } on ApiException {
      //
    } on FormatException {
      //
    }
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_scrollController.hasClients) return;
      _scrollController.animateTo(
        _scrollController.position.maxScrollExtent,
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeOut,
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Center(
        child: CcLoadingIndicator(message: 'Loading conversation…'),
      );
    }

    final details = _details;
    if (details == null) {
      return Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 860),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                CcInlineError(
                  message: _errorMessage ?? 'Conversation unavailable.',
                ),
                const SizedBox(height: 12),
                CcButton(
                  label: 'Retry',
                  style: CcButtonStyle.secondary,
                  icon: Icons.refresh,
                  onPressed: _loadInitial,
                ),
              ],
            ),
          ),
        ),
      );
    }

    final currentUserId = widget.session.user?.userId;
    final canSend = !_isSending && _textController.text.trim().isNotEmpty;

    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 860),
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(8, 12, 16, 8),
              child: Row(
                children: [
                  IconButton(
                    icon: const Icon(Icons.arrow_back),
                    tooltip: 'Back to messages',
                    onPressed: () => context.go('/messages'),
                  ),
                  InkWell(
                    borderRadius: BorderRadius.circular(24),
                    onTap: () => context.go('/users/${details.otherUserId}'),
                    child: Row(
                      children: [
                        CcAuthenticatedAvatar(
                          name: details.otherFullName,
                          imageUrl: details.otherProfileImageUrl,
                          apiClient: widget.session.apiClient,
                          size: 40,
                        ),
                        const SizedBox(width: 10),
                        Text(
                          details.otherFullName,
                          style: Theme.of(context).textTheme.titleMedium
                              ?.copyWith(fontWeight: FontWeight.w600),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            if (_errorMessage != null)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                child: CcInlineError(message: _errorMessage!),
              ),
            Expanded(
              child: ListView(
                controller: _scrollController,
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                children: [
                  if (_hasMore)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: Center(
                        child: CcButton(
                          label: _isLoadingEarlier
                              ? 'Loading…'
                              : 'Load earlier messages',
                          style: CcButtonStyle.secondary,
                          icon: Icons.expand_less,
                          onPressed: _isLoadingEarlier ? null : _loadEarlier,
                        ),
                      ),
                    ),
                  if (_messages.isEmpty)
                    const Padding(
                      padding: EdgeInsets.only(top: 32),
                      child: Center(child: Text('No messages yet. Say hello!')),
                    ),
                  for (final message in _messages)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: _MessageBubble(
                        message: message,
                        isOwnMessage: message.senderUserId == currentUserId,
                      ),
                    ),
                ],
              ),
            ),
            if (_sendErrorMessage != null)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                child: CcInlineError(message: _sendErrorMessage!),
              ),
            CcCard(
              padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Expanded(
                    child: TextField(
                      controller: _textController,
                      minLines: 1,
                      maxLines: 4,
                      maxLength: _maximumContentLength,
                      textInputAction: TextInputAction.send,
                      decoration: const InputDecoration(
                        hintText: 'Type a message…',
                        counterText: '',
                        border: OutlineInputBorder(),
                        isDense: true,
                      ),
                      onChanged: (_) => setState(() {}),
                      onSubmitted: (_) => _send(),
                    ),
                  ),
                  const SizedBox(width: 8),
                  IconButton(
                    icon: _isSending
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.send),
                    tooltip: 'Send',
                    onPressed: canSend ? _send : null,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
          ],
        ),
      ),
    );
  }
}

class _MessageBubble extends StatelessWidget {
  const _MessageBubble({required this.message, required this.isOwnMessage});

  final ChatMessage message;
  final bool isOwnMessage;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final bubbleColor = isOwnMessage
        ? theme.colorScheme.primary
        : theme.colorScheme.surfaceContainerHighest;
    final textColor = isOwnMessage
        ? theme.colorScheme.onPrimary
        : theme.colorScheme.onSurface;
    return Align(
      alignment: isOwnMessage ? Alignment.centerRight : Alignment.centerLeft,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 520),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
          decoration: BoxDecoration(
            color: bubbleColor,
            borderRadius: BorderRadius.circular(16),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                message.content,
                style: theme.textTheme.bodyMedium?.copyWith(color: textColor),
              ),
              const SizedBox(height: 4),
              Text(
                _formatTime(message.createdAt),
                style: theme.textTheme.labelSmall?.copyWith(
                  color: textColor.withValues(alpha: 0.7),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  String _formatTime(DateTime date) {
    final localDate = date.toLocal();
    final hour = localDate.hour % 12 == 0 ? 12 : localDate.hour % 12;
    final minute = localDate.minute.toString().padLeft(2, '0');
    final period = localDate.hour >= 12 ? 'PM' : 'AM';
    return '$hour:$minute $period';
  }
}
