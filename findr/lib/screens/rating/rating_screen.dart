import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_rating_bar/flutter_rating_bar.dart';
import 'package:uuid/uuid.dart';
import '../../config/theme.dart';
import '../../config/routes.dart';
import '../../models/rating_model.dart';
import '../../services/firestore_service.dart';
import '../../widgets/loading_overlay.dart';

class RatingScreen extends StatefulWidget {
  final String itemId;
  final String ratedUserId;
  const RatingScreen({
    super.key,
    required this.itemId,
    required this.ratedUserId,
  });

  @override
  State<RatingScreen> createState() => _RatingScreenState();
}

class _RatingScreenState extends State<RatingScreen> {
  final _reviewController = TextEditingController();
  final _firestoreService = FirestoreService();
  double _rating = 5.0;
  bool _isSubmitting = false;
  bool _alreadyRated = false;

  @override
  void initState() {
    super.initState();
    _checkIfAlreadyRated();
  }

  Future<void> _checkIfAlreadyRated() async {
    final raterId = FirebaseAuth.instance.currentUser?.uid ?? '';
    final rated = await _firestoreService.hasUserRated(raterId, widget.itemId);
    if (mounted) setState(() => _alreadyRated = rated);
  }

  Future<void> _submitRating() async {
    if (_alreadyRated) return;
    setState(() => _isSubmitting = true);

    try {
      final rating = RatingModel(
        ratingId: const Uuid().v4(),
        raterId: FirebaseAuth.instance.currentUser!.uid,
        ratedId: widget.ratedUserId,
        itemId: widget.itemId,
        score: _rating,
        review: _reviewController.text.trim(),
      );

      await _firestoreService.createRating(rating);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Thank you for your rating!'),
            backgroundColor: AppTheme.successColor,
          ),
        );
        Navigator.pushNamedAndRemoveUntil(
            context, AppRoutes.home, (route) => false);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error: $e'),
            backgroundColor: AppTheme.errorColor,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  @override
  void dispose() {
    _reviewController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Rate Your Experience'),
      ),
      body: LoadingOverlay(
        isLoading: _isSubmitting,
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            children: [
              const SizedBox(height: 20),
              // Success icon
              Container(
                width: 80,
                height: 80,
                decoration: BoxDecoration(
                  color: AppTheme.successColor.withValues(alpha: 0.15),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.check_circle_outline,
                  size: 44,
                  color: AppTheme.successColor,
                ),
              ),
              const SizedBox(height: 20),
              const Text(
                'Item Returned Successfully!',
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w700,
                  color: Colors.white,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'How was your experience?',
                style: TextStyle(
                  fontSize: 15,
                  color: AppTheme.textSecondary,
                ),
              ),
              const SizedBox(height: 32),
              // Rating stars
              Container(
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  color: AppTheme.surfaceColor,
                  borderRadius:
                      BorderRadius.circular(AppTheme.cardRadius),
                ),
                child: Column(
                  children: [
                    RatingBar.builder(
                      initialRating: _rating,
                      minRating: 1,
                      direction: Axis.horizontal,
                      allowHalfRating: true,
                      itemCount: 5,
                      itemSize: 44,
                      unratedColor: AppTheme.surfaceVariant,
                      itemBuilder: (context, _) => const Icon(
                        Icons.star_rounded,
                        color: AppTheme.accentColor,
                      ),
                      onRatingUpdate: (rating) {
                        setState(() => _rating = rating);
                      },
                    ),
                    const SizedBox(height: 12),
                    Text(
                      _rating >= 4.5
                          ? 'Excellent!'
                          : _rating >= 3.5
                              ? 'Good'
                              : _rating >= 2.5
                                  ? 'Average'
                                  : 'Poor',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                        color: AppTheme.accentColor,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              // Review text
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: AppTheme.surfaceColor,
                  borderRadius:
                      BorderRadius.circular(AppTheme.cardRadius),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Write a review (optional)',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                        color: Colors.white,
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _reviewController,
                      maxLines: 3,
                      style: const TextStyle(color: Colors.white),
                      decoration: const InputDecoration(
                        hintText:
                            'Share your experience with the handover...',
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 32),
              // Submit
              SizedBox(
                width: double.infinity,
                height: 56,
                child: ElevatedButton(
                  onPressed: _alreadyRated || _isSubmitting ? null : _submitRating,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _alreadyRated
                        ? AppTheme.surfaceVariant
                        : AppTheme.accentColor,
                    foregroundColor: Colors.black,
                  ),
                  child: Text(
                    _alreadyRated ? 'Already Rated' : 'Submit Rating',
                    style: const TextStyle(
                        fontSize: 17, fontWeight: FontWeight.w600),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              TextButton(
                onPressed: () {
                  Navigator.pushNamedAndRemoveUntil(
                      context, AppRoutes.home, (route) => false);
                },
                child: const Text('Skip'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
