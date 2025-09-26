// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'chat_model.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

ChatModel _$ChatModelFromJson(Map<String, dynamic> json) => ChatModel(
  id: json['id'] as String,
  name: json['name'] as String,
  description: json['description'] as String?,
  imageUrl: json['imageUrl'] as String?,
  type: $enumDecode(_$ChatTypeEnumMap, json['type']),
  participantIds: (json['participantIds'] as List<dynamic>)
      .map((e) => e as String)
      .toList(),
  lastMessageId: json['lastMessageId'] as String?,
  lastMessage: json['lastMessage'] == null
      ? null
      : MessageModel.fromJson(json['lastMessage'] as Map<String, dynamic>),
  lastActivity: json['lastActivity'] == null
      ? null
      : DateTime.parse(json['lastActivity'] as String),
  unreadCount: (json['unreadCount'] as num).toInt(),
  isPinned: json['isPinned'] as bool,
  isMuted: json['isMuted'] as bool,
  createdBy: json['createdBy'] as String?,
  createdAt: DateTime.parse(json['createdAt'] as String),
  updatedAt: DateTime.parse(json['updatedAt'] as String),
  settings: json['settings'] as Map<String, dynamic>?,
  participants: (json['participants'] as List<dynamic>?)
      ?.map((e) => UserModel.fromJson(e as Map<String, dynamic>))
      .toList(),
);

Map<String, dynamic> _$ChatModelToJson(ChatModel instance) => <String, dynamic>{
  'id': instance.id,
  'name': instance.name,
  'description': instance.description,
  'imageUrl': instance.imageUrl,
  'type': _$ChatTypeEnumMap[instance.type]!,
  'participantIds': instance.participantIds,
  'lastMessageId': instance.lastMessageId,
  'lastMessage': instance.lastMessage,
  'lastActivity': instance.lastActivity?.toIso8601String(),
  'unreadCount': instance.unreadCount,
  'isPinned': instance.isPinned,
  'isMuted': instance.isMuted,
  'createdBy': instance.createdBy,
  'createdAt': instance.createdAt.toIso8601String(),
  'updatedAt': instance.updatedAt.toIso8601String(),
  'settings': instance.settings,
  'participants': instance.participants,
};

const _$ChatTypeEnumMap = {
  ChatType.direct: 'direct',
  ChatType.group: 'group',
  ChatType.channel: 'channel',
};
