import 'package:cloud_firestore/cloud_firestore.dart';

class ChatModel {
  final String chatId;
  final String itemId;
  final List<String> participants;
  final String lastMessage;
  final Timestamp updatedAt;
  final List<String> deletedBy; // Users who deleted this chat for themselves
  final List<String> unreadBy; // Users who have unread messages in this chat
  final List<String> typingUsers; // Users currently typing

  ChatModel({
    required this.chatId,
    required this.itemId,
    required this.participants,
    this.lastMessage = '',
    this.deletedBy = const [],
    this.unreadBy = const [],
    this.typingUsers = const [],
    Timestamp? updatedAt,
  }) : updatedAt = updatedAt ?? Timestamp.now();

  factory ChatModel.fromJson(Map<String, dynamic> json) {
    return ChatModel(
      chatId: json['chatId'] ?? '',
      itemId: json['itemId'] ?? '',
      participants: List<String>.from(json['participants'] ?? []),
      lastMessage: json['lastMessage'] ?? '',
      updatedAt: json['updatedAt'] ?? Timestamp.now(),
      deletedBy: List<String>.from(json['deletedBy'] ?? []),
      unreadBy: List<String>.from(json['unreadBy'] ?? []),
      typingUsers: List<String>.from(json['typingUsers'] ?? []),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'chatId': chatId,
      'itemId': itemId,
      'participants': participants,
      'lastMessage': lastMessage,
      'updatedAt': updatedAt,
      'deletedBy': deletedBy,
      'unreadBy': unreadBy,
      'typingUsers': typingUsers,
    };
  }
}

class MessageModel {
  final String messageId;
  final String chatId;
  final String senderId;
  final String text;
  final String? audioUrl;
  final String? imageUrl;
  final String? videoUrl;
  final String status; // 'sent', 'delivered', 'read'
  final Timestamp timestamp;
  final List<String> deletedBy; // Users who deleted this for themselves

  MessageModel({
    required this.messageId,
    required this.chatId,
    required this.senderId,
    this.text = '',
    this.audioUrl,
    this.imageUrl,
    this.videoUrl,
    this.status = 'sent',
    this.deletedBy = const [],
    Timestamp? timestamp,
  }) : timestamp = timestamp ?? Timestamp.now();

  factory MessageModel.fromJson(Map<String, dynamic> json) {
    return MessageModel(
      messageId: json['messageId'] ?? '',
      chatId: json['chatId'] ?? '',
      senderId: json['senderId'] ?? '',
      text: json['text'] ?? '',
      audioUrl: json['audioUrl'],
      imageUrl: json['imageUrl'],
      videoUrl: json['videoUrl'],
      status: json['status'] ?? (json['read'] == true ? 'read' : 'sent'),
      timestamp: json['timestamp'] ?? Timestamp.now(),
      deletedBy: List<String>.from(json['deletedBy'] ?? []),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'messageId': messageId,
      'chatId': chatId,
      'senderId': senderId,
      'text': text,
      'audioUrl': audioUrl,
      'imageUrl': imageUrl,
      'videoUrl': videoUrl,
      'status': status,
      'read': status == 'read', // keep for backwards compatibility briefly
      'timestamp': timestamp,
      'deletedBy': deletedBy,
    };
  }
}
