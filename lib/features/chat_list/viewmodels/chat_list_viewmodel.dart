import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/models/models.dart';
import '../../../core/services/services.dart';
import '../../auth/viewmodels/auth_viewmodel.dart';

class ChatListViewModel extends StateNotifier<AsyncValue<List<ChatModel>>> {
  final ChatService _chatService;

  ChatListViewModel(this._chatService) : super(const AsyncValue.loading()) {
    _loadChats();
  }

  /// Load all chats for current user
  Future<void> _loadChats() async {
    try {
      final chats = await _chatService.getChats();
      state = AsyncValue.data(chats);
    } catch (error, stackTrace) {
      state = AsyncValue.error(error, stackTrace);
    }
  }

  /// Refresh chat list
  Future<void> refreshChats() async {
    state = const AsyncValue.loading();
    await _loadChats();
  }

  /// Load more chats (pagination)
  Future<void> loadMoreChats() async {
    final currentChats = state.valueOrNull ?? [];
    if (currentChats.isEmpty) return;

    try {
      final newChats = await _chatService.getChats(
        page: (currentChats.length ~/ 20) + 1,
        limit: 20,
      );
      
      final updatedChats = [...currentChats, ...newChats];
      state = AsyncValue.data(updatedChats);
    } catch (error, stackTrace) {
      // Keep existing data on error
      state = AsyncValue.error(error, stackTrace);
    }
  }

  /// Create new direct chat
  Future<ChatModel?> createDirectChat({
    required String participantId,
  }) async {
    try {
      final chat = await _chatService.createDirectChat(
        participantId: participantId,
      );
      
      // Add new chat to the list
      final currentChats = state.valueOrNull ?? [];
      final updatedChats = [chat, ...currentChats];
      state = AsyncValue.data(updatedChats);
      
      return chat;
    } catch (error) {
      rethrow;
    }
  }

  /// Create new group chat
  Future<ChatModel?> createGroupChat({
    required String name,
    required List<String> participantIds,
    String? description,
    String? imageUrl,
  }) async {
    try {
      final chat = await _chatService.createGroupChat(
        name: name,
        participantIds: participantIds,
        description: description,
        imageUrl: imageUrl,
      );
      
      // Add new chat to the list
      final currentChats = state.valueOrNull ?? [];
      final updatedChats = [chat, ...currentChats];
      state = AsyncValue.data(updatedChats);
      
      return chat;
    } catch (error) {
      rethrow;
    }
  }

  /// Delete chat
  Future<void> deleteChat(String chatId) async {
    try {
      await _chatService.deleteChat(chatId);
      
      // Remove chat from list
      final currentChats = state.valueOrNull ?? [];
      final updatedChats = currentChats.where((chat) => chat.id != chatId).toList();
      state = AsyncValue.data(updatedChats);
    } catch (error) {
      rethrow;
    }
  }

  /// Pin/unpin chat
  Future<void> togglePinChat({
    required String chatId,
    required bool isPinned,
  }) async {
    try {
      await _chatService.togglePinChat(chatId: chatId, isPinned: isPinned);
      
      // Update chat in list
      _updateChatInList(chatId, (chat) => chat.copyWith(isPinned: isPinned));
    } catch (error) {
      rethrow;
    }
  }

  /// Mute/unmute chat
  Future<void> toggleMuteChat({
    required String chatId,
    required bool isMuted,
  }) async {
    try {
      await _chatService.toggleMuteChat(chatId: chatId, isMuted: isMuted);
      
      // Update chat in list
      _updateChatInList(chatId, (chat) => chat.copyWith(isMuted: isMuted));
    } catch (error) {
      rethrow;
    }
  }

  /// Mark chat as read
  Future<void> markChatAsRead(String chatId) async {
    try {
      await _chatService.markChatAsRead(chatId);
      
      // Update chat unread count
      _updateChatInList(chatId, (chat) => chat.copyWith(unreadCount: 0));
    } catch (error) {
      rethrow;
    }
  }

  /// Archive/unarchive chat
  Future<void> toggleArchiveChat({
    required String chatId,
    required bool isArchived,
  }) async {
    try {
      await _chatService.toggleArchiveChat(
        chatId: chatId,
        isArchived: isArchived,
      );
      
      if (isArchived) {
        // Remove from main list if archived
        final currentChats = state.valueOrNull ?? [];
        final updatedChats = currentChats.where((chat) => chat.id != chatId).toList();
        state = AsyncValue.data(updatedChats);
      }
    } catch (error) {
      rethrow;
    }
  }

  /// Search chats
  Future<List<ChatModel>> searchChats(String query) async {
    if (query.isEmpty) return state.valueOrNull ?? [];
    
    try {
      return await _chatService.searchChats(query: query);
    } catch (error) {
      rethrow;
    }
  }

  /// Update specific chat in the list
  void _updateChatInList(String chatId, ChatModel Function(ChatModel) update) {
    final currentChats = state.valueOrNull ?? [];
    final updatedChats = currentChats.map((chat) {
      return chat.id == chatId ? update(chat) : chat;
    }).toList();
    state = AsyncValue.data(updatedChats);
  }

  /// Update chat with new message
  void updateChatWithNewMessage(String chatId, MessageModel message) {
    _updateChatInList(chatId, (chat) {
      return chat.copyWith(
        lastMessage: message,
        lastActivity: message.createdAt,
        unreadCount: chat.unreadCount + (message.senderId != currentUserId ? 1 : 0),
      );
    });
  }

  /// Get current user ID (to be passed from UI)
  String? currentUserId;

  /// Get chats grouped by pinned/unpinned
  Map<String, List<ChatModel>> get groupedChats {
    final chats = state.valueOrNull ?? [];
    final pinned = chats.where((chat) => chat.isPinned).toList();
    final unpinned = chats.where((chat) => !chat.isPinned).toList();
    
    return {
      'pinned': pinned,
      'unpinned': unpinned,
    };
  }

  /// Get total unread count
  int get totalUnreadCount {
    final chats = state.valueOrNull ?? [];
    return chats.fold(0, (sum, chat) => sum + chat.unreadCount);
  }

  /// Check if there are any chats
  bool get hasChats {
    final chats = state.valueOrNull ?? [];
    return chats.isNotEmpty;
  }

  /// Get loading state
  bool get isLoading {
    return state.isLoading;
  }

  /// Get error message
  String? get error {
    return state.hasError ? state.error.toString() : null;
  }
}

final chatListViewModelProvider = StateNotifierProvider<ChatListViewModel, AsyncValue<List<ChatModel>>>((ref) {
  final chatService = ChatService(dio: ref.read(dioProvider));
  return ChatListViewModel(chatService);
});
