import 'dart:io';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/models/models.dart';
import '../../../core/services/services.dart';
import '../../auth/viewmodels/auth_viewmodel.dart';

class ProfileViewModel extends StateNotifier<AsyncValue<UserModel?>> {
  final UserService _userService;

  ProfileViewModel(this._userService) : super(const AsyncValue.loading());

  /// Get user by ID
  Future<UserModel> getUserById(String userId) async {
    try {
      return await _userService.getUserById(userId);
    } catch (error) {
      rethrow;
    }
  }

  /// Update user profile
  Future<void> updateProfile({
    String? displayName,
    String? bio,
    File? profilePicture,
  }) async {
    final currentUser = state.valueOrNull;
    if (currentUser == null) return;

    try {
      state = const AsyncValue.loading();
      
      final updatedUser = await _userService.updateProfile(
        displayName: displayName,
        bio: bio,
        profilePicture: profilePicture,
      );
      
      state = AsyncValue.data(updatedUser);
      
      // Note: Auth state would need to be updated externally
      
    } catch (error, stackTrace) {
      state = AsyncValue.error(error, stackTrace);
    }
  }

  /// Update online status
  Future<void> updateOnlineStatus({
    required bool isOnline,
    DateTime? lastSeen,
  }) async {
    try {
      await _userService.updateOnlineStatus(
        isOnline: isOnline,
        lastSeen: lastSeen,
      );
      
      // Update local state
      final currentUser = state.valueOrNull;
      if (currentUser != null) {
        final updatedUser = currentUser.copyWith(
          isOnline: isOnline,
          lastSeen: lastSeen ?? DateTime.now(),
        );
        state = AsyncValue.data(updatedUser);
      }
      
    } catch (error) {
      rethrow;
    }
  }

  /// Upload profile picture
  Future<void> uploadProfilePicture(File imageFile) async {
    try {
      final imageUrl = await _userService.uploadProfilePicture(imageFile);
      
      // Update user with new profile picture
      final currentUser = state.valueOrNull;
      if (currentUser != null) {
        final updatedUser = currentUser.copyWith(profilePicture: imageUrl);
        state = AsyncValue.data(updatedUser);
        
        // Note: Auth state would need to be updated externally
      }
      
    } catch (error) {
      rethrow;
    }
  }

  /// Delete profile picture
  Future<void> deleteProfilePicture() async {
    try {
      await _userService.deleteProfilePicture();
      
      // Update user with null profile picture
      final currentUser = state.valueOrNull;
      if (currentUser != null) {
        final updatedUser = currentUser.copyWith(profilePicture: null);
        state = AsyncValue.data(updatedUser);
        
        // Note: Auth state would need to be updated externally
      }
      
    } catch (error) {
      rethrow;
    }
  }

  /// Get current user
  UserModel? get currentUser {
    return state.valueOrNull;
  }

  /// Check if profile is loading
  bool get isLoading {
    return state.isLoading;
  }

  /// Get profile error
  String? get error {
    return state.hasError ? state.error.toString() : null;
  }

  /// Get user display name or fallback
  String get displayName {
    final user = currentUser;
    if (user == null) return 'Unknown User';
    
    return user.displayName?.isNotEmpty == true
        ? user.displayName!
        : user.username;
  }

  /// Get user initials for avatar
  String get initials {
    final user = currentUser;
    if (user == null) return 'U';
    
    final name = displayName;
    if (name.isEmpty) return 'U';
    
    final parts = name.split(' ');
    if (parts.length >= 2) {
      return '${parts[0][0]}${parts[1][0]}'.toUpperCase();
    } else {
      return name.length >= 2 ? name.substring(0, 2).toUpperCase() : name[0].toUpperCase();
    }
  }

  /// Check if user has profile picture
  bool get hasProfilePicture {
    return currentUser?.profilePicture?.isNotEmpty == true;
  }
}

class UserContactsViewModel extends StateNotifier<AsyncValue<List<UserModel>>> {
  final UserService _userService;

  UserContactsViewModel(this._userService) : super(const AsyncValue.loading()) {
    _loadContacts();
  }

  /// Load user contacts
  Future<void> _loadContacts() async {
    try {
      final contacts = await _userService.getContacts();
      state = AsyncValue.data(contacts);
    } catch (error, stackTrace) {
      state = AsyncValue.error(error, stackTrace);
    }
  }

  /// Refresh contacts
  Future<void> refreshContacts() async {
    state = const AsyncValue.loading();
    await _loadContacts();
  }

  /// Add contact
  Future<void> addContact(String userId) async {
    try {
      await _userService.addContact(userId);
      await refreshContacts();
    } catch (error) {
      rethrow;
    }
  }

  /// Remove contact
  Future<void> removeContact(String userId) async {
    try {
      await _userService.removeContact(userId);
      
      // Remove from local list
      final currentContacts = state.valueOrNull ?? [];
      final updatedContacts = currentContacts
          .where((contact) => contact.id != userId)
          .toList();
      state = AsyncValue.data(updatedContacts);
      
    } catch (error) {
      rethrow;
    }
  }

