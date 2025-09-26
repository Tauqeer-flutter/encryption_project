import 'package:json_annotation/json_annotation.dart';
import 'message_model.dart';
import 'user_model.dart';

part 'chat_model.g.dart';

enum ChatType {
  @JsonValue('direct')
  direct,
  @JsonValue('group')
  group,
  @JsonValue('channel')
  channel,
}

@JsonSerializable()
class ChatModel {
  final String id;
  final String name;
  final String? description;
  final String? imageUrl;
  final ChatType type;
  final List<String> participantIds;
  final String? lastMessageId;
  final MessageModel? lastMessage;
  final DateTime? lastActivity;
  final int unreadCount;
  final bool isPinned;
  final bool isMuted;
  final String? createdBy;
  final DateTime createdAt;
  final DateTime updatedAt;
  final Map<String, dynamic>? settings;
  final List<UserModel>? participants;

  const ChatModel({
    required this.id,
    required this.name,
    this.description,
    this.imageUrl,
    required this.type,
    required this.participantIds,
    this.lastMessageId,
    this.lastMessage,
    this.lastActivity,
    required this.unreadCount,
    required this.isPinned,
    required this.isMuted,
    this.createdBy,
    required this.createdAt,
    required this.updatedAt,
    this.settings,
    this.participants,
  });

  factory ChatModel.fromJson(Map<String, dynamic> json) =>
      _$ChatModelFromJson(json);

  Map<String, dynamic> toJson() => _$ChatModelToJson(this);

  ChatModel copyWith({
    String? id,
    String? name,
    String? description,
    String? imageUrl,
    ChatType? type,
    List<String>? participantIds,
    String? lastMessageId,
    MessageModel? lastMessage,
    DateTime? lastActivity,
    int? unreadCount,
    bool? isPinned,
    bool? isMuted,
    String? createdBy,
    DateTime? createdAt,
    DateTime? updatedAt,
    Map<String, dynamic>? settings,
    List<UserModel>? participants,
  }) {
    return ChatModel(
      id: id ?? this.id,
      name: name ?? this.name,
      description: description ?? this.description,
      imageUrl: imageUrl ?? this.imageUrl,
      type: type ?? this.type,
      participantIds: participantIds ?? this.participantIds,
      lastMessageId: lastMessageId ?? this.lastMessageId,
      lastMessage: lastMessage ?? this.lastMessage,
      lastActivity: lastActivity ?? this.lastActivity,
      unreadCount: unreadCount ?? this.unreadCount,
      isPinned: isPinned ?? this.isPinned,
      isMuted: isMuted ?? this.isMuted,
      createdBy: createdBy ?? this.createdBy,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      settings: settings ?? this.settings,
      participants: participants ?? this.participants,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;

    return other is ChatModel &&
        other.id == id &&
        other.name == name &&
        other.description == description &&
        other.imageUrl == imageUrl &&
        other.type == type &&
        other.lastMessageId == lastMessageId &&
        other.unreadCount == unreadCount &&
        other.isPinned == isPinned &&
        other.isMuted == isMuted &&
        other.createdBy == createdBy &&
        other.createdAt == createdAt &&
        other.updatedAt == updatedAt;
  }

  @override
  int get hashCode {
    return id.hashCode ^
        name.hashCode ^
        description.hashCode ^
        imageUrl.hashCode ^
        type.hashCode ^
        lastMessageId.hashCode ^
        unreadCount.hashCode ^
        isPinned.hashCode ^
        isMuted.hashCode ^
        createdBy.hashCode ^
        createdAt.hashCode ^
        updatedAt.hashCode;
  }

  bool get isGroup => type == ChatType.group;
  bool get isDirect => type == ChatType.direct;
  bool get isChannel => type == ChatType.channel;
  bool get hasUnreadMessages => unreadCount > 0;

  String getDisplayName(String currentUserId) {
    if (isGroup || isChannel) {
      return name;
    }
    
    // For direct chats, show the other participant's name
    if (participants != null && participants!.isNotEmpty) {
      final otherParticipant = participants!
          .where((user) => user.id != currentUserId)
          .firstOrNull;
      return otherParticipant?.displayName ?? 
             otherParticipant?.username ?? 
             'Unknown User';
    }
    
    return name;
  }

  String? getDisplayImage(String currentUserId) {
    if (isGroup || isChannel) {
      return imageUrl;
    }
    
    // For direct chats, show the other participant's profile picture
    if (participants != null && participants!.isNotEmpty) {
      final otherParticipant = participants!
          .where((user) => user.id != currentUserId)
          .firstOrNull;
      return otherParticipant?.profilePicture;
    }
    
    return imageUrl;
  }

  @override
  String toString() {
    return 'ChatModel(id: $id, name: $name, type: $type, participantIds: $participantIds, unreadCount: $unreadCount, isPinned: $isPinned, isMuted: $isMuted, createdAt: $createdAt)';
  }
}
