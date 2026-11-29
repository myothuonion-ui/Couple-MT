import 'dart:io';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';

import 'package:couple_mt/core/providers/preferences_provider.dart';
import 'package:couple_mt/core/services/cloud_media_service.dart';
import 'package:couple_mt/features/auth/providers/auth_providers.dart';
import 'package:couple_mt/features/chat/models/chat_message.dart';
import 'package:couple_mt/features/chat/providers/chat_providers.dart';

class ChatScreen extends ConsumerStatefulWidget {
  const ChatScreen({super.key});

  @override
  ConsumerState<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends ConsumerState<ChatScreen> {
  final _textController = TextEditingController();
  bool _sending = false;
  bool _uploadingImage = false;

  @override
  void dispose() {
    _textController.dispose();
    super.dispose();
  }

  Future<void> _sendText() async {
    final me = ref.read(currentAppUserProvider).valueOrNull;
    if (me == null || _sending) return;

    final text = _textController.text.trim();
    if (text.isEmpty) return;

    _textController.clear();
    setState(() => _sending = true);

    try {
      final mediaAccess = ref.read(mediaAccessProvider).valueOrNull;
      final prefs = ref.read(userPreferencesProvider);
      final sendPush =
          (mediaAccess?.allowNotifications ?? false) && !prefs.muteChatAlerts;

      await ref.read(chatRepositoryProvider).sendTextMessage(
            senderId: me.uid,
            senderName: me.displayName,
            text: text,
            partnerUid: me.partnerUid,
            sendPush: sendPush,
          );
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  Future<void> _sendImage() async {
    final me = ref.read(currentAppUserProvider).valueOrNull;
    if (me == null || _uploadingImage) return;

    final picker = ImagePicker();
    final picked = await picker.pickImage(
      source: ImageSource.gallery,
      imageQuality: 82,
      maxWidth: 1600,
    );
    if (picked == null) return;

    setState(() => _uploadingImage = true);
    try {
      final mediaAccess = ref.read(mediaAccessProvider).valueOrNull;
      final prefs = ref.read(userPreferencesProvider);
      final sendPush =
          (mediaAccess?.allowNotifications ?? false) && !prefs.muteChatAlerts;

      await ref.read(chatRepositoryProvider).sendImageMessage(
            senderId: me.uid,
            senderName: me.displayName,
            file: File(picked.path),
            partnerUid: me.partnerUid,
            sendPush: sendPush,
          );
    } on CloudMediaException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.message)),
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Failed to send photo.')),
      );
    } finally {
      if (mounted) setState(() => _uploadingImage = false);
    }
  }

  BoxDecoration _wallpaperDecoration(
    String wallpaperId,
    ColorScheme colors,
    bool isDark,
  ) {
    return switch (wallpaperId) {
      'pastel_blush' => BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: isDark
                ? [const Color(0xFF2B1626), const Color(0xFF191229)]
                : [const Color(0xFFFFEAF2), const Color(0xFFF6ECFF)],
          ),
        ),
      'midnight_aurora' => BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: isDark
                ? [const Color(0xFF0B1E2D), const Color(0xFF1A1230)]
                : [const Color(0xFFE0F7FA), const Color(0xFFEDE7F6)],
          ),
        ),
      'minimal_clean' => BoxDecoration(color: colors.surface),
      _ => BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: isDark
                ? [const Color(0xFF121024), const Color(0xFF241638)]
                : [const Color(0xFFFDEBF3), const Color(0xFFF1EBF9)],
          ),
        ),
    };
  }

  @override
  Widget build(BuildContext context) {
    final me = ref.watch(currentAppUserProvider).valueOrNull;
    final messagesAsync = ref.watch(chatMessagesProvider);
    final limit = ref.watch(chatLimitProvider);
    final prefs = ref.watch(userPreferencesProvider);
    final colors = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    ref.listen<AsyncValue<List<ChatMessage>>>(chatMessagesProvider, (_, next) {
      final msgs = next.valueOrNull;
      if (me != null && msgs != null && msgs.isNotEmpty) {
        ref
            .read(chatRepositoryProvider)
            .markMessagesAsRead(messages: msgs, myUid: me.uid);
      }
    });

    return Container(
      decoration: _wallpaperDecoration(prefs.chatWallpaperId, colors, isDark),
      child: Column(
        children: [
          Expanded(
            child: messagesAsync.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (_, __) =>
                  const Center(child: Text('Unable to load messages.')),
              data: (messages) {
                if (messages.isEmpty) {
                  return Center(
                    child: Text(
                      'Say hi to start your private chat ❤️',
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                            color: colors.onSurfaceVariant,
                          ),
                    ),
                  );
                }

                final hasMore = messages.length >= limit;

                return ListView.builder(
                  reverse: true,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 12,
                  ),
                  itemCount: messages.length + (hasMore ? 1 : 0),
                  itemBuilder: (context, index) {
                    if (hasMore && index == messages.length) {
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: Center(
                          child: TextButton(
                            onPressed: () {
                              ref.read(chatLimitProvider.notifier).state =
                                  limit + 30;
                            },
                            child: const Text('Load older messages'),
                          ),
                        ),
                      );
                    }

                    final msg = messages[index];
                    final isMine = msg.senderId == me?.uid;
                    return _MessageBubble(
                      message: msg,
                      isMine: isMine,
                      onLongPress: isMine
                          ? () => _confirmDelete(msg.id)
                          : null,
                    );
                  },
                );
              },
            ),
          ),
          Container(
            padding: const EdgeInsets.fromLTRB(10, 8, 10, 10),
            decoration: BoxDecoration(
              color: colors.surface.withValues(alpha: 0.88),
              border: Border(
                top: BorderSide(
                  color: colors.outline.withValues(alpha: 0.25),
                ),
              ),
            ),
            child: Row(
              children: [
                IconButton(
                  tooltip: 'Send Photo',
                  onPressed: _uploadingImage ? null : _sendImage,
                  icon: _uploadingImage
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.photo_rounded),
                ),
                Expanded(
                  child: TextField(
                    controller: _textController,
                    textCapitalization: TextCapitalization.sentences,
                    minLines: 1,
                    maxLines: 4,
                    onSubmitted: (_) => _sendText(),
                    decoration: InputDecoration(
                      hintText: 'Write a message...',
                      filled: true,
                      fillColor: colors.surfaceContainerHighest
                          .withValues(alpha: 0.55),
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 10,
                      ),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(24),
                        borderSide: BorderSide.none,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 6),
                IconButton.filled(
                  tooltip: 'Send',
                  onPressed: _sending ? null : _sendText,
                  icon: const Icon(Icons.send_rounded),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _confirmDelete(String messageId) async {
    final delete = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Delete Message?'),
        content: const Text('This message will be removed for both of you.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (delete == true) {
      await ref.read(chatRepositoryProvider).deleteOwnMessage(messageId);
    }
  }
}

class _MessageBubble extends StatelessWidget {
  const _MessageBubble({
    required this.message,
    required this.isMine,
    this.onLongPress,
  });

  final ChatMessage message;
  final bool isMine;
  final VoidCallback? onLongPress;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final bubbleColor =
        isMine ? colors.primary : colors.surfaceContainerHighest;
    final textColor = isMine ? colors.onPrimary : colors.onSurface;
    final timeStr = DateFormat('HH:mm').format(message.createdAt);

    return Align(
      alignment: isMine ? Alignment.centerRight : Alignment.centerLeft,
      child: GestureDetector(
        onLongPress: onLongPress,
        child: Container(
          margin: const EdgeInsets.symmetric(vertical: 4),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          constraints: BoxConstraints(
            maxWidth: MediaQuery.of(context).size.width * 0.76,
          ),
          decoration: BoxDecoration(
            color: bubbleColor,
            borderRadius: BorderRadius.only(
              topLeft: const Radius.circular(18),
              topRight: const Radius.circular(18),
              bottomLeft: Radius.circular(isMine ? 18 : 4),
              bottomRight: Radius.circular(isMine ? 4 : 18),
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              if (message.type == 'image' && message.mediaUrl != null) ...[
                GestureDetector(
                  onTap: () => _showImagePreview(context, message.mediaUrl!),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: CachedNetworkImage(
                      imageUrl: message.mediaUrl!,
                      height: 190,
                      width: 220,
                      fit: BoxFit.cover,
                      placeholder: (_, __) => const SizedBox(
                        height: 120,
                        child: Center(child: CircularProgressIndicator()),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 6),
              ] else
                Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    message.text,
                    style: TextStyle(color: textColor, fontSize: 15),
                  ),
                ),
              const SizedBox(height: 4),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    timeStr,
                    style: TextStyle(
                      fontSize: 10,
                      color: textColor.withValues(alpha: 0.75),
                    ),
                  ),
                  if (isMine) ...[
                    const SizedBox(width: 4),
                    Icon(
                      Icons.done_all_rounded,
                      size: 14,
                      color: message.isRead
                          ? colors.tertiary
                          : textColor.withValues(alpha: 0.65),
                    ),
                  ],
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showImagePreview(BuildContext context, String url) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => Scaffold(
          backgroundColor: Colors.black,
          appBar: AppBar(
            backgroundColor: Colors.transparent,
            foregroundColor: Colors.white,
          ),
          body: Center(
            child: InteractiveViewer(
              child: CachedNetworkImage(imageUrl: url),
            ),
          ),
        ),
      ),
    );
  }
}
