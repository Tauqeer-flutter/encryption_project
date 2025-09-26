import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/models/models.dart';
import '../../../core/services/services.dart';
import '../../auth/viewmodels/auth_viewmodel.dart';

class ChatRoomViewModel extends StateNotifier<AsyncValue<List<MessageModel>>> {
  final MessageService _messageService;
  final WebSocketService _webSocketService;
  final String chatId;

  ChatRoomViewModel({
    required this.chatId,
    required MessageService messageService,
    required WebSocketService webSocketService,
  })  : _messageService = messageService,
        _webSocketService = webSocketService,
        super(const AsyncValue.loading()) {
    // Join chat room for real-time updates
    _webSocketService.joinChatRoom(chatId);

    // Load initial messages
    _loadMessages();
  }

  /// Load messages for the chat
  Future<void> _loadMessages() async {
    try {
      final messages = await _messageService.getMessages(chatId: chatId);
      state = AsyncValue.data(messages.reversed.toList());
    } catch (error, stackTrace) {
      state = AsyncValue.error(error, stackTrace);
    }
  }

  /// Load more messages (pagination)
  Future<void> loadMoreMessages() async {
    final currentMessages = state.valueOrNull ?? [];
    if (currentMessages.isEmpty) return;

    try {
      final oldestMessage = currentMessages.first;
      final olderMessages = await _messageService.getMessages(
        chatId: chatId,
        beforeMessageId: oldestMessage.id,
        limit: 50,
      );

      final updatedMessages = [...olderMessages.reversed, ...currentMessages];
      state = AsyncValue.data(updatedMessages);
    } catch (error) {
      // Keep existing data on error
      rethrow;
    }
  }

  /// Send text message
  Future<void> sendTextMessage({
    required String content,
    String? replyToMessageId,
    String? currentUserId,
  }) async {
    if (content.trim().isEmpty) return;

    try {
      // Create optimistic message
      final tempMessage = _createOptimisticMessage(
        content: content,
        type: MessageType.text,
        replyToMessageId: replyToMessageId,
        currentUserId: currentUserId,
      );

      // Add to list immediately
      _addMessageToList(tempMessage);

      // Send to server
      final sentMessage = await _messageService.sendTextMessage(
        chatId: chatId,
        content: content,
        replyToMessageId: replyToMessageId,
      );

      // Replace optimistic message with server response
      _replaceMessageInList(tempMessage.id, sentMessage);
    } catch (error) {
      // Mark message as failed
      final currentMessages = state.valueOrNull ?? [];
      final updatedMessages = currentMessages.map((msg) {
        if (msg.id == content) {
          // Using content as temp ID
          return msg.copyWith(status: MessageStatus.failed);
        }
        return msg;
      }).toList();
      state = AsyncValue.data(updatedMessages);

      rethrow;
    }
  }

  /// Send media message
  Future<void> sendMediaMessage({
    required File mediaFile,
    required MessageType messageType,
    String? caption,
    String? replyToMessageId,
    String? currentUserId,
  }) async {
    try {
      // Create optimistic message
      final tempMessage = _createOptimisticMessage(
        content: caption ?? '',
        type: messageType,
        replyToMessageId: replyToMessageId,
        currentUserId: currentUserId,
      );

      // Add to list immediately
      _addMessageToList(tempMessage);

      // Send to server
      final sentMessage = await _messageService.sendMediaMessage(
        chatId: chatId,
        mediaFile: mediaFile,
        messageType: messageType,
        caption: caption,
        replyToMessageId: replyToMessageId,
      );

      // Replace optimistic message with server response
      _replaceMessageInList(tempMessage.id, sentMessage);
    } catch (error) {
      // Mark message as failed
      _markMessageAsFailed(mediaFile.path);
      rethrow;
    }
  }

  /// Edit message
  Future<void> editMessage({
    required String messageId,
    required String newContent,
  }) async {
    try {
      final editedMessage = await _messageService.editMessage(
        messageId: messageId,
        newContent: newContent,
      );

      _replaceMessageInList(messageId, editedMessage);
    } catch (error) {
      rethrow;
    }
  }

  /// Delete message
  Future<void> deleteMessage({
    required String messageId,
    bool deleteForEveryone = false,
  }) async {
    try {
      await _messageService.deleteMessage(
        messageId: messageId,
        deleteForEveryone: deleteForEveryone,
      );

      // Remove message from list
      final currentMessages = state.valueOrNull ?? [];
      final updatedMessages = currentMessages
          .where((msg) => msg.id != messageId)
          .toList();
      state = AsyncValue.data(updatedMessages);
    } catch (error) {
      rethrow;
    }
  }

  /// React to message
  Future<void> reactToMessage({
    required String messageId,
    required String reaction,
  }) async {
    try {
      await _messageService.reactToMessage(
        messageId: messageId,
        reaction: reaction,
      );
    } catch (error) {
      rethrow;
    }
  }

