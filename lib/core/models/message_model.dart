import 'package:json_annotation/json_annotation.dart';

part 'message_model.g.dart';

enum MessageType {
  @JsonValue('text')
  text,
  @JsonValue('image')
  image,
  @JsonValue('video')
  video,
  @JsonValue('audio')
  audio,
  @JsonValue('file')
  file,
  @JsonValue('system')
  system,
}

enum MessageStatus {
  @JsonValue('sending')
  sending,
  @JsonValue('sent')
  sent,
  @JsonValue('delivered')
  delivered,
  @JsonValue('read')
  read,
  @JsonValue('failed')
  failed,
}

@JsonSerializable()
class MessageModel {
  final String id;
  final String chatId;
  final String senderId;
  final String content;
  final MessageType type;
  final MessageStatus status;
  final String? mediaUrl;
  final String? thumbnailUrl;
  final Map<String, dynamic>? metadata;
  final DateTime createdAt;
  final DateTime? updatedAt;
  final DateTime? readAt;
  final String? replyToMessageId;
  final List<String> readBy;
  
  // E2EE fields
  final bool isEncrypted;
  final String? encryptedContent;
  final String? signature;
  final String? keyId;

  const MessageModel({
    required this.id,
    required this.chatId,
    required this.senderId,
    required this.content,
    required this.type,
    required this.status,
    this.mediaUrl,
    this.thumbnailUrl,
    this.metadata,
    required this.createdAt,
    this.updatedAt,
    this.readAt,
    this.replyToMessageId,
    required this.readBy,
    
    // E2EE fields
    this.isEncrypted = false,
    this.encryptedContent,
    this.signature,
    this.keyId,
  });

  factory MessageModel.fromJson(Map<String, dynamic> json) =>
      _$MessageModelFromJson(json);

  Map<String, dynamic> toJson() => _$MessageModelToJson(this);

  MessageModel copyWith({
    String? id,
    String? chatId,
    String? senderId,
    String? content,
    MessageType? type,
    MessageStatus? status,
    String? mediaUrl,
    String? thumbnailUrl,
    Map<String, dynamic>? metadata,
    DateTime? createdAt,
    DateTime? updatedAt,
    DateTime? readAt,
    String? replyToMessageId,
    List<String>? readBy,
    
    // E2EE fields
    bool? isEncrypted,
    String? encryptedContent,
    String? signature,
    String? keyId,
  }) {
    return MessageModel(
      id: id ?? this.id,
      chatId: chatId ?? this.chatId,
      senderId: senderId ?? this.senderId,
      content: content ?? this.content,
      type: type ?? this.type,
      status: status ?? this.status,
      mediaUrl: mediaUrl ?? this.mediaUrl,
      thumbnailUrl: thumbnailUrl ?? this.thumbnailUrl,
      metadata: metadata ?? this.metadata,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      readAt: readAt ?? this.readAt,
      replyToMessageId: replyToMessageId ?? this.replyToMessageId,
      readBy: readBy ?? this.readBy,
      
      // E2EE fields
      isEncrypted: isEncrypted ?? this.isEncrypted,
      encryptedContent: encryptedContent ?? this.encryptedContent,
      signature: signature ?? this.signature,
      keyId: keyId ?? this.keyId,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;

    return other is MessageModel &&
        other.id == id &&
        other.chatId == chatId &&
        other.senderId == senderId &&
        other.content == content &&
        other.type == type &&
        other.status == status &&
        other.mediaUrl == mediaUrl &&
        other.thumbnailUrl == thumbnailUrl &&
        other.createdAt == createdAt &&
        other.updatedAt == updatedAt &&
        other.readAt == readAt &&
        other.replyToMessageId == replyToMessageId &&
        other.isEncrypted == isEncrypted &&
        other.encryptedContent == encryptedContent &&
        other.signature == signature &&
        other.keyId == keyId;
  }

  @override
  int get hashCode {
    return id.hashCode ^
        chatId.hashCode ^
        senderId.hashCode ^
        content.hashCode ^
        type.hashCode ^
        status.hashCode ^
        mediaUrl.hashCode ^
        thumbnailUrl.hashCode ^
        createdAt.hashCode ^
        updatedAt.hashCode ^
        readAt.hashCode ^
        replyToMessageId.hashCode ^
        isEncrypted.hashCode ^
        encryptedContent.hashCode ^
        signature.hashCode ^
        keyId.hashCode;
  }

  bool get isRead => status == MessageStatus.read;
  bool get isDelivered => 
      status == MessageStatus.delivered || status == MessageStatus.read;
  bool get isSent => 
      status == MessageStatus.sent || 
      status == MessageStatus.delivered || 
      status == MessageStatus.read;
  bool get isMedia => type != MessageType.text && type != MessageType.system;
  
  // E2EE helper methods
  bool get hasEncryptedContent => isEncrypted && encryptedContent != null;
  bool get isSigned => signature != null;
  
  /// Get displayable content (decrypted content or fallback message)
  String getDisplayContent({String? decryptedContent}) {
    if (isEncrypted) {
      return decryptedContent ?? '🔒 Encrypted message';
    }
    return content;
  }

  @override
  String toString() {
    return 'MessageModel(id: $id, chatId: $chatId, senderId: $senderId, content: $content, type: $type, status: $status, createdAt: $createdAt)';
  }
}
