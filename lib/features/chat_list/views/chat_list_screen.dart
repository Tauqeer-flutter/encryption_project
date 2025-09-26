import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:timeago/timeago.dart' as timeago;
import '../../../core/models/models.dart';
import '../viewmodels/chat_list_viewmodel.dart';
import '../../auth/viewmodels/auth_viewmodel.dart';

class ChatListScreen extends ConsumerStatefulWidget {
  const ChatListScreen({super.key});

  @override
  ConsumerState<ChatListScreen> createState() => _ChatListScreenState();
}

class _ChatListScreenState extends ConsumerState<ChatListScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final TextEditingController _searchController = TextEditingController();
  bool _isSearching = false;
  List<ChatModel> _searchResults = [];

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _handleSearch(String query) async {
    if (query.isEmpty) {
      setState(() {
        _isSearching = false;
        _searchResults.clear();
      });
      return;
    }

    setState(() {
      _isSearching = true;
    });

    try {
      final results = await ref
          .read(chatListViewModelProvider.notifier)
          .searchChats(query);
      
      if (mounted) {
        setState(() {
          _searchResults = results;
        });
      }
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Search failed: $error'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  Future<void> _handleRefresh() async {
    await ref.read(chatListViewModelProvider.notifier).refreshChats();
  }

  void _navigateToChat(ChatModel chat) {
    Navigator.pushNamed(
      context,
      '/chat',
      arguments: {'chatId': chat.id, 'chat': chat},
    );
  }

  void _showChatOptions(ChatModel chat) {
    showModalBottomSheet(
      context: context,
      builder: (context) => _ChatOptionsSheet(chat: chat),
    );
  }

  void _navigateToNewChat() {
    Navigator.pushNamed(context, '/new-chat');
  }

  void _navigateToProfile() {
    Navigator.pushNamed(context, '/profile');
  }

  void _navigateToSettings() {
    Navigator.pushNamed(context, '/settings');
  }

  @override
  Widget build(BuildContext context) {
    final chatListState = ref.watch(chatListViewModelProvider);
    final currentUser = ref.watch(authViewModelProvider).valueOrNull;
    final theme = Theme.of(context);
    
    // Set current user ID in the view model
    ref.read(chatListViewModelProvider.notifier).currentUserId = currentUser?.id;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Chats'),
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.search),
            onPressed: () {
              setState(() {
                _isSearching = !_isSearching;
                if (!_isSearching) {
                  _searchController.clear();
                  _searchResults.clear();
                }
              });
            },
          ),
          PopupMenuButton<String>(
            onSelected: (value) {
              switch (value) {
                case 'profile':
                  _navigateToProfile();
                  break;
                case 'settings':
                  _navigateToSettings();
                  break;
                case 'logout':
                  ref.read(authViewModelProvider.notifier).logout();
                  break;
              }
            },
            itemBuilder: (context) => [
              const PopupMenuItem(
                value: 'profile',
                child: Row(
                  children: [
                    Icon(Icons.person),
                    SizedBox(width: 8),
                    Text('Profile'),
                  ],
                ),
              ),
              const PopupMenuItem(
                value: 'settings',
                child: Row(
                  children: [
                    Icon(Icons.settings),
                    SizedBox(width: 8),
                    Text('Settings'),
                  ],
                ),
              ),
              const PopupMenuDivider(),
              const PopupMenuItem(
                value: 'logout',
                child: Row(
                  children: [
                    Icon(Icons.logout, color: Colors.red),
                    SizedBox(width: 8),
                    Text('Logout', style: TextStyle(color: Colors.red)),
                  ],
                ),
              ),
            ],
          ),
        ],
        bottom: _isSearching
            ? PreferredSize(
                preferredSize: const Size.fromHeight(60),
                child: Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: TextField(
                    controller: _searchController,
                    decoration: InputDecoration(
                      hintText: 'Search chats...',
                      prefixIcon: const Icon(Icons.search),
                      suffixIcon: IconButton(
                        icon: const Icon(Icons.clear),
                        onPressed: () {
                          _searchController.clear();
                          _handleSearch('');
                        },
                      ),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(25),
                      ),
                      filled: true,
                      fillColor: theme.cardColor,
                    ),
                    onChanged: _handleSearch,
                  ),
                ),
              )
            : TabBar(
                controller: _tabController,
                tabs: const [
                  Tab(text: 'All'),
                  Tab(text: 'Unread'),
                  Tab(text: 'Groups'),
                ],
              ),
      ),
      body: _isSearching
          ? _buildSearchResults()
          : TabBarView(
              controller: _tabController,
              children: [
                _buildChatList(),
                _buildUnreadChatList(),
                _buildGroupChatList(),
              ],
            ),
      floatingActionButton: FloatingActionButton(
        onPressed: _navigateToNewChat,
        child: const Icon(Icons.chat),
      ),
    );
  }

  Widget _buildSearchResults() {
    if (_searchController.text.isEmpty) {
      return const Center(
        child: Text('Start typing to search chats'),
      );
    }

    if (_searchResults.isEmpty) {
      return const Center(
        child: Text('No chats found'),
      );
    }

    return ListView.builder(
      itemCount: _searchResults.length,
      itemBuilder: (context, index) {
        final chat = _searchResults[index];
        return _buildChatTile(chat);
      },
    );
  }

  Widget _buildChatList() {
    final chatListState = ref.watch(chatListViewModelProvider);

    return chatListState.when(
      data: (chats) {
        if (chats.isEmpty) {
          return _buildEmptyState();
        }

        return RefreshIndicator(
          onRefresh: _handleRefresh,
          child: ListView.builder(
            itemCount: chats.length,
            itemBuilder: (context, index) {
              final chat = chats[index];
              return _buildChatTile(chat);
            },
          ),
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
            Text(
              'Error loading chats',
              style: Theme.of(context).textTheme.headlineSmall,
            ),
            const SizedBox(height: 8),
            Text(error.toString()),
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: _handleRefresh,
              child: const Text('Retry'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildUnreadChatList() {
    final chatListState = ref.watch(chatListViewModelProvider);

    return chatListState.when(
      data: (chats) {
        final unreadChats = chats.where((chat) => chat.unreadCount > 0).toList();
        
        if (unreadChats.isEmpty) {
          return const Center(
            child: Text('No unread messages'),
          );
        }

        return ListView.builder(
          itemCount: unreadChats.length,
          itemBuilder: (context, index) {
            final chat = unreadChats[index];
            return _buildChatTile(chat);
          },
        );
      },
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (error, stack) => Center(child: Text('Error: $error')),
    );
  }

  Widget _buildGroupChatList() {
    final chatListState = ref.watch(chatListViewModelProvider);

    return chatListState.when(
      data: (chats) {
        final groupChats = chats.where((chat) => chat.isGroup).toList();
        
        if (groupChats.isEmpty) {
          return const Center(
            child: Text('No group chats'),
          );
        }

        return ListView.builder(
          itemCount: groupChats.length,
          itemBuilder: (context, index) {
            final chat = groupChats[index];
            return _buildChatTile(chat);
          },
        );
      },
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (error, stack) => Center(child: Text('Error: $error')),
    );
  }

  Widget _buildChatTile(ChatModel chat) {
    final currentUser = ref.read(authViewModelProvider).valueOrNull;
    final displayName = chat.getDisplayName(currentUser?.id ?? '');
    final displayImage = chat.getDisplayImage(currentUser?.id ?? '');

    return ListTile(
      leading: Stack(
        children: [
          CircleAvatar(
            radius: 24,
            backgroundImage: displayImage != null
                ? NetworkImage(displayImage)
                : null,
            child: displayImage == null
                ? Text(
                    displayName.isNotEmpty
                        ? displayName[0].toUpperCase()
                        : '?',
                    style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                  )
                : null,
          ),
          if (chat.isPinned)
            const Positioned(
              top: 0,
              right: 0,
              child: CircleAvatar(
                radius: 8,
                backgroundColor: Colors.blue,
                child: Icon(
                  Icons.push_pin,
                  size: 10,
                  color: Colors.white,
                ),
              ),
            ),
        ],
      ),
      title: Row(
        children: [
          Expanded(
            child: Text(
              displayName,
              style: TextStyle(
                fontWeight: chat.unreadCount > 0 
                    ? FontWeight.bold 
                    : FontWeight.normal,
              ),
              overflow: TextOverflow.ellipsis,
            ),
          ),
          if (chat.isMuted)
            const Padding(
              padding: EdgeInsets.only(left: 4),
              child: Icon(
                Icons.volume_off,
                size: 16,
                color: Colors.grey,
              ),
            ),
        ],
      ),
      subtitle: chat.lastMessage != null
          ? Text(
              chat.lastMessage!.content,
              style: TextStyle(
                color: chat.unreadCount > 0 
                    ? null 
                    : Colors.grey[600],
                fontWeight: chat.unreadCount > 0 
                    ? FontWeight.w500 
                    : FontWeight.normal,
              ),
              overflow: TextOverflow.ellipsis,
              maxLines: 1,
            )
          : const Text('No messages yet'),
      trailing: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          if (chat.lastActivity != null)
            Text(
              timeago.format(chat.lastActivity!),
              style: const TextStyle(fontSize: 12, color: Colors.grey),
            ),
          const SizedBox(height: 4),
          if (chat.unreadCount > 0)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: const BoxDecoration(
                color: Colors.blue,
                shape: BoxShape.circle,
              ),
              constraints: const BoxConstraints(minWidth: 20, minHeight: 20),
              child: Text(
                chat.unreadCount > 99 ? '99+' : chat.unreadCount.toString(),
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                ),
                textAlign: TextAlign.center,
              ),
            ),
        ],
      ),
      onTap: () => _navigateToChat(chat),
      onLongPress: () => _showChatOptions(chat),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.chat_bubble_outline,
            size: 80,
            color: Colors.grey[400],
          ),
          const SizedBox(height: 16),
          Text(
            'No chats yet',
            style: Theme.of(context).textTheme.headlineSmall?.copyWith(
              color: Colors.grey[600],
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Start a conversation by tapping the chat button',
            style: Theme.of(context).textTheme.bodyLarge?.copyWith(
              color: Colors.grey[500],
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 24),
          ElevatedButton(
            onPressed: _navigateToNewChat,
            child: const Text('Start Chatting'),
          ),
        ],
      ),
    );
  }
}

