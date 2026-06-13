import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../models/item_model.dart';
import '../models/claim_model.dart';
import '../models/chat_model.dart';
import '../models/fraud_report_model.dart';
import '../models/rating_model.dart';
import '../models/user_model.dart';

class FirestoreService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  // ─── ITEMS ──────────────────────────────────────────────

  /// Stream all available items
  Stream<List<ItemModel>> getItemsStream({String? category}) {
    Query query = _db
        .collection('items')
        .where('status', isEqualTo: 'available');

    if (category != null && category != 'All') {
      query = query.where('category', isEqualTo: category);
    }

    return query.snapshots().map((snapshot) {
        final items = snapshot.docs.map((doc) => ItemModel.fromJson(doc.data() as Map<String, dynamic>)).toList();
        // Sort locally to avoid needing a Firestore composite index
        items.sort((a, b) => b.createdAt.compareTo(a.createdAt));
        return items;
    });
  }

  /// Search items
  Future<List<ItemModel>> searchItems(String query) async {
    final snapshot = await _db
        .collection('items')
        .where('status', isEqualTo: 'available')
        .get();

    final lowerQuery = query.toLowerCase();
    final items = snapshot.docs
        .map((doc) => ItemModel.fromJson(doc.data()))
        .where((item) =>
            item.description.toLowerCase().contains(lowerQuery) ||
            item.category.toLowerCase().contains(lowerQuery) ||
            item.building.toLowerCase().contains(lowerQuery))
        .toList();
    
    items.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return items;
  }

  /// Get single item
  Future<ItemModel?> getItem(String itemId) async {
    final doc = await _db.collection('items').doc(itemId).get();
    if (doc.exists) {
      return ItemModel.fromJson(doc.data()!);
    }
    return null;
  }

  /// Create new item
  Future<void> createItem(ItemModel item) async {
    await _db.collection('items').doc(item.itemId).set(item.toJson());
  }

  /// Update item status
  Future<void> updateItemStatus(String itemId, String status) async {
    await _db.collection('items').doc(itemId).update({'status': status});
  }

  /// Get items by finder
  Stream<List<ItemModel>> getItemsByFinder(String finderId) {
    return _db
        .collection('items')
        .where('finderId', isEqualTo: finderId)
        .snapshots()
        .map((snapshot) {
            final items = snapshot.docs.map((doc) => ItemModel.fromJson(doc.data())).toList();
            items.sort((a, b) => b.createdAt.compareTo(a.createdAt));
            return items;
        });
  }

  // ─── CLAIMS ─────────────────────────────────────────────

  /// Create a claim
  Future<void> createClaim(ClaimModel claim) async {
    await _db.collection('claims').doc(claim.claimId).set(claim.toJson());
    // Note: item status stays 'available' until the finder approves the claim
  }

  /// Get claim by ID
  Future<ClaimModel?> getClaim(String claimId) async {
    final doc = await _db.collection('claims').doc(claimId).get();
    if (doc.exists) {
      return ClaimModel.fromJson(doc.data()!);
    }
    return null;
  }

  /// Stream claims for an item (for finder)
  Stream<List<ClaimModel>> getClaimsForItem(String itemId) {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    return _db
        .collection('claims')
        .where('itemId', isEqualTo: itemId)
        .where('finderId', isEqualTo: uid)
        .snapshots()
        .map((snapshot) {
            final claims = snapshot.docs.map((doc) => ClaimModel.fromJson(doc.data())).toList();
            claims.sort((a, b) => b.createdAt.compareTo(a.createdAt));
            return claims;
        });
  }

  /// Get claims by claimant
  Stream<List<ClaimModel>> getClaimsByClaimant(String claimantId) {
    return _db
        .collection('claims')
        .where('claimantId', isEqualTo: claimantId)
        .snapshots()
        .map((snapshot) {
            final claims = snapshot.docs.map((doc) => ClaimModel.fromJson(doc.data())).toList();
            claims.sort((a, b) => b.createdAt.compareTo(a.createdAt));
            return claims;
        });
  }

  /// Get user's claim on a specific item
  Future<ClaimModel?> getUserClaimOnItem(String itemId, String userId) async {
    final snapshot = await _db
        .collection('claims')
        .where('itemId', isEqualTo: itemId)
        .where('claimantId', isEqualTo: userId)
        .where('status', whereIn: ['pending', 'approved'])
        .get();
        
    if (snapshot.docs.isNotEmpty) {
      return ClaimModel.fromJson(snapshot.docs.first.data());
    }
    return null;
  }

  /// Get all claims relevant to a user (as finder or claimant) for notifications
  Stream<List<ClaimModel>> getClaimsForUser(String userId) {
    return _db
        .collection('claims')
        .where(Filter.or(
          Filter('claimantId', isEqualTo: userId),
          Filter('finderId', isEqualTo: userId),
        ))
        .snapshots()
        .map((snapshot) {
      final claims = snapshot.docs
          .map((doc) => ClaimModel.fromJson(doc.data()))
          .toList();
      claims.sort((a, b) => b.createdAt.compareTo(a.createdAt));
      return claims;
    });
  }

  /// Update claim
  Future<void> updateClaim(String claimId, Map<String, dynamic> updates) async {
    await _db.collection('claims').doc(claimId).update(updates);
  }

  /// Approve claim (generates OTP and 5 minute timer)
  Future<void> approveClaim(String claimId) async {
    // Generate 6 digit OTP
    final randomOtp = (100000 + (DateTime.now().millisecond % 900000)).toString().substring(0, 6);
    
    final claimDoc = await _db.collection('claims').doc(claimId).get();
    final itemId = claimDoc.data()?['itemId'] as String?;

    await _db.collection('claims').doc(claimId).update({
      'status': 'approved',
      'otp': randomOtp,
      'expiresAt': Timestamp.fromDate(
        DateTime.now().add(const Duration(minutes: 5)),
      ),
    });

    // Mark item as claimed now that finder approved
    if (itemId != null) {
      await updateItemStatus(itemId, 'claimed');
    }
  }

  /// Reject claim
  Future<void> rejectClaim(String claimId, String itemId) async {
    await _db.collection('claims').doc(claimId).update({
      'status': 'rejected',
    });
    await updateItemStatus(itemId, 'available');
  }

  // ─── HANDOVER VERIFICATION ──────────────────────────────

  /// Update verification checklist (individual checks)
  Future<void> updateVerificationCheck(
      String claimId, String field, bool value) async {
    await _db.collection('claims').doc(claimId).update({field: value});
  }

  /// Confirm handover (should ideally go through Cloud Function)
  Future<void> confirmHandover(String claimId, String itemId) async {
    await _db.collection('claims').doc(claimId).update({
      'allChecksPassed': true,
      'status': 'completed',
    });
    await updateItemStatus(itemId, 'returned');
  }

  // ─── FRAUD REPORTS ──────────────────────────────────────

  /// Create fraud report
  Future<void> createFraudReport(FraudReportModel report) async {
    await _db
        .collection('fraud_reports')
        .doc(report.reportId)
        .set(report.toJson());

    // The claim is marked as fraudulent, but the item becomes available again for legitimate claimants
    await updateItemStatus(report.itemId, 'available');
    await updateClaim(report.claimId, {'status': 'fraud_reported'});
  }

  // ─── CHATS ──────────────────────────────────────────────

  /// Create or get existing chat
  Future<ChatModel> getOrCreateChat(
      String itemId, List<String> participants) async {
    final currentUserId = FirebaseAuth.instance.currentUser?.uid;
    if (currentUserId == null) throw Exception('Not authenticated');

    // Only query chats where the current user is a participant
    // Then filter in-memory for the exact pair
    final existing = await _db
        .collection('chats')
        .where('participants', arrayContains: currentUserId)
        .get();

    for (final doc in existing.docs) {
      final chat = ChatModel.fromJson(doc.data());
      if (chat.participants.toSet().containsAll(participants)) {
        return chat;
      }
    }

    // Create new chat
    final chatRef = _db.collection('chats').doc();
    final chat = ChatModel(
      chatId: chatRef.id,
      itemId: itemId,
      participants: participants,
    );
    await chatRef.set(chat.toJson());
    return chat;
  }

  /// Stream a single chat
  Stream<ChatModel?> getChatStream(String chatId) {
    return _db.collection('chats').doc(chatId).snapshots().map((doc) {
      if (doc.exists) {
        return ChatModel.fromJson(doc.data()!);
      }
      return null;
    });
  }

  /// Stream chats for a user
  Stream<List<ChatModel>> getChatsForUser(String userId) {
    return _db
        .collection('chats')
        .where('participants', arrayContains: userId)
        .snapshots()
        .map((snapshot) {
      final chats = snapshot.docs
          .map((doc) => ChatModel.fromJson(doc.data()))
          .where((chat) => chat.lastMessage.isNotEmpty && !chat.deletedBy.contains(userId)) // NEW filter
          .toList();
      chats.sort((a, b) => b.updatedAt.compareTo(a.updatedAt));

      // Asynchronously mark unread messages as delivered when they reach the user's device
      for (var chat in chats) {
        if (chat.unreadBy.contains(userId)) {
          _markChatAsDeliveredAsynchronously(chat.chatId, userId);
        }
      }

      return chats;
    });
  }

  Future<void> _markChatAsDeliveredAsynchronously(String chatId, String userId) async {
    try {
      final messagesSnap = await _db
          .collection('chats')
          .doc(chatId)
          .collection('messages')
          .get(const GetOptions(source: Source.server));
      
      if (messagesSnap.docs.isEmpty) return;
      
      final batch = _db.batch();
      bool hasUpdates = false;
      for (var doc in messagesSnap.docs) {
        final data = doc.data();
        if (data['senderId'] != userId && data['status'] == 'sent') {
          batch.update(doc.reference, {'status': 'delivered', 'read': false});
          hasUpdates = true;
        }
      }
      if (hasUpdates) {
        await batch.commit();
      }
    } catch (e) {
      // Ignore background errors
    }
  }

  /// Stream messages for a chat
  Stream<List<MessageModel>> getMessages(String chatId, String userId) {
    return _db
        .collection('chats')
        .doc(chatId)
        .collection('messages')
        .orderBy('timestamp', descending: true)
        .snapshots()
        .map((snapshot) {
          final messages = snapshot.docs
            .map((doc) => MessageModel.fromJson(doc.data()))
            .where((msg) => !msg.deletedBy.contains(userId))
            .toList();

          // Asynchronously mark messages as read if we just received them while chat is open
          _markReadAsynchronously(chatId, userId, messages);

          return messages;
        });
  }

  void _markReadAsynchronously(String chatId, String currentUserId, List<MessageModel> messages) {
    final batch = _db.batch();
    bool hasUpdates = false;
    for (var msg in messages) {
      if (msg.senderId != currentUserId && msg.status != 'read') {
        final ref = _db.collection('chats').doc(chatId).collection('messages').doc(msg.messageId);
        batch.update(ref, {'status': 'read', 'read': true});
        hasUpdates = true;
      }
    }
    if (hasUpdates) {
      batch.commit();
    }
  }

  /// Send message
  Future<void> sendMessage(MessageModel message) async {
    final msgRef = _db
        .collection('chats')
        .doc(message.chatId)
        .collection('messages')
        .doc(message.messageId);

    await msgRef.set(message.toJson());

    // Get chat to find the other participant to mark as unread
    final chatDoc = await _db.collection('chats').doc(message.chatId).get();
    final participants = List<String>.from(chatDoc.data()?['participants'] ?? []);
    final otherParticipants = participants.where((id) => id != message.senderId).toList();

    String displayMessage = message.text;
    if (message.videoUrl != null && message.videoUrl!.isNotEmpty) {
      displayMessage = '🎥 Video';
    } else if (message.imageUrl != null && message.imageUrl!.isNotEmpty) {
      displayMessage = '📷 Image';
    } else if (message.audioUrl != null && message.audioUrl!.isNotEmpty) {
      displayMessage = '🎤 Voice Message';
    }

    // Update chat's last message, clear deletedBy, and add other participants to unreadBy
    await _db.collection('chats').doc(message.chatId).update({
      'lastMessage': displayMessage,
      'updatedAt': Timestamp.now(),
      'deletedBy': [], // Important: Chat pops back up for anyone who "deleted" it
      'unreadBy': FieldValue.arrayUnion(otherParticipants),
    });
  }

  /// Mark chat as read for a user
  Future<void> markChatAsRead(String chatId, String userId) async {
    // 1. Update the chat document
    await _db.collection('chats').doc(chatId).update({
      'unreadBy': FieldValue.arrayRemove([userId])
    });

    // 2. Mark individual messages as read
    final messagesSnap = await _db.collection('chats').doc(chatId).collection('messages').get();
    final batch = _db.batch();
    bool hasUpdates = false;

    for (var doc in messagesSnap.docs) {
      final data = doc.data();
      if (data['senderId'] != userId && data['status'] != 'read') {
        batch.update(doc.reference, {'status': 'read', 'read': true});
        hasUpdates = true;
      }
    }

    if (hasUpdates) {
      await batch.commit();
    }
  }

  /// Delete message for everyone (permanent deletion)
  Future<void> deleteMessageForEveryone(String chatId, String messageId) async {
    await _db
        .collection('chats')
        .doc(chatId)
        .collection('messages')
        .doc(messageId)
        .delete();
  }

  /// Delete message for me (hides it for current user)
  Future<void> deleteMessageForMe(String chatId, String messageId) async {
    final userId = FirebaseAuth.instance.currentUser?.uid;
    if (userId == null) return;
    
    await _db
        .collection('chats')
        .doc(chatId)
        .collection('messages')
        .doc(messageId)
        .update({
          'deletedBy': FieldValue.arrayUnion([userId])
        });
  }

  /// Delete an entire chat for everyone (wipes data for all)
  Future<void> deleteChatForEveryone(String chatId) async {
    final messagesSnapshot = await _db
        .collection('chats')
        .doc(chatId)
        .collection('messages')
        .get();

    final batch = _db.batch();
    // Delete all messages first
    for (var doc in messagesSnapshot.docs) {
      batch.delete(doc.reference);
    }
    // Delete the chat document itself
    batch.delete(_db.collection('chats').doc(chatId));
    await batch.commit();
  }

  /// Delete an entire chat for me (hides it locally for the current user)
  Future<void> deleteChatForMe(String chatId) async {
    final userId = FirebaseAuth.instance.currentUser?.uid;
    if (userId == null) return;

    // Fetch all messages first BEFORE doing any writes
    final messagesSnapshot = await _db
        .collection('chats')
        .doc(chatId)
        .collection('messages')
        .get();

    // Use a single atomic batch so everything succeeds or fails together
    final batch = _db.batch();

    // 1. Hide the chat room from this user's list
    batch.update(_db.collection('chats').doc(chatId), {
      'deletedBy': FieldValue.arrayUnion([userId])
    });

    // 2. Mark all current messages as deleted for this user
    for (var doc in messagesSnapshot.docs) {
      batch.update(doc.reference, {
        'deletedBy': FieldValue.arrayUnion([userId])
      });
    }

    await batch.commit();
  }

  /// Update typing status for a chat
  Future<void> updateTypingStatus(String chatId, String userId, bool isTyping) async {
    await _db.collection('chats').doc(chatId).update({
      'typingUsers': isTyping 
          ? FieldValue.arrayUnion([userId]) 
          : FieldValue.arrayRemove([userId])
    });
  }

  // ─── RATINGS ────────────────────────────────────────────

  /// Create rating
  Future<void> createRating(RatingModel rating) async {
    await _db.collection('ratings').doc(rating.ratingId).set(rating.toJson());

    // Update user's aggregate rating
    final ratingsSnapshot = await _db
        .collection('ratings')
        .where('ratedId', isEqualTo: rating.ratedId)
        .get();

    final ratings = ratingsSnapshot.docs
        .map((doc) => RatingModel.fromJson(doc.data()))
        .toList();

    final averageRating =
        ratings.fold(0.0, (total, r) => total + r.score) / ratings.length;

    await _db.collection('users').doc(rating.ratedId).update({
      'rating': averageRating,
      'totalRatings': ratings.length,
    });
  }

  /// Check if user already rated for this item
  Future<bool> hasUserRated(String raterId, String itemId) async {
    final snapshot = await _db
        .collection('ratings')
        .where('raterId', isEqualTo: raterId)
        .where('itemId', isEqualTo: itemId)
        .get();
    return snapshot.docs.isNotEmpty;
  }

  // ─── USER ───────────────────────────────────────────────

  /// Get user by ID
  Future<UserModel?> getUser(String userId) async {
    final doc = await _db.collection('users').doc(userId).get();
    if (doc.exists) {
      return UserModel.fromJson(doc.data()!);
    }
    return null;
  }

  /// Stream user profile by ID
  Stream<UserModel?> getUserStream(String userId) {
    return _db.collection('users').doc(userId).snapshots().map((doc) {
      if (doc.exists) {
        return UserModel.fromJson(doc.data()!);
      }
      return null;
    });
  }
  /// Update user's profile photo URL
  Future<void> updateUserPhoto(String userId, String photoUrl) async {
    await _db.collection('users').doc(userId).update({
      'photoUrl': photoUrl,
    });
  }

  /// Get ratings received by a user
  Future<List<RatingModel>> getRatingsForUser(String userId) async {
    final snapshot = await _db
        .collection('ratings')
        .where('ratedId', isEqualTo: userId)
        .get();
    final ratings =
        snapshot.docs.map((doc) => RatingModel.fromJson(doc.data())).toList();
    ratings.sort((a, b) => b.score.compareTo(a.score));
    return ratings;
  }
}
