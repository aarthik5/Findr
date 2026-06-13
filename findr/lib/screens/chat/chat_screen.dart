import 'dart:async';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:uuid/uuid.dart';
import 'package:intl/intl.dart';
import 'package:record/record.dart';
import 'package:path_provider/path_provider.dart';
import 'package:permission_handler/permission_handler.dart';
import '../../config/theme.dart';
import '../../models/chat_model.dart';
import '../../models/user_model.dart';
import '../../services/firestore_service.dart';
import '../../services/storage_service.dart';
import 'package:image_picker/image_picker.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../../widgets/video_message_bubble.dart';
import '../../widgets/voice_message_bubble.dart';

class ChatScreen extends StatefulWidget {
  final String chatId;
  const ChatScreen({super.key, required this.chatId});

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final _messageController = TextEditingController();
  final _firestoreService = FirestoreService();
  final _storageService = StorageService();
  final _scrollController = ScrollController();
  final _currentUserId = FirebaseAuth.instance.currentUser?.uid ?? '';
  Timer? _typingTimer;
  bool _isTyping = false;

  final _audioRecorder = AudioRecorder();
  bool _isRecording = false;
  String? _recordFilePath;
  bool _isUploadingMedia = false;
  
  late Stream<List<MessageModel>> _messagesStream;
  late Stream<ChatModel?> _chatStream;

  @override
  void initState() {
    super.initState();
    _messagesStream = _firestoreService.getMessages(widget.chatId, _currentUserId);
    _chatStream = _firestoreService.getChatStream(widget.chatId);
    _markRead();
  }

  void _markRead() {
    _firestoreService.markChatAsRead(widget.chatId, _currentUserId);
  }

  void _sendMessage({String? audioUrl}) {
    final text = _messageController.text.trim();
    if (text.isEmpty && audioUrl == null) return;

    // Clear typing status immediately upon sending
    _setTyping(false);

    final message = MessageModel(
      messageId: const Uuid().v4(),
      chatId: widget.chatId,
      senderId: _currentUserId,
      text: text,
      audioUrl: audioUrl,
    );

    _firestoreService.sendMessage(message);
    _messageController.clear();

    // Scroll to bottom (which is 0.0 when reversed)
    Future.delayed(const Duration(milliseconds: 100), () {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          0.0,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  Future<void> _startRecording() async {
    final status = await Permission.microphone.request();
    if (status != PermissionStatus.granted) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Microphone permission is required')),
        );
      }
      return;
    }

    try {
      final dir = await getApplicationDocumentsDirectory();
      _recordFilePath = '${dir.path}/record_${DateTime.now().millisecondsSinceEpoch}.m4a';
      await _audioRecorder.start(
        const RecordConfig(encoder: AudioEncoder.aacLc),
        path: _recordFilePath!,
      );
      setState(() => _isRecording = true);
    } catch (e) {
      debugPrint('Error starting record: $e');
    }
  }

  Future<void> _stopRecording() async {
    try {
      final path = await _audioRecorder.stop();
      setState(() => _isRecording = false);
      
      if (path != null) {
        final file = File(path);
        setState(() => _isUploadingMedia = true);
        try {
          // Upload file
          final msgId = const Uuid().v4();
          final url = await _storageService.uploadVoiceNote(widget.chatId, msgId, file);
          
          // Send message with generated ID so we can use it for storage path
          final message = MessageModel(
            messageId: msgId,
            chatId: widget.chatId,
            senderId: _currentUserId,
            text: '', // No text
            audioUrl: url,
          );
          await _firestoreService.sendMessage(message);

          if (mounted) {
            Future.delayed(const Duration(milliseconds: 300), () {
              if (_scrollController.hasClients) {
                _scrollController.animateTo(
                  0.0,
                  duration: const Duration(milliseconds: 300),
                  curve: Curves.easeOut,
                );
              }
            });
          }
        } finally {
          if (mounted) setState(() => _isUploadingMedia = false);
        }
      }
    } catch (e) {
      debugPrint('Error stopping record: $e');
    }
  }

