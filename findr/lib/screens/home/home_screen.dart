import 'dart:async';
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../../config/theme.dart';
import '../../config/routes.dart';
import '../../models/item_model.dart';
import '../../services/firestore_service.dart';
import '../../widgets/item_card.dart';
import '../../widgets/category_chip.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final _firestoreService = FirestoreService();
  final _searchController = TextEditingController();
  String _selectedCategory = 'All';
  int _currentNavIndex = 0;
  List<ItemModel> _searchResults = [];
  bool _isSearching = false;
  bool _hasPendingNotifications = false;
  int _unreadChatCount = 0;
  String? _userPhotoUrl;
  StreamSubscription? _claimsSubscription;
  StreamSubscription? _unreadChatsSubscription;
  StreamSubscription? _userProfileSubscription;
  Stream<List<ItemModel>>? _itemsStream;

  @override
  void initState() {
    super.initState();
    _listenToPendingNotifications();
    _itemsStream = _firestoreService.getItemsStream(
      category: _selectedCategory == 'All' ? null : _selectedCategory,
    );
  }

  void _listenToPendingNotifications() async {
    final userId = FirebaseAuth.instance.currentUser?.uid;
    if (userId == null) return;
    
    // Fetch and listen to user profile for photo
    _userProfileSubscription?.cancel();
    _userProfileSubscription = _firestoreService.getUserStream(userId).listen((userProfile) {
      if (mounted) {
        setState(() {
          _userPhotoUrl = userProfile?.photoUrl;
        });
      }
    });
    
    // Listen to claims in real time for yellow dot
    _claimsSubscription = _firestoreService.getClaimsForUser(userId).listen((claims) {
      final hasPending = claims.any((c) {
        if (c.status == 'pending') {
          // Show dot for finders if there's a new pending claim
          return c.finderId == userId;
        } else if (c.status == 'approved') {
          // Show dot for claimants if their claim gets approved
          return c.claimantId == userId;
        }
        return false;
      });
      if (mounted) setState(() => _hasPendingNotifications = hasPending);
    });

    // Listen to chats for unread badge
    _unreadChatsSubscription = _firestoreService.getChatsForUser(userId).listen((chats) {
      final unreadCount = chats.where((chat) => chat.unreadBy.contains(userId)).length;
      if (mounted) setState(() => _unreadChatCount = unreadCount);
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    _claimsSubscription?.cancel();
    _unreadChatsSubscription?.cancel();
    _userProfileSubscription?.cancel();
    super.dispose();
  }

  Future<void> _performSearch(String query) async {
    if (query.isEmpty) {
      setState(() {
        _isSearching = false;
        _searchResults = [];
      });
      return;
    }

    setState(() => _isSearching = true);
    final results = await _firestoreService.searchItems(query);
    setState(() => _searchResults = results);
  }

  void _onNavTap(int index) {
    if (index == 0) return; // Already on home
    setState(() => _currentNavIndex = index);
    late final String route;
    switch (index) {
      case 1:
        route = AppRoutes.chatList;
        break;
      case 2:
        route = AppRoutes.profile;
        break;
      default:
        return;
    }
    Navigator.pushNamed(context, route).then((_) {
      if (mounted) setState(() => _currentNavIndex = 0);
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            // App bar
            _buildAppBar(),
            const SizedBox(height: 12),
            // Search bar
            _buildSearchBar(),
            const SizedBox(height: 16),
            // Filter chips
            FilterBar(
              selectedCategory: _selectedCategory,
              onCategorySelected: (category) {
                setState(() {
                  _selectedCategory = category;
                  _isSearching = false;
                  _searchController.clear();
                  _itemsStream = _firestoreService.getItemsStream(
                    category: _selectedCategory == 'All' ? null : _selectedCategory,
                  );
                });
              },
            ),
            const SizedBox(height: 12),
            // Item list
            Expanded(
              child: _isSearching
                  ? _buildSearchResults()
                  : _buildItemStream(),
            ),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => Navigator.pushNamed(context, AppRoutes.postItem),
        icon: const Icon(Icons.add, size: 22),
        label: const Text(
          'Post Found Item',
          style: TextStyle(fontWeight: FontWeight.w600),
        ),
      ),
      bottomNavigationBar: _buildBottomNav(),
    );
  }

  Widget _buildAppBar() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 12, 16, 0),
      child: Row(
        children: [
          // Logo
          ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: Image.asset(
              'assets/images/app_icon.png',
              width: 40,
              height: 40,
            ),
          ),
          const Spacer(),
          // Notification bell
          IconButton(
            onPressed: () {
              Navigator.pushNamed(context, AppRoutes.notifications); // Yellow dot handles itself via stream
            },
            icon: Stack(
              children: [
                const Icon(Icons.notifications_outlined,
                    color: AppTheme.textSecondary, size: 26),
                if (_hasPendingNotifications)
                  Positioned(
                    right: 0,
                    top: 0,
                    child: Container(
                      width: 8,
                      height: 8,
                      decoration: BoxDecoration(
                        color: AppTheme.accentColor,
                        shape: BoxShape.circle,
                      ),
                    ),
                  ),
              ],
            ),
          ),
          // Avatar
          GestureDetector(
            onTap: () {
              Navigator.pushNamed(context, AppRoutes.profile);
            },
            child: CircleAvatar(
              radius: 18,
              backgroundColor: AppTheme.surfaceVariant,
              backgroundImage: _userPhotoUrl != null && _userPhotoUrl!.isNotEmpty
                  ? NetworkImage(_userPhotoUrl!)
                  : null,
              child: _userPhotoUrl == null || _userPhotoUrl!.isEmpty
                  ? const Icon(Icons.person, size: 20, color: AppTheme.textHint)
                  : null,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSearchBar() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Container(
        decoration: BoxDecoration(
          color: AppTheme.surfaceColor,
          borderRadius: BorderRadius.circular(AppTheme.inputRadius),
          border: Border.all(color: Colors.white.withValues(alpha: 0.08)),
        ),
        child: TextField(
          controller: _searchController,
          style: const TextStyle(color: Colors.white, fontSize: 15),
          onChanged: _performSearch,
          decoration: InputDecoration(
            hintText: 'Search lost items...',
            hintStyle: TextStyle(color: AppTheme.textHint, fontSize: 15),
            prefixIcon: const Icon(Icons.search, color: AppTheme.textHint),
            suffixIcon: _searchController.text.isNotEmpty
                ? IconButton(
                    icon: const Icon(Icons.clear, color: AppTheme.textHint),
                    onPressed: () {
                      _searchController.clear();
                      _performSearch('');
                    },
                  )
                : null,
            border: InputBorder.none,
            enabledBorder: InputBorder.none,
            focusedBorder: InputBorder.none,
            contentPadding:
                const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          ),
        ),
      ),
    );
  }

  Widget _buildItemStream() {
    return StreamBuilder<List<ItemModel>>(
      stream: _itemsStream,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(
            child: CircularProgressIndicator(color: AppTheme.primaryColor),
          );
        }

        if (snapshot.hasError) {
          return Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.error_outline,
                    size: 48, color: AppTheme.textHint),
                const SizedBox(height: 12),
                Text(
                  'Unable to load items',
                  style: TextStyle(color: AppTheme.textSecondary),
                ),
              ],
            ),
          );
        }

        final items = snapshot.data ?? [];

        if (items.isEmpty) {
          return _buildEmptyState();
        }

        return RefreshIndicator(
          color: AppTheme.primaryColor,
          backgroundColor: AppTheme.surfaceColor,
          onRefresh: () async {
            setState(() {}); // Trigger rebuild
          },
          child: ListView.builder(
            padding: const EdgeInsets.only(bottom: 80),
            itemCount: items.length,
            itemBuilder: (context, index) {
              return ItemCard(
                item: items[index],
                onTap: () {
                  Navigator.pushNamed(
                    context,
                    AppRoutes.itemDetail,
                    arguments: {'itemId': items[index].itemId},
                  );
                },
              );
            },
          ),
        );
      },
    );
  }

  Widget _buildSearchResults() {
    if (_searchResults.isEmpty) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.search_off, size: 48, color: AppTheme.textHint),
            const SizedBox(height: 12),
            Text(
              'No items found',
              style: TextStyle(color: AppTheme.textSecondary),
            ),
          ],
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.only(bottom: 80),
      itemCount: _searchResults.length,
      itemBuilder: (context, index) {
        return ItemCard(
          item: _searchResults[index],
          onTap: () {
            Navigator.pushNamed(
              context,
              AppRoutes.itemDetail,
              arguments: {'itemId': _searchResults[index].itemId},
            );
          },
        );
      },
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 80,
            height: 80,
            decoration: BoxDecoration(
              color: AppTheme.primaryColor.withValues(alpha: 0.1),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.inventory_2_outlined,
              size: 40,
              color: AppTheme.primaryColor,
            ),
          ),
          const SizedBox(height: 16),
          const Text(
            'No items found',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w600,
              color: Colors.white,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Found something? Be the first to post!',
            style: TextStyle(
              fontSize: 14,
              color: AppTheme.textSecondary,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBottomNav() {
    return Container(
      decoration: BoxDecoration(
        color: AppTheme.surfaceColor,
        border: Border(
          top: BorderSide(
            color: Colors.white.withValues(alpha: 0.06),
          ),
        ),
      ),
      child: BottomNavigationBar(
        currentIndex: _currentNavIndex,
        onTap: _onNavTap,
        items: [
          BottomNavigationBarItem(
            icon: Icon(Icons.home_outlined),
            activeIcon: Icon(Icons.home),
            label: 'Home',
          ),
          BottomNavigationBarItem(
            icon: _unreadChatCount > 0 
              ? Badge(
                  label: Text(_unreadChatCount.toString()),
                  backgroundColor: AppTheme.primaryColor,
                  child: const Icon(Icons.chat_bubble_outline),
                )
              : const Icon(Icons.chat_bubble_outline),
            activeIcon: const Icon(Icons.chat_bubble),
            label: 'Chat',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.person_outline),
            activeIcon: Icon(Icons.person),
            label: 'Profile',
          ),
        ],
      ),
    );
  }
}
