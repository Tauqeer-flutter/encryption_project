import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/models/models.dart';
import '../viewmodels/chat_room_viewmodel.dart';
import '../../auth/viewmodels/auth_viewmodel.dart';
import '../../encryption/viewmodels/encryption_viewmodel.dart';

class ChatRoomScreen extends ConsumerStatefulWidget {
  final String chatId;
  final ChatModel? chat;

  const ChatRoomScreen({
    super.key,
    required this.chatId,
    this.chat,
  });

  @override
  ConsumerState<ChatRoomScreen> createState() => _ChatRoomScreenState();
}

class _ChatRoomScreenState extends ConsumerState<ChatRoomScreen> {
  final TextEditingController _messageController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  bool _isTyping = false;

  @override
  void dispose() {
    _messageController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _sendMessage() async {
    if (_messageController.text.trim().isEmpty) return;

    final message = _messageController.text.trim();
    _messageController.clear();

    try {
      final currentUser = ref.read(authViewModelProvider).valueOrNull;
      await ref.read(chatRoomViewModelProvider(widget.chatId).notifier)
          .sendTextMessage(
            content: message,
            currentUserId: currentUser?.id,
          );
      
      // Scroll to bottom after sending
      _scrollToBottom();
    } catch (error) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to send message: $error'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  void _scrollToBottom() {
    if (_scrollController.hasClients) {
      _scrollController.animateTo(
        _scrollController.position.maxScrollExtent,
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOut,
      );
    }
  }

  void _onTypingChanged(String text) {
    if (text.isNotEmpty && !_isTyping) {
      _isTyping = true;
      ref.read(chatRoomViewModelProvider(widget.chatId).notifier).startTyping();
    } else if (text.isEmpty && _isTyping) {
      _isTyping = false;
      ref.read(chatRoomViewModelProvider(widget.chatId).notifier).stopTyping();
    }
  }

  @override
  Widget build(BuildContext context) {
    final messagesState = ref.watch(chatRoomViewModelProvider(widget.chatId));
    final currentUser = ref.watch(authViewModelProvider).valueOrNull;
    final encryptionViewModel = ref.watch(encryptionViewModelProvider.notifier);
    final theme = Theme.of(context);
    
    // Check encryption status for this chat
    ref.listen(encryptionViewModelProvider, (previous, next) {
      // Auto-check encryption status when encryption state changes
      if (next.isInitialized && (previous?.isInitialized != true)) {
        encryptionViewModel.isChatEncrypted(widget.chatId);
      }
    });

    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: [
            CircleAvatar(
              radius: 18,
              backgroundImage: widget.chat?.getDisplayImage(currentUser?.id ?? '') != null
                  ? NetworkImage(widget.chat!.getDisplayImage(currentUser?.id ?? '')!)
                  : null,
              child: widget.chat?.getDisplayImage(currentUser?.id ?? '') == null
                  ? Text(
                      widget.chat?.getDisplayName(currentUser?.id ?? '')[0].toUpperCase() ?? '?',
                      style: const TextStyle(fontSize: 16),
                    )
                  : null,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    widget.chat?.getDisplayName(currentUser?.id ?? '') ?? 'Chat',
                    style: const TextStyle(fontSize: 16),
                  ),
                  // Online status and encryption indicator
                  Row(
                    children: [
                      FutureBuilder<bool>(
                        future: encryptionViewModel.isChatEncrypted(widget.chatId),
                        builder: (context, snapshot) {
                          if (snapshot.hasData && snapshot.data == true) {
                            return Row(
                              children: [
                                Icon(
                                  Icons.lock,
                                  size: 12,
                                  color: Colors.green[600],
                                ),
                                const SizedBox(width: 4),
                                Text(
                                  'Encrypted',
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: Colors.green[600],
                                  ),
                                ),
                                const SizedBox(width: 8),
                              ],
                            );
                          }
                          return const SizedBox.shrink();
                        },
                      ),
                      Text(
                        'Online', // This would be dynamic based on user status
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.green[600],
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.call),
            onPressed: () {
              // Implement voice call
            },
          ),
          IconButton(
            icon: const Icon(Icons.videocam),
            onPressed: () {
              // Implement video call
            },
          ),
           PopupMenuButton<String>(
             onSelected: (value) {
               switch (value) {
                 case 'info':
                   // Navigate to chat info
                   break;
                 case 'search':
                   // Implement search in chat
                   break;
                 case 'encryption':
                   Navigator.pushNamed(context, '/encryption-settings');
                   break;
                 case 'clear':
                   // Implement clear chat history
                   break;
               }
             },
             itemBuilder: (context) => [
               const PopupMenuItem(
                 value: 'info',
                 child: Row(
                   children: [
                     Icon(Icons.info_outline),
                     SizedBox(width: 8),
                     Text('Chat Info'),
                   ],
                 ),
               ),
               const PopupMenuItem(
                 value: 'search',
                 child: Row(
                   children: [
                     Icon(Icons.search),
                     SizedBox(width: 8),
                     Text('Search'),
                   ],
                 ),
               ),
               const PopupMenuItem(
                 value: 'encryption',
                 child: Row(
                   children: [
                     Icon(Icons.security),
                     SizedBox(width: 8),
                     Text('Encryption'),
                   ],
                 ),
               ),
               const PopupMenuItem(
                 value: 'clear',
                 child: Row(
                   children: [
                     Icon(Icons.clear_all),
                     SizedBox(width: 8),
                     Text('Clear Chat'),
                   ],
                 ),
               ),
             ],
           ),
        ],
      ),
      body: Column(
        children: [
          // Messages List
          Expanded(
            child: messagesState.when(
              data: (messages) {
                if (messages.isEmpty) {
                  return Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.chat_bubble_outline,
                          size: 64,
                          color: Colors.grey[400],
                        ),
                        const SizedBox(height: 16),
                        Text(
                          'Start the conversation',
                          style: TextStyle(
                            fontSize: 18,
                            color: Colors.grey[600],
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Send a message to get started',
                          style: TextStyle(
                            color: Colors.grey[500],
                          ),
                        ),
                      ],
                    ),
                  );
                }

                return ListView.builder(
                  controller: _scrollController,
                  padding: const EdgeInsets.all(16),
                  itemCount: messages.length,
                  itemBuilder: (context, index) {
                    final message = messages[index];
                    final isMe = message.senderId == currentUser?.id;
                    final showAvatar = index == messages.length - 1 ||
                        messages[index + 1].senderId != message.senderId;

                    return _buildMessageBubble(message, isMe, showAvatar);
                  },
                );
              },
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (error, stack) => Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(
                      Icons.error_outline,
                      size: 64,
                      color: Colors.red,
                    ),
                    const SizedBox(height: 16),
                    Text('Failed to load messages'),
                    const SizedBox(height: 8),
                    Text(error.toString()),
                    const SizedBox(height: 16),
                    ElevatedButton(
                      onPressed: () {
                        ref.invalidate(chatRoomViewModelProvider(widget.chatId));
                      },
                      child: const Text('Retry'),
                    ),
                  ],
                ),
              ),
            ),
          ),

          // Message Input
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: theme.cardColor,
              boxShadow: [
                BoxShadow(
                  color: Colors.grey.withOpacity(0.1),
                  blurRadius: 4,
                  offset: const Offset(0, -2),
                ),
              ],
            ),
            child: Row(
              children: [
                // Attachment button
                IconButton(
                  icon: const Icon(Icons.attach_file),
                  onPressed: () {
                    // Implement file attachment
                    _showAttachmentOptions();
                  },
                ),
                
                // Text input
                Expanded(
                  child: TextField(
                    controller: _messageController,
                    decoration: InputDecoration(
                      hintText: 'Type a message...',
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(25),
                        borderSide: BorderSide.none,
                      ),
                      filled: true,
                      fillColor: theme.scaffoldBackgroundColor,
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 10,
                      ),
                    ),
                    textInputAction: TextInputAction.send,
                    onSubmitted: (_) => _sendMessage(),
                    onChanged: _onTypingChanged,
                    maxLines: 4,
                    minLines: 1,
                  ),
                ),
                
                const SizedBox(width: 8),
                
                // Send button
                CircleAvatar(
                  backgroundColor: theme.primaryColor,
                  child: IconButton(
                    icon: const Icon(Icons.send, color: Colors.white),
                    onPressed: _sendMessage,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMessageBubble(MessageModel message, bool isMe, bool showAvatar) {
    final theme = Theme.of(context);
    
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        mainAxisAlignment: isMe ? MainAxisAlignment.end : MainAxisAlignment.start,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          if (!isMe && showAvatar)
            const CircleAvatar(
              radius: 16,
              child: Text('U'), // This would show sender's avatar
            )
          else if (!isMe)
            const SizedBox(width: 32),
          
          const SizedBox(width: 8),
          
          Flexible(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              decoration: BoxDecoration(
                color: isMe ? theme.primaryColor : theme.cardColor,
                borderRadius: BorderRadius.circular(20),
                boxShadow: [
                  BoxShadow(
                    color: Colors.grey.withOpacity(0.1),
                    blurRadius: 4,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
                child: Column(
                 crossAxisAlignment: CrossAxisAlignment.start,
                 children: [
                   Text(
                     message.getDisplayContent(),
                     style: TextStyle(
                       color: isMe ? Colors.white : null,
                       fontSize: 16,
                     ),
                   ),
                   const SizedBox(height: 4),
                   Row(
                     mainAxisSize: MainAxisSize.min,
                     children: [
                       // Encryption indicator
                       if (message.isEncrypted) ...[
                         Icon(
                           Icons.lock,
                           size: 12,
                           color: isMe 
                               ? Colors.white.withOpacity(0.7)
                               : Colors.green[600],
                         ),
                         const SizedBox(width: 4),
                       ],
                       Text(
                         _formatTime(message.createdAt),
                         style: TextStyle(
                           fontSize: 12,
                           color: isMe 
                               ? Colors.white.withOpacity(0.7)
                               : Colors.grey[600],
                         ),
                       ),
                       if (isMe) ...[
                         const SizedBox(width: 4),
                         Icon(
                           _getStatusIcon(message.status),
                           size: 14,
                           color: Colors.white.withOpacity(0.7),
                         ),
                       ],
                     ],
                   ),
                 ],
               ),
            ),
          ),
        ],
      ),
    );
  }

  IconData _getStatusIcon(MessageStatus status) {
    switch (status) {
      case MessageStatus.sending:
        return Icons.access_time;
      case MessageStatus.sent:
        return Icons.done;
      case MessageStatus.delivered:
        return Icons.done_all;
      case MessageStatus.read:
        return Icons.done_all;
      case MessageStatus.failed:
        return Icons.error_outline;
    }
  }

  String _formatTime(DateTime dateTime) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final messageDate = DateTime(dateTime.year, dateTime.month, dateTime.day);

    if (messageDate == today) {
      return '${dateTime.hour.toString().padLeft(2, '0')}:${dateTime.minute.toString().padLeft(2, '0')}';
    } else {
      return '${dateTime.day}/${dateTime.month} ${dateTime.hour.toString().padLeft(2, '0')}:${dateTime.minute.toString().padLeft(2, '0')}';
    }
  }

  void _showAttachmentOptions() {
    showModalBottomSheet(
      context: context,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.photo_camera, color: Colors.blue),
              title: const Text('Camera'),
              onTap: () {
                Navigator.pop(context);
                // Implement camera
              },
            ),
            ListTile(
              leading: const Icon(Icons.photo_library, color: Colors.green),
              title: const Text('Gallery'),
              onTap: () {
                Navigator.pop(context);
                // Implement gallery picker
              },
            ),
            ListTile(
              leading: const Icon(Icons.insert_drive_file, color: Colors.orange),
              title: const Text('Document'),
              onTap: () {
                Navigator.pop(context);
                // Implement document picker
              },
            ),
          ],
        ),
      ),
    );
  }
}