  Future<void> _pickMedia(ImageSource source, {bool? isVideo}) async {
    final picker = ImagePicker();
    XFile? pickedFile;
    bool isPickedVideo = false;

    if (source == ImageSource.gallery) {
      pickedFile = await picker.pickMedia(imageQuality: 70, maxWidth: 1080);
      if (pickedFile != null) {
        final path = pickedFile.path.toLowerCase();
        isPickedVideo = path.endsWith('.mp4') || path.endsWith('.mov') || path.endsWith('.m4v');
      }
    } else {
      if (isVideo == true) {
        pickedFile = await picker.pickVideo(source: source, maxDuration: const Duration(minutes: 3));
        isPickedVideo = true;
      } else {
        pickedFile = await picker.pickImage(source: source, imageQuality: 70, maxWidth: 1080);
        isPickedVideo = false;
      }
    }
        
    if (pickedFile == null) return;
    
    setState(() => _isUploadingMedia = true);
    try {
      final file = File(pickedFile.path);
      final msgId = const Uuid().v4();
      final url = await _storageService.uploadChatMedia(widget.chatId, msgId, file, isPickedVideo);
      
      final message = MessageModel(
        messageId: msgId,
        chatId: widget.chatId,
        senderId: _currentUserId,
        text: '',
        imageUrl: isPickedVideo ? null : url,
        videoUrl: isPickedVideo ? url : null,
      );
      
      await _firestoreService.sendMessage(message);

      if (mounted) {
        if (_scrollController.hasClients) {
          _scrollController.animateTo(
            0.0,
            duration: const Duration(milliseconds: 300),
            curve: Curves.easeOut,
          );
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to upload media: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _isUploadingMedia = false);
    }
  }

  void _showCameraOptions() {
    showModalBottomSheet(
      context: context,
      backgroundColor: AppTheme.surfaceColor,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 20),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              _buildAttachmentOption(
                icon: Icons.camera_alt,
                color: Colors.blue,
                label: 'Take Photo',
                onTap: () {
                  Navigator.pop(context);
                  _pickMedia(ImageSource.camera, isVideo: false);
                },
              ),
              _buildAttachmentOption(
                icon: Icons.videocam,
                color: Colors.orange,
                label: 'Record Video',
                onTap: () {
                  Navigator.pop(context);
                  _pickMedia(ImageSource.camera, isVideo: true);
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showAttachmentMenu() {
    showModalBottomSheet(
      context: context,
      backgroundColor: AppTheme.surfaceColor,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 20),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              _buildAttachmentOption(
                icon: Icons.camera_alt,
                color: Colors.blue,
                label: 'Camera',
                onTap: () {
                  Navigator.pop(context);
                  _showCameraOptions();
                },
              ),
              _buildAttachmentOption(
                icon: Icons.photo_library,
                color: Colors.purple,
                label: 'Gallery',
                onTap: () {
                  Navigator.pop(context);
                  _pickMedia(ImageSource.gallery);
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildAttachmentOption({
    required IconData icon,
    required Color color,
    required String label,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 60,
            height: 60,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.2),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, color: color, size: 28),
          ),
          const SizedBox(height: 8),
          Text(label, style: const TextStyle(color: Colors.white, fontSize: 13)),
        ],
      ),
    );
  }

  void _setTyping(bool isTyping) {
    if (_isTyping == isTyping) return;
    _isTyping = isTyping;
    _firestoreService.updateTypingStatus(widget.chatId, _currentUserId, isTyping);
  }

  void _onTyping(String text) {
    if (text.isNotEmpty) {
      _setTyping(true);
      _typingTimer?.cancel();
      _typingTimer = Timer(const Duration(seconds: 2), () {
        _setTyping(false);
      });
    } else {
      _setTyping(false);
      _typingTimer?.cancel();
    }
  }

  @override
  void dispose() {
    _audioRecorder.dispose();
    _typingTimer?.cancel();
    _setTyping(false);
    _messageController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        titleSpacing: 0,
        title: StreamBuilder<ChatModel?>(
          stream: _chatStream,
          builder: (context, chatSnap) {
            final chat = chatSnap.data;
            if (chat == null) return const Text('Chat');
            
            final otherUserId = chat.participants.firstWhere(
              (id) => id != _currentUserId, 
              orElse: () => ''
            );
            
            return StreamBuilder<UserModel?>(
              stream: _firestoreService.getUserStream(otherUserId),
              builder: (context, userSnap) {
                final otherUser = userSnap.data;
                final photoUrl = otherUser?.photoUrl;
                
                return Row(
                  children: [
                    CircleAvatar(
                      radius: 16,
                      backgroundColor: AppTheme.surfaceVariant,
                      backgroundImage: photoUrl != null && photoUrl.isNotEmpty
                          ? NetworkImage(photoUrl)
                          : null,
                      child: photoUrl == null || photoUrl.isEmpty
                          ? const Icon(Icons.person, size: 18, color: AppTheme.textHint)
                          : null,
                    ),
                    const SizedBox(width: 12),
                    Text(
                      otherUser?.name ?? 'User',
                      style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
                    ),
                  ],
                );
              },
            );
          },
        ),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: Column(
        children: [
          // Messages
          Expanded(
            child: StreamBuilder<List<MessageModel>>(
              stream: _messagesStream,
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(
                    child: CircularProgressIndicator(
                        color: AppTheme.primaryColor),
                  );
                }

                final messages = snapshot.data ?? [];

                if (messages.isEmpty) {
                  return Center(
                    child: Text(
                      'Start a conversation',
                      style: TextStyle(
                          fontSize: 14, color: AppTheme.textSecondary),
                    ),
                  );
                }

                return ListView.builder(
                  reverse: true,
                  controller: _scrollController,
                  padding: const EdgeInsets.all(16),
                  itemCount: messages.length,
                  itemBuilder: (context, index) {
                    final msg = messages[index];
                    final isMe = msg.senderId == _currentUserId;
                    return _buildMessageBubble(msg, isMe);
                  },
                );
              },
            ),
          ),
          // Typing Indicator
          StreamBuilder<ChatModel?>(
            stream: _chatStream,
            builder: (context, snapshot) {
              final chat = snapshot.data;
              if (chat == null) return const SizedBox.shrink();

              final otherUserId = chat.participants.firstWhere(
                (id) => id != _currentUserId,
                orElse: () => '',
              );

              final isOtherUserTyping = chat.typingUsers.contains(otherUserId);

              if (isOtherUserTyping) {
                return Container(
                  padding: const EdgeInsets.only(left: 16, bottom: 8, top: 4),
                  alignment: Alignment.centerLeft,
                  child: Row(
                    children: [
                      Text(
                        'Typing...',
                        style: TextStyle(
                          fontSize: 13,
                          color: AppTheme.textHint,
                          fontStyle: FontStyle.italic,
                        ),
                      ),
                    ],
                  ),
                );
              }

              return const SizedBox.shrink();
            },
          ),
          // Input bar
          _buildInputBar(),
        ],
      ),
    );
  }

  Widget _buildMessageBubble(MessageModel message, bool isMe) {
    return Align(
      alignment: isMe ? Alignment.centerRight : Alignment.centerLeft,
      child: GestureDetector(
        onLongPress: () {
          showDialog(
            context: context,
            builder: (context) => AlertDialog(
              backgroundColor: AppTheme.surfaceColor,
              title: const Text('Delete Message?', style: TextStyle(color: Colors.white)),
              content: const Text(
                'Delete this message for yourself or for everyone?',
                style: TextStyle(color: AppTheme.textSecondary),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('Cancel', style: TextStyle(color: AppTheme.textHint)),
                ),
                TextButton(
                  onPressed: () {
                    Navigator.pop(context);
                    _firestoreService.deleteMessageForMe(widget.chatId, message.messageId);
                  },
                  child: const Text('Delete for Me', style: TextStyle(color: AppTheme.errorColor)),
                ),
                if (isMe) // Only the sender can delete for everyone
                  TextButton(
                    onPressed: () {
                      Navigator.pop(context);
                      _firestoreService.deleteMessageForEveryone(widget.chatId, message.messageId);
                    },
                    child: const Text('Delete for Everyone', style: TextStyle(color: AppTheme.errorColor)),
                  ),
              ],
            ),
          );
        },
        child: Container(
          margin: const EdgeInsets.only(bottom: 8),
        constraints: BoxConstraints(
          maxWidth: MediaQuery.of(context).size.width * 0.75,
        ),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        decoration: BoxDecoration(
          color: isMe ? AppTheme.primaryColor : AppTheme.surfaceColor,
          borderRadius: BorderRadius.only(
            topLeft: const Radius.circular(16),
            topRight: const Radius.circular(16),
            bottomLeft: isMe
                ? const Radius.circular(16)
                : const Radius.circular(4),
            bottomRight: isMe
                ? const Radius.circular(4)
                : const Radius.circular(16),
          ),
        ),
        child: Column(
          crossAxisAlignment:
              isMe ? CrossAxisAlignment.end : CrossAxisAlignment.start,
          children: [
            if (message.imageUrl != null && message.imageUrl!.isNotEmpty)
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: CachedNetworkImage(
                  imageUrl: message.imageUrl!,
                  width: 200,
                  fit: BoxFit.cover,
                  placeholder: (context, url) => Container(
                    width: 200,
                    height: 200,
                    color: AppTheme.surfaceVariant,
                    child: const Center(child: CircularProgressIndicator()),
                  ),
                  errorWidget: (context, url, error) => const Icon(Icons.error),
                ),
              )
            else if (message.videoUrl != null && message.videoUrl!.isNotEmpty)
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: VideoMessageBubble(
                  videoUrl: message.videoUrl!,
                  isMe: isMe,
                ),
              )
            else if (message.audioUrl != null && message.audioUrl!.isNotEmpty)
              VoiceMessageBubble(
                audioUrl: message.audioUrl!,
                isMe: isMe,
              )
            else
              Text(
                message.text,
                style: TextStyle(
                  fontSize: 15,
                  color: isMe ? Colors.white : AppTheme.textPrimary,
                  height: 1.4,
                ),
              ),
            const SizedBox(height: 4),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  DateFormat('h:mm a')
                      .format(message.timestamp.toDate()),
                  style: TextStyle(
                    fontSize: 11,
                    color: isMe
                        ? Colors.white.withValues(alpha: 0.7)
                        : AppTheme.textHint,
                  ),
                ),
                if (isMe) ...[
                  const SizedBox(width: 4),
                  Icon(
                    message.status == 'sent' ? Icons.check : Icons.done_all,
                    size: 14,
                    color: message.status == 'read'
                        ? AppTheme.accentColor
                        : Colors.white.withValues(alpha: 0.7),
                  ),
                ],
              ],
            ),
          ],
        ),
      ),
    ),
    );
  }

  Widget _buildInputBar() {
    return Container(
      padding: EdgeInsets.fromLTRB(
        16,
        8,
        8,
        MediaQuery.of(context).padding.bottom + 8,
      ),
      decoration: BoxDecoration(
        color: AppTheme.surfaceColor,
        border: Border(
          top: BorderSide(color: Colors.white.withValues(alpha: 0.06)),
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (_isUploadingMedia)
            const Padding(
              padding: EdgeInsets.only(bottom: 8.0),
              child: LinearProgressIndicator(
                backgroundColor: AppTheme.surfaceVariant,
                color: AppTheme.primaryColor,
              ),
            ),
          Row(
            children: [
              IconButton(
                icon: const Icon(Icons.add, color: AppTheme.textHint, size: 28),
                onPressed: _showAttachmentMenu,
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(),
              ),
              const SizedBox(width: 12),
              Expanded(
            child: Container(
              decoration: BoxDecoration(
                color: AppTheme.surfaceVariant,
                borderRadius: BorderRadius.circular(24),
              ),
              child: _isRecording
                ? const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                    child: Text('Recording...', style: TextStyle(color: AppTheme.errorColor, fontSize: 15, fontWeight: FontWeight.bold)),
                  )
                : TextField(
                    controller: _messageController,
                    style: const TextStyle(color: Colors.white, fontSize: 15),
                    decoration: InputDecoration(
                      hintText: 'Type a message...',
                      hintStyle:
                          TextStyle(color: AppTheme.textHint, fontSize: 15),
                      border: InputBorder.none,
                      enabledBorder: InputBorder.none,
                      focusedBorder: InputBorder.none,
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 20,
                        vertical: 10,
                      ),
                    ),
                    onChanged: (text) {
                      _onTyping(text);
                      setState(() {}); // Rebuild to toggle mic/send icon
                    },
                    onSubmitted: (_) => _sendMessage(),
                  ),
            ),
          ),
          const SizedBox(width: 8),
          GestureDetector(
            onLongPress: () {
              if (_messageController.text.isEmpty) {
                _startRecording();
              }
            },
            onLongPressUp: () {
              if (_isRecording) {
                _stopRecording();
              }
            },
            child: Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: AppTheme.primaryColor,
                shape: BoxShape.circle,
              ),
              child: IconButton(
                onPressed: _messageController.text.isNotEmpty 
                    ? () => _sendMessage() 
                    : null,
                icon: Icon(
                  _messageController.text.isNotEmpty ? Icons.send : Icons.mic, 
                  color: Colors.white, 
                  size: 22
                ),
              ),
            ),
          ),
        ],
      ),
        ],
      ),
    );
  }
}
