import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:pointycastle/export.dart';

/// Service responsible for end-to-end encryption of messages
class EncryptionService {
  final FlutterSecureStorage _secureStorage;
  static const String _privateKeyKey = 'e2ee_private_key';
  static const String _publicKeyKey = 'e2ee_public_key';
  static const String _chatKeysPrefix = 'chat_key_';

  EncryptionService({required FlutterSecureStorage secureStorage})
    : _secureStorage = secureStorage;

  /// Generate RSA key pair for initial key exchange
  Future<AsymmetricKeyPair<RSAPublicKey, RSAPrivateKey>>
  generateKeyPair() async {
    // TODO: Implement RSA key pair generation
    // - Generate 2048-bit RSA key pair
    // - Store private key securely
    // - Return public key for sharing
    final keyGen = RSAKeyGenerator();
    final secureRandom = FortunaRandom();

    // Seed the random number generator
    final seedSource = Random.secure();
    final seeds = <int>[];
    for (int i = 0; i < 32; i++) {
      seeds.add(seedSource.nextInt(255));
    }
    secureRandom.seed(KeyParameter(Uint8List.fromList(seeds)));

    keyGen.init(
      ParametersWithRandom(
        RSAKeyGeneratorParameters(BigInt.parse('65537'), 2048, 64),
        secureRandom,
      ),
    );

    final keyPair = keyGen.generateKeyPair();
    return AsymmetricKeyPair<RSAPublicKey, RSAPrivateKey>(
      keyPair.publicKey as RSAPublicKey,
      keyPair.privateKey as RSAPrivateKey,
    );
  }

  /// Initialize E2EE for current user
  Future<void> initializeE2EE() async {
    try {
      // Check if keys already exist
      final existingPrivateKey = await _secureStorage.read(key: _privateKeyKey);
      if (existingPrivateKey != null) {
        return; // Keys already initialized
      }

      // Generate new key pair
      final keyPair = await generateKeyPair();

      // Store keys
      await _storeKeyPair(keyPair);
    } catch (error) {
      throw Exception('Failed to initialize E2EE: $error');
    }
  }

  /// Get user's public key for sharing
  Future<String> getPublicKey() async {
    // TODO: Implement get public key
    // - Retrieve public key from storage
    // - Encode as PEM format
    // - Return for sharing with other users
    final publicKeyPem = await _secureStorage.read(key: _publicKeyKey);
    if (publicKeyPem == null) {
      throw Exception('Public key not found. Initialize E2EE first.');
    }
    return publicKeyPem;
  }

  /// Generate shared secret for chat
  Future<void> generateChatKey(
    String chatId,
    List<String> participantPublicKeys,
  ) async {
    // TODO: Implement chat key generation
    // - Generate AES-256 key for chat
    // - Encrypt key with each participant's public key
    // - Store encrypted keys for distribution
    // - Store decrypted key locally for this chat

    try {
      // Generate random AES key (32 bytes for AES-256)
      final secureRandom = Random.secure();
      final chatKey = List<int>.generate(32, (_) => secureRandom.nextInt(256));

      // Store the chat key
      await _secureStorage.write(
        key: '$_chatKeysPrefix$chatId',
        value: base64Encode(chatKey),
      );

      // TODO: Encrypt chat key with each participant's public key
      // This would be done on the server or through key exchange protocol
    } catch (error) {
      throw Exception('Failed to generate chat key: $error');
    }
  }

  /// Encrypt message content
  Future<String> encryptMessage({
    required String chatId,
    required String messageContent,
  }) async {
    try {
      // Get chat key
      final chatKeyBase64 = await _secureStorage.read(
        key: '$_chatKeysPrefix$chatId',
      );
      if (chatKeyBase64 == null) {
        throw Exception('Chat key not found for chat: $chatId');
      }

      final chatKey = base64Decode(chatKeyBase64);

      // Generate random IV (16 bytes for AES)
      final secureRandom = Random.secure();
      final iv = List<int>.generate(16, (_) => secureRandom.nextInt(256));

      // Encrypt message using AES-GCM
      final cipher = GCMBlockCipher(AESEngine());
      final params = AEADParameters(
        KeyParameter(Uint8List.fromList(chatKey)),
        128, // tag size in bits
        Uint8List.fromList(iv),
        utf8.encode(messageContent),
      );

      cipher.init(true, params);

      final messageBytes = utf8.encode(messageContent);
      final encryptedBytes = cipher.process(Uint8List.fromList(messageBytes));

      // Combine IV + encrypted data + tag
      final result = <int>[];
      result.addAll(iv);
      result.addAll(encryptedBytes);

      return base64Encode(result);
    } catch (error) {
      throw Exception('Failed to encrypt message: $error');
    }
  }