  /// Remove reaction
  Future<void> removeReaction({
    required String messageId,
    required String reaction,
  }) async {
    try {
      await _messageService.removeReaction(
        messageId: messageId,
        reaction: reaction,
      );
    } catch (error) {
      rethrow;
    }
  }

  /// Forward messages
  Future<void> forwardMessages({
    required List<String> messageIds,
    required List<String> toChatIds,
  }) async {
    try {
      await _messageService.forwardMessages(
        messageIds: messageIds,
        toChatIds: toChatIds,
      );
    } catch (error) {
      rethrow;
    }
  }

  /// Mark messages as read
  Future<void> markMessagesAsRead(List<String> messageIds) async {
    try {
      await _messageService.markMessagesAsRead(
        chatId: chatId,
        messageIds: messageIds,
      );

      // Update message status in list
      final currentMessages = state.valueOrNull ?? [];
      final updatedMessages = currentMessages.map((msg) {
        if (messageIds.contains(msg.id)) {
          return msg.copyWith(status: MessageStatus.read);
        }
        return msg;
      }).toList();
      state = AsyncValue.data(updatedMessages);
    } catch (error) {
      rethrow;
    }
  }

  /// Start typing indicator
  Future<void> startTyping() async {
    try {
      await _webSocketService.sendTyping(chatId: chatId, isTyping: true);
    } catch (error) {
      // Typing indicators are not critical, so we don't throw
      print('Failed to send typing indicator: $error');
    }
  }

  /// Stop typing indicator
  Future<void> stopTyping() async {
    try {
      await _webSocketService.sendTyping(chatId: chatId, isTyping: false);
    } catch (error) {
      print('Failed to stop typing indicator: $error');
    }
  }

  /// Search messages
  Future<List<MessageModel>> searchMessages({
    required String query,
    MessageType? messageType,
    DateTime? fromDate,
    DateTime? toDate,
  }) async {
    try {
      return await _messageService.searchMessages(
        chatId: chatId,
        query: query,
        messageType: messageType,
        fromDate: fromDate,
        toDate: toDate,
      );
    } catch (error) {
      rethrow;
    }
  }

  /// Create optimistic message for immediate UI update
  MessageModel _createOptimisticMessage({
    required String content,
    required MessageType type,
    String? replyToMessageId,
    String? currentUserId,
  }) {
    return MessageModel(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      chatId: chatId,
      senderId: currentUserId ?? '',
      content: content,
      type: type,
      status: MessageStatus.sending,
      createdAt: DateTime.now(),
      readBy: [],
      replyToMessageId: replyToMessageId,
    );
  }

  /// Add message to the list
  void _addMessageToList(MessageModel message) {
    final currentMessages = state.valueOrNull ?? [];
    final updatedMessages = [...currentMessages, message];
    state = AsyncValue.data(updatedMessages);
  }

  /// Replace message in the list
  void _replaceMessageInList(String oldMessageId, MessageModel newMessage) {
    final currentMessages = state.valueOrNull ?? [];
    final updatedMessages = currentMessages.map((msg) {
      return msg.id == oldMessageId ? newMessage : msg;
    }).toList();
    state = AsyncValue.data(updatedMessages);
  }

  /// Mark message as failed
  void _markMessageAsFailed(String messageId) {
    final currentMessages = state.valueOrNull ?? [];
    final updatedMessages = currentMessages.map((msg) {
      if (msg.id == messageId) {
        return msg.copyWith(status: MessageStatus.failed);
      }
      return msg;
    }).toList();
    state = AsyncValue.data(updatedMessages);
  }

  /// Handle new message from WebSocket
  void handleNewMessage(MessageModel message) {
    if (message.chatId == chatId) {
      _addMessageToList(message);
    }
  }

  /// Handle message update from WebSocket
  void handleMessageUpdate(MessageModel updatedMessage) {
    if (updatedMessage.chatId == chatId) {
      _replaceMessageInList(updatedMessage.id, updatedMessage);
    }
  }

  /// Get current messages
  List<MessageModel> get messages {
    return state.valueOrNull ?? [];
  }

  /// Check if loading
  bool get isLoading {
    return state.isLoading;
  }

  /// Get error
  String? get error {
    return state.hasError ? state.error.toString() : null;
  }

  /// Clean up when disposing
  void dispose() {
    _webSocketService.leaveChatRoom(chatId);
  }
}

final webSocketServiceProvider = Provider<WebSocketService>((ref) {
  return WebSocketService();
});

final chatRoomViewModelProvider = StateNotifierProvider.family<ChatRoomViewModel, AsyncValue<List<MessageModel>>, String>((ref, chatId) {
  final messageService = MessageService(
    dio: ref.read(dioProvider),
    encryptionService: ref.read(encryptionServiceProvider),
  );
  final webSocketService = ref.read(webSocketServiceProvider);
  
  return ChatRoomViewModel(
    chatId: chatId,
    messageService: messageService,
    webSocketService: webSocketService,
  );
});
