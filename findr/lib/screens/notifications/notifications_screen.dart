import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:timeago/timeago.dart' as timeago;
import '../../config/theme.dart';
import '../../config/routes.dart';
import '../../models/claim_model.dart';
import '../../services/firestore_service.dart';

class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({super.key});

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  final _firestoreService = FirestoreService();
  final _userId = FirebaseAuth.instance.currentUser?.uid ?? '';

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Notifications'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: _buildNotificationsList(),
    );
  }

  Widget _buildNotificationsList() {
    return StreamBuilder<List<ClaimModel>>(
      stream: _firestoreService.getClaimsForUser(_userId),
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
                Icon(Icons.error_outline, color: AppTheme.errorColor, size: 48),
                const SizedBox(height: 12),
                Text(
                  'Could not load notifications',
                  style: TextStyle(color: AppTheme.textHint),
                ),
              ],
            ),
          );
        }

        final claims = snapshot.data ?? [];

        if (claims.isEmpty) {
          return _buildEmptyState();
        }

        return ListView.separated(
          padding: const EdgeInsets.all(16),
          itemCount: claims.length,
          separatorBuilder: (_, __) => const SizedBox(height: 8),
          itemBuilder: (context, index) {
            return _buildNotificationCard(claims[index]);
          },
        );
      },
    );
  }

  Widget _buildNotificationCard(ClaimModel claim) {
    final bool isMyItem = claim.claimantId != _userId;
    final IconData icon;
    final Color iconColor;
    final String title;
    final String subtitle;

    switch (claim.status) {
      case 'pending':
        if (isMyItem) {
          icon = Icons.notification_important_outlined;
          iconColor = AppTheme.warningColor;
          title = '${claim.claimantName} claimed your item';
          subtitle = 'Tap to review the claim';
        } else {
          icon = Icons.hourglass_top_rounded;
          iconColor = AppTheme.warningColor;
          title = 'Your claim is pending review';
          subtitle = 'Waiting for the finder to respond';
        }
        break;
      case 'approved':
        if (isMyItem) {
          icon = Icons.check_circle_outline;
          iconColor = AppTheme.successColor;
          title = 'You approved ${claim.claimantName}\'s claim';
          subtitle = 'Proceed to handover verification';
        } else {
          icon = Icons.celebration_outlined;
          iconColor = AppTheme.successColor;
          title = 'Your claim was approved!';
          subtitle = 'Tap to see your OTP for handover';
        }
        break;
      case 'rejected':
        icon = Icons.cancel_outlined;
        iconColor = AppTheme.errorColor;
        title = isMyItem
            ? 'You rejected ${claim.claimantName}\'s claim'
            : 'Your claim was rejected';
        subtitle = isMyItem
            ? 'The item is available again'
            : 'You can try claiming another item';
        break;
      case 'completed':
        icon = Icons.handshake_outlined;
        iconColor = AppTheme.primaryColor;
        title = 'Item successfully returned!';
        subtitle = isMyItem
            ? 'Handed over to ${claim.claimantName}'
            : 'You received your item back';
        break;
      default:
        icon = Icons.info_outline;
        iconColor = AppTheme.textHint;
        title = 'Claim update';
        subtitle = 'Status: ${claim.status}';
    }

    return GestureDetector(
      onTap: () {
        if (isMyItem && claim.status == 'pending') {
          Navigator.pushNamed(
            context,
            AppRoutes.claimReview,
            arguments: {'claimId': claim.claimId},
          );
        } else if (isMyItem && claim.status == 'approved') {
          Navigator.pushNamed(
            context,
            AppRoutes.handoverChecklist,
            arguments: {'claimId': claim.claimId},
          );
        } else if (!isMyItem && claim.status == 'approved') {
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
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppTheme.surfaceColor,
          borderRadius: BorderRadius.circular(AppTheme.cardRadius),
          border: Border.all(
            color: claim.status == 'pending'
                ? iconColor.withValues(alpha: 0.3)
                : Colors.white.withValues(alpha: 0.06),
          ),
        ),
        child: Row(
          children: [
            // Icon
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: iconColor.withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, color: iconColor, size: 22),
            ),
            const SizedBox(width: 14),
            // Text
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    subtitle,
                    style: TextStyle(
                      fontSize: 12,
                      color: AppTheme.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    timeago.format(claim.createdAt.toDate()),
                    style: TextStyle(
                      fontSize: 11,
                      color: AppTheme.textHint,
                    ),
                  ),
                ],
              ),
            ),
            // Arrow
            const Icon(Icons.chevron_right, color: AppTheme.textHint, size: 20),
          ],
        ),
      ),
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
              Icons.notifications_none_outlined,
              size: 40,
              color: AppTheme.primaryColor,
            ),
          ),
          const SizedBox(height: 16),
          const Text(
            'No notifications yet',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w600,
              color: Colors.white,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'You\'ll see claim updates and activity here',
            style: TextStyle(
              fontSize: 14,
              color: AppTheme.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}
