import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../../config/theme.dart';
import '../../config/routes.dart';
import '../../models/user_model.dart';
import '../../models/item_model.dart';
import '../../models/claim_model.dart';
import '../../services/firestore_service.dart';
import '../../services/auth_service.dart';
import 'edit_profile_screen.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final _firestoreService = FirestoreService();
  final _authService = AuthService();
  UserModel? _user;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadProfile();
  }

  Future<void> _loadProfile() async {
    final user = await _authService.getCurrentUserProfile();
    if (user != null) {
      // Sync rating from actual ratings collection
      final ratings =
          await _firestoreService.getRatingsForUser(user.userId);
      final actualCount = ratings.length;
      final actualAvg = actualCount > 0
          ? ratings.fold(0.0, (total, r) => total + r.score) / actualCount
          : 0.0;
      // Update user model with fresh rating data
      _user = user.copyWith(
        rating: actualAvg,
        totalRatings: actualCount,
      );
    }
    setState(() {
      _isLoading = false;
    });
  }

  Future<void> _signOut() async {
    await _authService.signOut();
    if (mounted) {
      Navigator.pushNamedAndRemoveUntil(
          context, AppRoutes.login, (route) => false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Scaffold(
        body: Center(
          child: CircularProgressIndicator(color: AppTheme.primaryColor),
        ),
      );
    }

    final userId = FirebaseAuth.instance.currentUser?.uid ?? '';

    return Scaffold(
      appBar: AppBar(
        title: const Text('Profile'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            // Avatar & Info
            _buildProfileHeader(),
            const SizedBox(height: 20),
            // Stats (tappable)
            _buildStatsCard(userId),
            const SizedBox(height: 32),
            // Edit profile
            SizedBox(
              width: double.infinity,
              height: 52,
              child: OutlinedButton.icon(
                onPressed: () async {
                  if (_user == null) return;
                  final result = await Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => EditProfileScreen(user: _user!),
                    ),
                  );
                  if (result == true) _loadProfile();
                },
                icon: const Icon(Icons.edit_outlined),
                label: const Text('Edit Profile'),
              ),
            ),
            const SizedBox(height: 12),
            // Sign out
            TextButton(
              onPressed: _signOut,
              child: Text(
                'Sign Out',
                style: TextStyle(
                  fontSize: 15,
                  color: AppTheme.textHint,
                ),
              ),
            ),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }

  Widget _buildProfileHeader() {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: AppTheme.surfaceColor,
        borderRadius: BorderRadius.circular(AppTheme.cardRadius),
      ),
      child: Column(
        children: [
          // Avatar
          CircleAvatar(
            radius: 48,
            backgroundColor: AppTheme.surfaceVariant,
            backgroundImage: _user?.photoUrl != null && _user!.photoUrl.isNotEmpty
                ? NetworkImage(_user!.photoUrl)
                : null,
            child: _user?.photoUrl == null || _user!.photoUrl.isEmpty
                ? const Icon(Icons.person, size: 48, color: AppTheme.textHint)
                : null,
          ),
          const SizedBox(height: 16),
          // Name
          Text(
            _user?.name ?? 'Unknown',
            style: const TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.w700,
              color: Colors.white,
            ),
          ),
          const SizedBox(height: 4),
          // Email
          Text(
            _user?.email ?? '',
            style: TextStyle(
              fontSize: 14,
              color: AppTheme.textSecondary,
            ),
          ),
          const SizedBox(height: 12),
          // Rating
          GestureDetector(
            onTap: () => _showRatingsSheet(_user?.userId ?? ''),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                ...List.generate(5, (i) {
                  final rating = _user?.rating ?? 0;
                  return Icon(
                    i < rating.floor()
                        ? Icons.star
                        : (i < rating ? Icons.star_half : Icons.star_border),
                    color: AppTheme.accentColor,
                    size: 22,
                  );
                }),
                const SizedBox(width: 8),
                Text(
                  '${(_user?.rating ?? 0).toStringAsFixed(1)} (${_user?.totalRatings ?? 0} ratings)',
                  style: TextStyle(
                    fontSize: 14,
                    color: AppTheme.accentColor,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(width: 4),
                Icon(Icons.chevron_right, color: AppTheme.accentColor, size: 18),
              ],
            ),
          ),
        ],
      ),
    );
  }

  void _showRatingsSheet(String userId) async {
    if (userId.isEmpty) return;
    final ratings = await _firestoreService.getRatingsForUser(userId);
    if (!mounted) return;

    showModalBottomSheet(
      context: context,
      backgroundColor: AppTheme.surfaceColor,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) {
        return DraggableScrollableSheet(
          initialChildSize: 0.5,
          maxChildSize: 0.85,
          minChildSize: 0.3,
          expand: false,
          builder: (context, scrollController) {
            return Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(
                    child: Container(
                      width: 40,
                      height: 4,
                      decoration: BoxDecoration(
                        color: AppTheme.textHint,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'Reviews (${ratings.length})',
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w700,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(height: 16),
                  if (ratings.isEmpty)
                    Expanded(
                      child: Center(
                        child: Text(
                          'No reviews yet',
                          style: TextStyle(
                              fontSize: 15, color: AppTheme.textHint),
                        ),
                      ),
                    )
                  else
                    Expanded(
                      child: ListView.separated(
                        controller: scrollController,
                        itemCount: ratings.length,
                        separatorBuilder: (_, __) =>
                            const SizedBox(height: 12),
                        itemBuilder: (context, index) {
                          final r = ratings[index];
                          return Container(
                            padding: const EdgeInsets.all(14),
                            decoration: BoxDecoration(
                              color: AppTheme.backgroundColor,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    ...List.generate(
                                      5,
                                      (i) => Icon(
                                        i < r.score.floor()
                                            ? Icons.star
                                            : (i < r.score
                                                ? Icons.star_half
                                                : Icons.star_border),
                                        color: AppTheme.accentColor,
                                        size: 18,
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    Text(
                                      r.score.toStringAsFixed(1),
                                      style: TextStyle(
                                        fontSize: 14,
                                        fontWeight: FontWeight.w600,
                                        color: AppTheme.accentColor,
                                      ),
                                    ),
                                  ],
                                ),
                                if (r.review.isNotEmpty) ...[
                                  const SizedBox(height: 8),
                                  Text(
                                    r.review,
                                    style: TextStyle(
                                      fontSize: 14,
                                      color: AppTheme.textSecondary,
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          );
                        },
                      ),
                    ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildStatsCard(String userId) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppTheme.surfaceColor,
        borderRadius: BorderRadius.circular(AppTheme.cardRadius),
      ),
      child: Row(
        children: [
          _buildStatItem('Items\nFound', Icons.search, AppTheme.primaryColor,
              () => _showFoundItemsSheet(userId)),
          _buildStatDivider(),
          _buildStatItem('Items\nClaimed', Icons.assignment_outlined,
              AppTheme.accentColor, () => _showClaimedItemsSheet(userId)),
          _buildStatDivider(),
          _buildStatItem('Items\nReturned', Icons.check_circle_outline,
              AppTheme.successColor, () => _showReturnedItemsSheet(userId)),
        ],
      ),
    );
  }

  Widget _buildStatItem(
      String label, IconData icon, Color color, VoidCallback onTap) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: Column(
          children: [
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Icon(icon, color: color, size: 24),
            ),
            const SizedBox(height: 8),
            Text(
              label,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 13,
                color: AppTheme.textSecondary,
                height: 1.3,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatDivider() {
    return Container(
      width: 1,
      height: 40,
      color: AppTheme.surfaceVariant,
    );
  }

  void _showFoundItemsSheet(String userId) {
    _showItemsBottomSheet(
      title: 'Items Found',
      itemsStream: _firestoreService.getItemsByFinder(userId),
      emptyMsg: 'You haven\'t posted any found items yet',
      icon: Icons.search,
      color: AppTheme.primaryColor,
    );
  }

  void _showClaimedItemsSheet(String userId) {
    _showClaimsBottomSheet(
      title: 'Items Claimed',
      claimsStream: _firestoreService.getClaimsByClaimant(userId),
      emptyMsg: 'You haven\'t claimed any items yet',
      icon: Icons.assignment_outlined,
      color: AppTheme.accentColor,
    );
  }

  void _showReturnedItemsSheet(String userId) {
    final stream = _firestoreService.getItemsByFinder(userId)
        .map((items) => items.where((i) => i.status == 'returned').toList());
    _showItemsBottomSheet(
      title: 'Items Returned',
      itemsStream: stream,
      emptyMsg: 'No items have been returned yet',
      icon: Icons.check_circle_outline,
      color: AppTheme.successColor,
    );
  }

  void _showItemsBottomSheet({
    required String title,
    required Stream<List<ItemModel>> itemsStream,
    required String emptyMsg,
    required IconData icon,
    required Color color,
  }) {
    showModalBottomSheet(
      context: context,
      backgroundColor: AppTheme.surfaceColor,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) {
        return DraggableScrollableSheet(
          initialChildSize: 0.55,
          maxChildSize: 0.85,
          minChildSize: 0.3,
          expand: false,
          builder: (context, scrollController) {
            return StreamBuilder<List<ItemModel>>(
              stream: itemsStream,
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator(color: AppTheme.primaryColor));
                }
                final items = snapshot.data ?? [];
                
                return Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Center(
                        child: Container(
                          width: 40, height: 4,
                          decoration: BoxDecoration(
                            color: AppTheme.textHint,
                            borderRadius: BorderRadius.circular(2),
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                      Row(
                        children: [
                          Icon(icon, color: color, size: 22),
                          const SizedBox(width: 10),
                          Text(
                            '$title (${items.length})',
                            style: const TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.w700,
                              color: Colors.white,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      if (items.isEmpty)
                        Expanded(
                          child: Center(
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(icon, size: 48,
                                    color: AppTheme.textHint),
                                const SizedBox(height: 12),
                                Text(emptyMsg,
                                    style: TextStyle(
                                        fontSize: 15,
                                        color: AppTheme.textHint)),
                              ],
                            ),
                          ),
                        )
                      else
                        Expanded(
                          child: ListView.separated(
                            controller: scrollController,
                            itemCount: items.length,
                            separatorBuilder: (_, __) =>
                                const SizedBox(height: 10),
                            itemBuilder: (context, index) {
                              final item = items[index];
                              final statusColor = item.status == 'returned'
                                  ? AppTheme.successColor
                                  : item.status == 'available'
                                      ? AppTheme.primaryColor
                                      : AppTheme.warningColor;
                              return GestureDetector(
                                onTap: () {
                                  Navigator.pop(context);
                                  Navigator.pushNamed(
                                    context,
                                    AppRoutes.itemDetail,
                                    arguments: {'itemId': item.itemId},
                                  );
                                },
                                child: Container(
                                  padding: const EdgeInsets.all(14),
                                  decoration: BoxDecoration(
                                    color: AppTheme.backgroundColor,
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: Row(
                                    children: [
                                      Container(
                                        width: 50, height: 50,
                                        decoration: BoxDecoration(
                                          color: statusColor
                                              .withValues(alpha: 0.12),
                                          borderRadius:
                                              BorderRadius.circular(10),
                                        ),
                                        child: item.photoUrl.isNotEmpty
                                            ? ClipRRect(
                                                borderRadius:
                                                    BorderRadius.circular(10),
                                                child: Image.network(
                                                  item.photoUrl,
                                                  fit: BoxFit.cover,
                                                  errorBuilder: (_, __, ___) =>
                                                      Icon(Icons.image,
                                                          color:
                                                              AppTheme.textHint),
                                                ),
                                              )
                                            : Icon(Icons.inventory_2_outlined,
                                                color: statusColor, size: 24),
                                      ),
                                      const SizedBox(width: 14),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              item.description,
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: const TextStyle(
                                                fontSize: 15,
                                                fontWeight: FontWeight.w600,
                                                color: Colors.white,
                                              ),
                                            ),
                                            const SizedBox(height: 4),
                                            Container(
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                      horizontal: 8,
                                                      vertical: 3),
                                              decoration: BoxDecoration(
                                                color: statusColor
                                                    .withValues(alpha: 0.15),
                                                borderRadius:
                                                    BorderRadius.circular(6),
                                              ),
                                              child: Text(
                                                item.status.toUpperCase(),
                                                style: TextStyle(
                                                  fontSize: 10,
                                                  fontWeight: FontWeight.w600,
                                                  color: statusColor,
                                                ),
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                      const Icon(Icons.chevron_right,
                                          color: AppTheme.textHint, size: 20),
                                    ],
                                  ),
                                ),
                              );
                            },
                          ),
                        ),
                    ],
                  ),
                );
              },
            );
          },
        );
      },
    );
  }

  void _showClaimsBottomSheet({
    required String title,
    required Stream<List<ClaimModel>> claimsStream,
    required String emptyMsg,
    required IconData icon,
    required Color color,
  }) {
    showModalBottomSheet(
      context: context,
      backgroundColor: AppTheme.surfaceColor,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) {
        return DraggableScrollableSheet(
          initialChildSize: 0.55,
          maxChildSize: 0.85,
          minChildSize: 0.3,
          expand: false,
          builder: (context, scrollController) {
            return StreamBuilder<List<ClaimModel>>(
              stream: claimsStream,
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator(color: AppTheme.primaryColor));
                }
                final claims = snapshot.data ?? [];

                return Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Center(
                        child: Container(
                          width: 40, height: 4,
                          decoration: BoxDecoration(
                            color: AppTheme.textHint,
                            borderRadius: BorderRadius.circular(2),
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                      Row(
                        children: [
                          Icon(icon, color: color, size: 22),
                          const SizedBox(width: 10),
                          Text(
                            '$title (${claims.length})',
                            style: const TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.w700,
                              color: Colors.white,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      if (claims.isEmpty)
                        Expanded(
                          child: Center(
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(icon, size: 48,
                                    color: AppTheme.textHint),
                                const SizedBox(height: 12),
                                Text(emptyMsg,
                                    style: TextStyle(
                                        fontSize: 15,
                                        color: AppTheme.textHint)),
                              ],
                            ),
                          ),
                        )
                      else
                        Expanded(
                          child: ListView.separated(
                            controller: scrollController,
                            itemCount: claims.length,
                            separatorBuilder: (_, __) =>
                                const SizedBox(height: 10),
                            itemBuilder: (context, index) {
                              final claim = claims[index];
                              final statusColor = claim.status == 'approved'
                                  ? AppTheme.successColor
                                  : claim.status == 'pending'
                                      ? AppTheme.warningColor
                                      : claim.status == 'completed'
                                          ? AppTheme.primaryColor
                                          : AppTheme.errorColor;
                              return GestureDetector(
                                onTap: () {
                                  Navigator.pop(context);
                                  if (claim.status == 'approved' || claim.status == 'pending') {
                                    Navigator.pushNamed(
                                      context,
                                      AppRoutes.otpScreen,
                                      arguments: {
                                        'claimId': claim.claimId,
                                        'isClaimant': true,
                                      },
                                    );
                                  } else {
                                    Navigator.pushNamed(
                                      context,
                                      AppRoutes.itemDetail,
                                      arguments: {'itemId': claim.itemId},
                                    );
                                  }
                                },
                                child: Container(
                                  padding: const EdgeInsets.all(14),
                                  decoration: BoxDecoration(
                                    color: AppTheme.backgroundColor,
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: Row(
                                    children: [
                                      Container(
                                        width: 50, height: 50,
                                        decoration: BoxDecoration(
                                          color: statusColor
                                              .withValues(alpha: 0.12),
                                          borderRadius:
                                              BorderRadius.circular(10),
                                        ),
                                        child: Icon(
                                            Icons
                                                .assignment_turned_in_outlined,
                                            color: statusColor,
                                            size: 24),
                                      ),
                                      const SizedBox(width: 14),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            FutureBuilder<ItemModel?>(
                                              future: _firestoreService.getItem(claim.itemId),
                                              builder: (context, itemSnap) {
                                                final desc = itemSnap.data?.description ?? 'Loading...';
                                                final cat = itemSnap.data?.category ?? '';
                                                return Column(
                                                  crossAxisAlignment: CrossAxisAlignment.start,
                                                  children: [
                                                    Text(
                                                      desc,
                                                      maxLines: 1,
                                                      overflow: TextOverflow.ellipsis,
                                                      style: const TextStyle(
                                                        fontSize: 15,
                                                        fontWeight: FontWeight.w600,
                                                        color: Colors.white,
                                                      ),
                                                    ),
                                                    if (cat.isNotEmpty) ...[
                                                      const SizedBox(height: 2),
                                                      Text(
                                                        cat,
                                                        style: TextStyle(
                                                          fontSize: 12,
                                                          color: AppTheme.textHint,
                                                        ),
                                                      ),
                                                    ],
                                                  ],
                                                );
                                              },
                                            ),
                                            const SizedBox(height: 4),
                                            Container(
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                      horizontal: 8,
                                                      vertical: 3),
                                              decoration: BoxDecoration(
                                                color: statusColor
                                                    .withValues(alpha: 0.15),
                                                borderRadius:
                                                    BorderRadius.circular(6),
                                              ),
                                              child: Text(
                                                claim.status.toUpperCase(),
                                                style: TextStyle(
                                                  fontSize: 10,
                                                  fontWeight: FontWeight.w600,
                                                  color: statusColor,
                                                ),
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                      const Icon(Icons.chevron_right,
                                          color: AppTheme.textHint, size: 20),
                                    ],
                                  ),
                                ),
                              );
                            },
                          ),
                        ),
                    ],
                  ),
                );
              },
            );
          },
        );
      },
    );
  }


  Widget _buildItemSection(String title, String userId, bool asFinder) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: const TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w600,
            color: Colors.white,
          ),
        ),
        const SizedBox(height: 12),
        SizedBox(
          height: 120,
          child: StreamBuilder<List<ItemModel>>(
            stream: _firestoreService.getItemsByFinder(userId),
            builder: (context, snapshot) {
              final items = snapshot.data ?? [];

              if (items.isEmpty) {
                return Center(
                  child: Text(
                    'No items yet',
                    style: TextStyle(
                        fontSize: 14, color: AppTheme.textHint),
                  ),
                );
              }

              return ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: items.length,
                separatorBuilder: (_, __) => const SizedBox(width: 12),
                itemBuilder: (context, index) {
                  return _buildMiniItemCard(items[index]);
                },
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildClaimedSection(String userId) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'My Claims',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w600,
            color: Colors.white,
          ),
        ),
        const SizedBox(height: 12),
        SizedBox(
          height: 120,
          child: StreamBuilder<List<ClaimModel>>(
            stream: _firestoreService.getClaimsByClaimant(userId),
            builder: (context, snapshot) {
              final claims = snapshot.data ?? [];

              if (claims.isEmpty) {
                return Center(
                  child: Text(
                    'No claims made yet',
                    style: TextStyle(
                        fontSize: 14, color: AppTheme.textHint),
                  ),
                );
              }

              return ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: claims.length,
                separatorBuilder: (_, __) => const SizedBox(width: 12),
                itemBuilder: (context, index) {
                  return _buildMiniClaimCard(claims[index]);
                },
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildMiniClaimCard(ClaimModel claim) {
    final statusColor = claim.status == 'approved'
        ? AppTheme.successColor
        : claim.status == 'pending'
            ? AppTheme.warningColor
            : AppTheme.errorColor;

    return GestureDetector(
      onTap: () {
        if (claim.status == 'approved') {
          Navigator.pushNamed(
            context,
            AppRoutes.otpScreen,
            arguments: {'claimId': claim.claimId, 'isClaimant': true},
          );
        } else {
          Navigator.pushNamed(
            context,
            AppRoutes.itemDetail,
            arguments: {'itemId': claim.itemId},
          );
        }
      },
      child: Container(
        width: 140,
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: AppTheme.surfaceColor,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Colors.white.withValues(alpha: 0.06)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              height: 50,
              width: double.infinity,
              decoration: BoxDecoration(
                color: AppTheme.surfaceVariant,
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Icon(Icons.assignment_turned_in_outlined,
                  color: AppTheme.textHint, size: 24),
            ),
            const SizedBox(height: 8),
            Text(
              'Claim ID: ${claim.claimId.substring(0, 6)}',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w500,
                color: Colors.white,
              ),
            ),
            const SizedBox(height: 4),
            Container(
              padding:
                  const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              decoration: BoxDecoration(
                color: statusColor.withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(4),
              ),
              child: Text(
                claim.status.toUpperCase(),
                style: TextStyle(
                  fontSize: 9,
                  fontWeight: FontWeight.w600,
                  color: statusColor,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMiniItemCard(ItemModel item) {
    final statusColor = item.status == 'returned'
        ? AppTheme.successColor
        : item.status == 'available'
            ? AppTheme.primaryColor
            : AppTheme.warningColor;

    return GestureDetector(
      onTap: () {
        Navigator.pushNamed(
          context,
          AppRoutes.itemDetail,
          arguments: {'itemId': item.itemId},
        );
      },
      child: Container(
        width: 140,
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: AppTheme.surfaceColor,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Colors.white.withValues(alpha: 0.06)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              height: 50,
              width: double.infinity,
              decoration: BoxDecoration(
                color: AppTheme.surfaceVariant,
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Icon(Icons.image_outlined,
                  color: AppTheme.textHint, size: 24),
            ),
            const SizedBox(height: 8),
            Text(
              item.description,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w500,
                color: Colors.white,
              ),
            ),
            const SizedBox(height: 4),
            Container(
              padding:
                  const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              decoration: BoxDecoration(
                color: statusColor.withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(4),
              ),
              child: Text(
                item.status.toUpperCase(),
                style: TextStyle(
                  fontSize: 9,
                  fontWeight: FontWeight.w600,
                  color: statusColor,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