  /// Search users
  Future<List<UserModel>> searchUsers(String query) async {
    if (query.isEmpty) return [];
    
    try {
      return await _userService.searchUsers(query: query);
    } catch (error) {
      rethrow;
    }
  }

  /// Get contacts
  List<UserModel> get contacts {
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
}

class UserPrivacyViewModel extends StateNotifier<AsyncValue<Map<String, bool>>> {
  final UserService _userService;

  UserPrivacyViewModel(this._userService) : super(const AsyncValue.loading()) {
    _loadPrivacySettings();
  }

  /// Load privacy settings
  Future<void> _loadPrivacySettings() async {
    try {
      final settings = await _userService.getPrivacySettings();
      state = AsyncValue.data(settings);
    } catch (error, stackTrace) {
      state = AsyncValue.error(error, stackTrace);
    }
  }

  /// Update privacy settings
  Future<void> updatePrivacySettings({
    bool? showLastSeen,
    bool? showOnlineStatus,
    bool? allowDirectMessages,
    bool? showProfilePicture,
  }) async {
    try {
      await _userService.updatePrivacySettings(
        showLastSeen: showLastSeen,
        showOnlineStatus: showOnlineStatus,
        allowDirectMessages: allowDirectMessages,
        showProfilePicture: showProfilePicture,
      );
      
      // Update local settings
      final currentSettings = state.valueOrNull ?? {};
      final updatedSettings = Map<String, bool>.from(currentSettings);
      
      if (showLastSeen != null) updatedSettings['showLastSeen'] = showLastSeen;
      if (showOnlineStatus != null) updatedSettings['showOnlineStatus'] = showOnlineStatus;
      if (allowDirectMessages != null) updatedSettings['allowDirectMessages'] = allowDirectMessages;
      if (showProfilePicture != null) updatedSettings['showProfilePicture'] = showProfilePicture;
      
      state = AsyncValue.data(updatedSettings);
      
    } catch (error, stackTrace) {
      state = AsyncValue.error(error, stackTrace);
    }
  }

  /// Get privacy settings
  Map<String, bool> get privacySettings {
    return state.valueOrNull ?? {};
  }

  /// Check specific privacy setting
  bool getPrivacySetting(String key, {bool defaultValue = true}) {
    return privacySettings[key] ?? defaultValue;
  }

  /// Check if loading
  bool get isLoading {
    return state.isLoading;
  }

  /// Get error
  String? get error {
    return state.hasError ? state.error.toString() : null;
  }
}

class BlockedUsersViewModel extends StateNotifier<AsyncValue<List<UserModel>>> {
  final UserService _userService;

  BlockedUsersViewModel(this._userService) : super(const AsyncValue.loading()) {
    _loadBlockedUsers();
  }

  /// Load blocked users
  Future<void> _loadBlockedUsers() async {
    try {
      final blockedUsers = await _userService.getBlockedUsers();
      state = AsyncValue.data(blockedUsers);
    } catch (error, stackTrace) {
      state = AsyncValue.error(error, stackTrace);
    }
  }

  /// Block user
  Future<void> blockUser(String userId) async {
    try {
      await _userService.blockUser(userId);
      await _loadBlockedUsers();
    } catch (error) {
      rethrow;
    }
  }

  /// Unblock user
  Future<void> unblockUser(String userId) async {
    try {
      await _userService.unblockUser(userId);
      
      // Remove from local list
      final currentBlocked = state.valueOrNull ?? [];
      final updatedBlocked = currentBlocked
          .where((user) => user.id != userId)
          .toList();
      state = AsyncValue.data(updatedBlocked);
      
    } catch (error) {
      rethrow;
    }
  }

  /// Get blocked users
  List<UserModel> get blockedUsers {
    return state.valueOrNull ?? [];
  }

  /// Check if user is blocked
  bool isUserBlocked(String userId) {
    return blockedUsers.any((user) => user.id == userId);
  }

  /// Check if loading
  bool get isLoading {
    return state.isLoading;
  }

  /// Get error
  String? get error {
    return state.hasError ? state.error.toString() : null;
  }
}

final profileViewModelProvider = StateNotifierProvider<ProfileViewModel, AsyncValue<UserModel?>>((ref) {
  final userService = UserService(dio: ref.read(dioProvider));
  return ProfileViewModel(userService);
});

final userContactsViewModelProvider = StateNotifierProvider<UserContactsViewModel, AsyncValue<List<UserModel>>>((ref) {
  final userService = UserService(dio: ref.read(dioProvider));
  return UserContactsViewModel(userService);
});

final userPrivacyViewModelProvider = StateNotifierProvider<UserPrivacyViewModel, AsyncValue<Map<String, bool>>>((ref) {
  final userService = UserService(dio: ref.read(dioProvider));
  return UserPrivacyViewModel(userService);
});

final blockedUsersViewModelProvider = StateNotifierProvider<BlockedUsersViewModel, AsyncValue<List<UserModel>>>((ref) {
  final userService = UserService(dio: ref.read(dioProvider));
  return BlockedUsersViewModel(userService);
});
