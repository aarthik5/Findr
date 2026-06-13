import 'dart:async';
import 'package:flutter/material.dart';
import 'package:pin_code_fields/pin_code_fields.dart';
import '../../config/theme.dart';
import '../../config/routes.dart';
import '../../models/claim_model.dart';
import '../../services/firestore_service.dart';

class OtpScreen extends StatefulWidget {
  final String claimId;
  final bool isClaimant;
  const OtpScreen({
    super.key,
    required this.claimId,
    this.isClaimant = true,
  });

  @override
  State<OtpScreen> createState() => _OtpScreenState();
}

class _OtpScreenState extends State<OtpScreen> {
  final _firestoreService = FirestoreService();
  ClaimModel? _claim;
  bool _isLoading = true;
  Timer? _timer;
  Timer? _pollTimer;
  int _remainingSeconds = 300; // 5 minutes
  bool _handoverCompleted = false;
  String? _finderId;

  @override
  void initState() {
    super.initState();
    _loadClaim();
    _startTimer();
    // Poll every 3 seconds to check if claim status changed to completed
    _pollTimer = Timer.periodic(const Duration(seconds: 3), (_) {
      _checkClaimStatus();
    });
  }

  Future<void> _loadClaim() async {
    final claim = await _firestoreService.getClaim(widget.claimId);
    if (!mounted) return;
    // Fetch the item to get the finder's ID
    if (claim != null) {
      final item = await _firestoreService.getItem(claim.itemId);
      _finderId = item?.finderId;
    }
    if (!mounted) return;
    setState(() {
      _claim = claim;
      _isLoading = false;
      if (claim?.status == 'completed') {
        _handoverCompleted = true;
      }
      if (claim?.expiresAt != null) {
        _remainingSeconds = claim!.expiresAt!
            .toDate()
            .difference(DateTime.now())
            .inSeconds
            .clamp(0, 300);
      }
    });
  }