class _ChatOptionsSheet extends ConsumerWidget {
  final ChatModel chat;

  const _ChatOptionsSheet({required this.chat});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          ListTile(
            leading: const Icon(Icons.push_pin),
            title: Text(chat.isPinned ? 'Unpin Chat' : 'Pin Chat'),
            onTap: () {
              Navigator.pop(context);
              ref.read(chatListViewModelProvider.notifier).togglePinChat(
                    chatId: chat.id,
                    isPinned: !chat.isPinned,
                  );
            },
          ),
          ListTile(
            leading: Icon(chat.isMuted ? Icons.volume_up : Icons.volume_off),
            title: Text(chat.isMuted ? 'Unmute' : 'Mute'),
            onTap: () {
              Navigator.pop(context);
              ref.read(chatListViewModelProvider.notifier).toggleMuteChat(
                    chatId: chat.id,
                    isMuted: !chat.isMuted,
                  );
            },
          ),
          ListTile(
            leading: const Icon(Icons.archive),
            title: const Text('Archive'),
            onTap: () {
              Navigator.pop(context);
              ref.read(chatListViewModelProvider.notifier).toggleArchiveChat(
                    chatId: chat.id,
                    isArchived: true,
                  );
            },
          ),
          if (chat.isGroup)
            ListTile(
              leading: const Icon(Icons.info),
              title: const Text('Group Info'),
              onTap: () {
                Navigator.pop(context);
                Navigator.pushNamed(context, '/chat-info', arguments: chat);
              },
            ),
          ListTile(
            leading: const Icon(Icons.delete, color: Colors.red),
            title: const Text('Delete Chat', style: TextStyle(color: Colors.red)),
            onTap: () {
              Navigator.pop(context);
              _showDeleteConfirmation(context, ref);
            },
          ),
        ],
      ),
    );
  }

  void _showDeleteConfirmation(BuildContext context, WidgetRef ref) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Chat'),
        content: const Text('Are you sure you want to delete this chat? This action cannot be undone.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () async {
              Navigator.pop(context);
              try {
                await ref.read(chatListViewModelProvider.notifier).deleteChat(chat.id);
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Chat deleted'),
                      backgroundColor: Colors.green,
                    ),
                  );
                }
              } catch (error) {
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('Failed to delete chat: $error'),
                      backgroundColor: Colors.red,
                    ),
                  );
                }
              }
            },
            child: const Text('Delete', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
  }
}
