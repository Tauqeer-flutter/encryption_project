import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/services/services.dart';
import '../../auth/viewmodels/auth_viewmodel.dart';

class EncryptionState {
  final bool isInitialized;
  final bool isLoading;
  final String? publicKey;
  final int activeChatKeys;
  final String? error;

  const EncryptionState({
    this.isInitialized = false,
    this.isLoading = false,
    this.publicKey,
    this.activeChatKeys = 0,
    this.error,
  });

  EncryptionState copyWith({
    bool? isInitialized,
    bool? isLoading,
    String? publicKey,
    int? activeChatKeys,
    String? error,
  }) {
    return EncryptionState(
      isInitialized: isInitialized ?? this.isInitialized,
      isLoading: isLoading ?? this.isLoading,
      publicKey: publicKey ?? this.publicKey,
      activeChatKeys: activeChatKeys ?? this.activeChatKeys,
      error: error,
    );
  }
}

class EncryptionViewModel extends StateNotifier<EncryptionState> {
  final EncryptionService _encryptionService;

  EncryptionViewModel(this._encryptionService) : super(const EncryptionState());

  /// Check current encryption status
  Future<void> checkEncryptionStatus() async {
    state = state.copyWith(isLoading: true, error: null);

    try {
      final isInitialized = await _encryptionService.isEncryptionInitialized();
      String? publicKey;
      
      if (isInitialized) {
        try {
          publicKey = await _encryptionService.getPublicKey();
        } catch (error) {
          print('Failed to get public key: $error');
        }
      }

      // TODO: Get actual count of active chat keys
      // For now, use a placeholder
      const activeChatKeys = 0;

      state = state.copyWith(
        isInitialized: isInitialized,
        isLoading: false,
        publicKey: publicKey,
        activeChatKeys: activeChatKeys,
      );
    } catch (error) {
      state = state.copyWith(
        isLoading: false,
        error: error.toString(),
      );
    }
  }

  /// Initialize encryption for the user
  Future<void> initializeEncryption() async {
    state = state.copyWith(isLoading: true, error: null);

    try {
      await _encryptionService.initializeE2EE();
      
      // Get the public key after initialization
      final publicKey = await _encryptionService.getPublicKey();

      state = state.copyWith(
        isInitialized: true,
        isLoading: false,
        publicKey: publicKey,
      );
    } catch (error) {
      state = state.copyWith(
        isLoading: false,
        error: 'Failed to initialize encryption: ${error.toString()}',
      );
    }
  }

  /// Reset all encryption keys
  Future<void> resetEncryption() async {
    state = state.copyWith(isLoading: true, error: null);

    try {
      await _encryptionService.resetEncryption();

      state = const EncryptionState(
        isInitialized: false,
        isLoading: false,
      );
    } catch (error) {
      state = state.copyWith(
        isLoading: false,
        error: 'Failed to reset encryption: ${error.toString()}',
      );
    }
  }

  /// Set up encryption for a specific chat
  Future<void> setupChatEncryption({
    required String chatId,
    required List<String> participantPublicKeys,
  }) async {
    try {
      await _encryptionService.generateChatKey(chatId, participantPublicKeys);
      
      // Update active chat keys count
      state = state.copyWith(
        activeChatKeys: state.activeChatKeys + 1,
      );
    } catch (error) {
      state = state.copyWith(
        error: 'Failed to setup chat encryption: ${error.toString()}',
      );
    }
  }

  /// Remove encryption for a chat (when leaving)
  Future<void> removeChatEncryption(String chatId) async {
    try {
      await _encryptionService.removeChatKey(chatId);
      
      // Update active chat keys count
      state = state.copyWith(
        activeChatKeys: state.activeChatKeys > 0 ? state.activeChatKeys - 1 : 0,
      );
    } catch (error) {
      state = state.copyWith(
        error: 'Failed to remove chat encryption: ${error.toString()}',
      );
    }
  }

  /// Clear any error messages
  void clearError() {
    state = state.copyWith(error: null);
  }

  /// Get public key for sharing
  Future<String?> getPublicKeyForSharing() async {
    try {
      if (!state.isInitialized) {
        await initializeEncryption();
      }
      
      return await _encryptionService.getPublicKey();
    } catch (error) {
      state = state.copyWith(
        error: 'Failed to get public key: ${error.toString()}',
      );
      return null;
    }
  }

  /// Check if encryption is available for a chat
  Future<bool> isChatEncrypted(String chatId) async {
    try {
      return await _encryptionService.hasChatKey(chatId);
    } catch (error) {
      return false;
    }
  }
}

final encryptionViewModelProvider = StateNotifierProvider<EncryptionViewModel, EncryptionState>((ref) {
  final encryptionService = ref.read(encryptionServiceProvider);
  return EncryptionViewModel(encryptionService);
});