  Future<void> _checkClaimStatus() async {
    if (_handoverCompleted) return;
    final claim = await _firestoreService.getClaim(widget.claimId);
    if (!mounted) return;
    
    if (claim?.status == 'fraud_reported') {
      _pollTimer?.cancel();
      _timer?.cancel();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Your claim has been reported as fraudulent by the finder.'),
          backgroundColor: AppTheme.errorColor,
          duration: Duration(seconds: 5),
        ),
      );
      Navigator.pushNamedAndRemoveUntil(context, AppRoutes.home, (route) => false);
      return;
    }

    if (claim?.status == 'completed') {
      _pollTimer?.cancel();
      _timer?.cancel();
      setState(() {
        _claim = claim;
        _handoverCompleted = true;
      });
    }
  }

  void _startTimer() {
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (_remainingSeconds > 0) {
        setState(() => _remainingSeconds--);
      } else {
        timer.cancel();
      }
    });
  }

  String get _formattedTime {
    final minutes = _remainingSeconds ~/ 60;
    final seconds = _remainingSeconds % 60;
    return '${minutes.toString().padLeft(2, '0')}:${seconds.toString().padLeft(2, '0')}';
  }

  @override
  void dispose() {
    _timer?.cancel();
    _pollTimer?.cancel();
    super.dispose();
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

    // Show success screen when handover is completed
    if (_handoverCompleted) {
      return _buildCompletedScreen();
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('OTP Verification'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            const SizedBox(height: 20),
            // Lock icon
            Container(
              width: 80,
              height: 80,
              decoration: BoxDecoration(
                color: AppTheme.primaryColor.withValues(alpha: 0.15),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.lock_outlined,
                size: 40,
                color: AppTheme.primaryColor,
              ),
            ),
            const SizedBox(height: 24),
            // Title
            if (_claim?.status == 'pending') ...[
              const Text(
                'Claim Pending',
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w600,
                  color: Colors.white,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Waiting for the finder to approve your claim.\nMessage them to coordinate!',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 14,
                  color: AppTheme.textSecondary,
                ),
              ),
            ] else ...[
              Text(
                widget.isClaimant
                    ? 'Your Verification OTP'
                    : 'Expected OTP Code',
                style: const TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w600,
                  color: Colors.white,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                widget.isClaimant
                    ? 'Show this OTP to the finder and present your Student ID Card'
                    : 'Ask the claimant to show this code',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 14,
                  color: AppTheme.textSecondary,
                ),
              ),
              const SizedBox(height: 32),
              // OTP display
              PinCodeTextField(
                appContext: context,
                length: 6,
                readOnly: true,
                controller: TextEditingController(text: (_claim?.otp == null || _claim!.otp.isEmpty) ? '------' : _claim!.otp),
                pinTheme: PinTheme(
                  shape: PinCodeFieldShape.box,
                  borderRadius: BorderRadius.circular(12),
                  fieldHeight: 60,
                  fieldWidth: 48,
                  activeFillColor: AppTheme.primaryColor.withValues(alpha: 0.2),
                  inactiveFillColor: AppTheme.surfaceColor,
                  selectedFillColor: AppTheme.primaryColor.withValues(alpha: 0.1),
                  activeColor: AppTheme.primaryColor,
                  inactiveColor: AppTheme.surfaceVariant,
                  selectedColor: AppTheme.primaryColor,
                ),
                textStyle: const TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.w700,
                  color: Colors.white,
                ),
                enableActiveFill: true,
                onChanged: (_) {},
              ),
              const SizedBox(height: 16),
              // Timer
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.timer_outlined,
                      size: 20, color: AppTheme.accentColor),
                  const SizedBox(width: 6),
                  Text(
                    '$_formattedTime remaining',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      color: _remainingSeconds < 60
                          ? AppTheme.errorColor
                          : AppTheme.accentColor,
                    ),
                  ),
                ],
              ),
            ],
            const SizedBox(height: 32),
            // Message button
            SizedBox(
              width: double.infinity,
              height: 52,
              child: OutlinedButton.icon(
                onPressed: () async {
                  if (_claim == null || _finderId == null) return;
                  final chat = await _firestoreService.getOrCreateChat(
                      _claim!.itemId, [_claim!.claimantId, _finderId!]);
                  if (mounted) {
                    Navigator.pushNamed(context, AppRoutes.chat, arguments: {'chatId': chat.chatId});
                  }
                },
                icon: const Icon(Icons.chat_bubble_outline),
                label: const Text(
                  'Message Finder',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                ),
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppTheme.accentColor,
                  side: BorderSide(color: AppTheme.accentColor.withValues(alpha: 0.3)),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(AppTheme.buttonRadius),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 16),
            // Warning banner for claimant
            if (widget.isClaimant)
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppTheme.warningColor.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: AppTheme.warningColor.withValues(alpha: 0.3),
                  ),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.badge_outlined,
                        color: AppTheme.warningColor, size: 24),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        'Have your physical Student ID Card ready for verification',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w500,
                          color: AppTheme.warningColor,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildCompletedScreen() {
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              // Success icon
              Container(
                width: 100,
                height: 100,
                decoration: BoxDecoration(
                  color: AppTheme.successColor.withValues(alpha: 0.15),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.check_circle_outline,
                  size: 56,
                  color: AppTheme.successColor,
                ),
              ),
              const SizedBox(height: 24),
              const Text(
                'Item Claimed Successfully!',
                style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.w700,
                  color: Colors.white,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 12),
              Text(
                'The item has been handed over to you. You can now rate the finder for their help!',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 15,
                  color: AppTheme.textSecondary,
                ),
              ),
              const SizedBox(height: 40),
              // Rate the finder button
              SizedBox(
                width: double.infinity,
                height: 56,
                child: ElevatedButton.icon(
                  onPressed: () {
                    // Navigate to rating screen - claimant rates the finder
                    Navigator.pushReplacementNamed(
                      context,
                      AppRoutes.rating,
                      arguments: {
                        'itemId': _claim!.itemId,
                        'ratedUserId': _finderId ?? '',
                      },
                    );
                  },
                  icon: const Icon(Icons.star_rounded),
                  label: const Text(
                    'Rate the Finder',
                    style:
                        TextStyle(fontSize: 17, fontWeight: FontWeight.w600),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppTheme.accentColor,
                    foregroundColor: Colors.black,
                  ),
                ),
              ),
              const SizedBox(height: 12),
              TextButton(
                onPressed: () {
                  Navigator.pushNamedAndRemoveUntil(
                      context, AppRoutes.home, (route) => false);
                },
                child: const Text('Go to Home'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
