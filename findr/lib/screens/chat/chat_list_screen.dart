import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:timeago/timeago.dart' as timeago;
import '../../config/theme.dart';
import '../../config/routes.dart';
import '../../models/chat_model.dart';
import '../../models/user_model.dart';
import '../../services/firestore_service.dart';

class ChatListScreen extends StatelessWidget {
  const ChatListScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final userId = FirebaseAuth.instance.currentUser?.uid ?? '';
    final firestoreService = FirestoreService();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Messages'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: StreamBuilder<List<ChatModel>>(
        stream: firestoreService.getChatsForUser(userId),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(
              child: CircularProgressIndicator(color: AppTheme.primaryColor),
            );
          }

          final chats = snapshot.data ?? [];

          if (chats.isEmpty) {
            return Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.chat_bubble_outline,
                      size: 64, color: AppTheme.textHint),
                  const SizedBox(height: 16),
                  const Text(
                    'No messages yet',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w600,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Messages will appear when a claim is approved',
                    style: TextStyle(fontSize: 14, color: AppTheme.textSecondary),
                  ),
                ],
              ),
            );
          }

          return ListView.separated(
            padding: const EdgeInsets.all(16),
            itemCount: chats.length,
            separatorBuilder: (_, __) => const SizedBox(height: 8),
            itemBuilder: (context, index) {
              final chat = chats[index];
              final otherUserId = chat.participants
                  .firstWhere((id) => id != userId, orElse: () => '');

              return StreamBuilder<UserModel?>(
                stream: firestoreService.getUserStream(otherUserId),
                builder: (context, userSnap) {
                  final otherUser = userSnap.data;
                  final photoUrl = otherUser?.photoUrl;

                  return Container(
                    decoration: BoxDecoration(
                      color: AppTheme.surfaceColor,
                      borderRadius:
                          BorderRadius.circular(AppTheme.cardRadius),
                    ),
                    child: ListTile(
                      leading: CircleAvatar(
                        radius: 24,
                        backgroundColor: AppTheme.surfaceVariant,
                        backgroundImage: photoUrl != null && photoUrl.isNotEmpty
                            ? NetworkImage(photoUrl)
                            : null,
                        child: photoUrl == null || photoUrl.isEmpty
                            ? const Icon(Icons.person, color: AppTheme.textHint)
                            : null,
                      ),
                      title: Text(
                        otherUser?.name ?? 'User',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: chat.unreadBy.contains(userId) 
                              ? FontWeight.bold 
                              : FontWeight.w600,
                          color: Colors.white,
                        ),
                      ),
                      subtitle: Text(
                        chat.lastMessage.isNotEmpty
                            ? chat.lastMessage
                            : 'No messages yet',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: chat.unreadBy.contains(userId) 
                              ? FontWeight.w600 
                              : FontWeight.normal,
                          color: chat.unreadBy.contains(userId) 
                              ? Colors.white 
                              : AppTheme.textSecondary,
                        ),
                      ),
                      trailing: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          if (chat.unreadBy.contains(userId))
                            Container(
                              width: 8,
                              height: 8,
                              margin: const EdgeInsets.only(bottom: 4),
                              decoration: const BoxDecoration(
                                color: AppTheme.primaryColor,
                                shape: BoxShape.circle,
                              ),
                            ),
                          Text(
                            timeago.format(chat.updatedAt.toDate(), locale: 'en_short'),
                            style: TextStyle(
                              fontSize: 12,
                              color: chat.unreadBy.contains(userId) 
                                  ? AppTheme.primaryColor 
                                  : AppTheme.textHint,
                            ),
                          ),
                        ],
                      ),
                      onTap: () {
                        Navigator.pushNamed(
                          context,
                          AppRoutes.chat,
                          arguments: {'chatId': chat.chatId},
                        );
                      },
                      onLongPress: () {
                        showDialog(
                          context: context,
                          builder: (context) => AlertDialog(
                            backgroundColor: AppTheme.surfaceColor,
                            title: const Text('Delete Chat?', style: TextStyle(color: Colors.white)),
                            content: const Text(
                              'Delete this chat for yourself or for everyone?',
                              style: TextStyle(color: AppTheme.textSecondary),
                            ),
                            actions: [
                              TextButton(
                                onPressed: () => Navigator.pop(context),
                                child: const Text('Cancel', style: TextStyle(color: AppTheme.textHint)),
                              ),
                              TextButton(
                                onPressed: () {
                                  Navigator.pop(context); // Close dialog
                                  firestoreService.deleteChatForMe(chat.chatId);
                                },
                                child: const Text('Delete for Me', style: TextStyle(color: AppTheme.errorColor)),
                              ),
                              TextButton(
                                onPressed: () {
                                  Navigator.pop(context); // Close dialog
                                  firestoreService.deleteChatForEveryone(chat.chatId);
                                },
                                child: const Text('Delete for Everyone', style: TextStyle(color: AppTheme.errorColor)),
                              ),
                            ],
                          ),
                        );
                      },
                      shape: RoundedRectangleBorder(
                        borderRadius:
                            BorderRadius.circular(AppTheme.cardRadius),
                      ),
                    ),
                  );
                },
              );
            },
          );
        },
      ),
    );
  }
}