  /// Decrypt message content
  Future<String> decryptMessage({
    required String chatId,
    required String encryptedContent,
  }) async {
    try {
      // Get chat key
      final chatKeyBase64 = await _secureStorage.read(
        key: '$_chatKeysPrefix$chatId',
      );
      if (chatKeyBase64 == null) {
        throw Exception('Chat key not found for chat: $chatId');
      }

      final chatKey = base64Decode(chatKeyBase64);
      final encryptedData = base64Decode(encryptedContent);

      // Extract IV (first 16 bytes)
      final iv = encryptedData.sublist(0, 16);
      final cipherText = encryptedData.sublist(16);

      // Decrypt message using AES-GCM
      final cipher = GCMBlockCipher(AESEngine());
      final params = AEADParameters(
        KeyParameter(Uint8List.fromList(chatKey)),
        128, // tag size in bits
        Uint8List.fromList(iv),
        utf8.encode(encryptedContent),
      );

      cipher.init(false, params);

      final decryptedBytes = cipher.process(Uint8List.fromList(cipherText));

      return utf8.decode(decryptedBytes);
    } catch (error) {
      throw Exception('Failed to decrypt message: $error');
    }
  }

  /// Exchange keys with another user
  Future<void> exchangeKeys({
    required String chatId,
    required String otherUserPublicKey,
  }) async {
    // TODO: Implement key exchange protocol
    // - Use ECDH or RSA for key exchange
    // - Generate shared secret
    // - Derive chat key from shared secret
    // - Store chat key securely

    try {
      // For now, generate a simple chat key
      // In production, this would involve proper key exchange protocol
      await generateChatKey(chatId, [otherUserPublicKey]);
    } catch (error) {
      throw Exception('Failed to exchange keys: $error');
    }
  }

  /// Verify message authenticity (optional: digital signatures)
  Future<bool> verifyMessageSignature({
    required String message,
    required String signature,
    required String senderPublicKey,
  }) async {
    // TODO: Implement message signature verification
    // - Use sender's public key
    // - Verify signature against message
    // - Return verification result

    try {
      // Placeholder implementation
      // In production, implement RSA signature verification
      return true;
    } catch (error) {
      return false;
    }
  }

  /// Sign message for authenticity
  Future<String> signMessage(String message) async {
    // TODO: Implement message signing
    // - Use user's private key
    // - Generate signature for message
    // - Return signature

    try {
      // Placeholder implementation
      // In production, implement RSA signature generation
      final messageBytes = utf8.encode(message);
      final digest = sha256.convert(messageBytes);
      return base64Encode(digest.bytes);
    } catch (error) {
      throw Exception('Failed to sign message: $error');
    }
  }

  /// Store RSA key pair
  Future<void> _storeKeyPair(
    AsymmetricKeyPair<RSAPublicKey, RSAPrivateKey> keyPair,
  ) async {
    try {
      // Convert keys to PEM format for storage
      final publicKeyPem = _rsaPublicKeyToPem(keyPair.publicKey);
      final privateKeyPem = _rsaPrivateKeyToPem(keyPair.privateKey);

      await Future.wait([
        _secureStorage.write(key: _publicKeyKey, value: publicKeyPem),
        _secureStorage.write(key: _privateKeyKey, value: privateKeyPem),
      ]);
    } catch (error) {
      throw Exception('Failed to store key pair: $error');
    }
  }

  /// Convert RSA public key to PEM format
  String _rsaPublicKeyToPem(RSAPublicKey publicKey) {
    // TODO: Implement proper PEM encoding
    // For now, return a simple base64 encoding
    final keyData = {
      'n': publicKey.modulus.toString(),
      'e': publicKey.exponent.toString(),
    };
    return base64Encode(utf8.encode(jsonEncode(keyData)));
  }

  /// Convert RSA private key to PEM format
  String _rsaPrivateKeyToPem(RSAPrivateKey privateKey) {
    // TODO: Implement proper PEM encoding
    // For now, return a simple base64 encoding
    final keyData = {
      'n': privateKey.modulus.toString(),
      'e': privateKey.exponent.toString(),
      'd': privateKey.privateExponent.toString(),
      'p': privateKey.p.toString(),
      'q': privateKey.q.toString(),
    };
    return base64Encode(utf8.encode(jsonEncode(keyData)));
  }

  /// Get chat key status
  Future<bool> hasChatKey(String chatId) async {
    final chatKey = await _secureStorage.read(key: '$_chatKeysPrefix$chatId');
    return chatKey != null;
  }

  /// Remove chat key (when leaving chat)
  Future<void> removeChatKey(String chatId) async {
    try {
      await _secureStorage.delete(key: '$_chatKeysPrefix$chatId');
    } catch (error) {
      throw Exception('Failed to remove chat key: $error');
    }
  }

  /// Reset all encryption keys
  Future<void> resetEncryption() async {
    try {
      await Future.wait([
        _secureStorage.delete(key: _privateKeyKey),
        _secureStorage.delete(key: _publicKeyKey),
      ]);

      // TODO: Remove all chat keys
      // This would require iterating through all stored chat keys
    } catch (error) {
      throw Exception('Failed to reset encryption: $error');
    }
  }

  /// Get encryption status
  Future<bool> isEncryptionInitialized() async {
    final privateKey = await _secureStorage.read(key: _privateKeyKey);
    final publicKey = await _secureStorage.read(key: _publicKeyKey);
    return privateKey != null && publicKey != null;
  }
}
