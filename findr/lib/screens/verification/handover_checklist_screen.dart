import 'dart:async';
import 'package:flutter/material.dart';
import '../../config/theme.dart';
import '../../config/routes.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../../models/claim_model.dart';
import '../../services/firestore_service.dart';
import '../../widgets/loading_overlay.dart';

class HandoverChecklistScreen extends StatefulWidget {
  final String claimId;
  const HandoverChecklistScreen({super.key, required this.claimId});

  @override
  State<HandoverChecklistScreen> createState() =>
      _HandoverChecklistScreenState();
}

class _HandoverChecklistScreenState extends State<HandoverChecklistScreen> {
  final _firestoreService = FirestoreService();
  ClaimModel? _claim;
  bool _isLoading = true;
  bool _isProcessing = false;

  bool _otpChecked = false;
  bool _idCardChecked = false;
  bool _nameChecked = false;
  bool _faceChecked = false;

  Timer? _timer;
  int _remainingSeconds = 300;

  bool get _allChecked =>
      _otpChecked && _idCardChecked && _nameChecked && _faceChecked;

  @override
  void initState() {
    super.initState();
    _loadClaim();
    _startTimer();
  }

  Future<void> _loadClaim() async {
    final claim = await _firestoreService.getClaim(widget.claimId);
    setState(() {
      _claim = claim;
      _isLoading = false;
      if (claim?.expiresAt != null) {
        _remainingSeconds = claim!.expiresAt!
            .toDate()
            .difference(DateTime.now())
            .inSeconds
            .clamp(0, 300);
      }
    });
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

  Future<void> _confirmHandover() async {
    if (!_allChecked) return;

    setState(() => _isProcessing = true);
    try {
      await _firestoreService.confirmHandover(
        widget.claimId,
        _claim!.itemId,
      );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Handover confirmed! Item returned successfully.'),
            backgroundColor: AppTheme.successColor,
          ),
        );
        // Finder goes back to home. The claimant's OTP screen will auto-detect
        // the completion and show them the rating screen.
        Navigator.pushNamedAndRemoveUntil(
            context, AppRoutes.home, (route) => false);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e'), backgroundColor: AppTheme.errorColor),
        );
      }
    } finally {
      if (mounted) setState(() => _isProcessing = false);
    }
  }

  void _reportFraud() {
    Navigator.pushNamed(
      context,
      AppRoutes.fraudReport,
      arguments: {
        'claimId': widget.claimId,
        'itemId': _claim!.itemId,
      },
    );
  }

  @override
  void dispose() {
    _timer?.cancel();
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

    return Scaffold(
      appBar: AppBar(
        title: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.lock_outline, size: 20),
            const SizedBox(width: 8),
            const Text('Handover Verification'),
          ],
        ),
      ),
      body: LoadingOverlay(
        isLoading: _isProcessing,
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              // Header
              _buildHeader(),
              const SizedBox(height: 20),
              // OTP section
              _buildOtpSection(),
              const SizedBox(height: 20),
              // Checklist
              _buildChecklist(),
              const SizedBox(height: 20),
              // Warning
              _buildWarningBanner(),
              const SizedBox(height: 24),
              // Buttons
              _buildActionButtons(),
              const SizedBox(height: 24),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppTheme.surfaceColor,
        borderRadius: BorderRadius.circular(AppTheme.cardRadius),
        border: Border.all(
          color: AppTheme.primaryColor.withValues(alpha: 0.2),
        ),
      ),
      child: Column(
        children: [
          Container(
            width: 64,
            height: 64,
            decoration: BoxDecoration(
              color: AppTheme.primaryColor.withValues(alpha: 0.15),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.shield_outlined,
              size: 32,
              color: AppTheme.primaryColor,
            ),
          ),
          const SizedBox(height: 16),
          const Text(
            '🔐 Handover Verification Checklist',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w700,
              color: Colors.white,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 6),
          Text(
            'Complete ALL steps before handing over the item',
            style: TextStyle(
              fontSize: 14,
              color: AppTheme.textSecondary,
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  Widget _buildOtpSection() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppTheme.surfaceColor,
        borderRadius: BorderRadius.circular(AppTheme.cardRadius),
      ),
      child: Column(
        children: [
          const Text(
            'Expected OTP',
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w500,
              color: AppTheme.textSecondary,
            ),
          ),
          const SizedBox(height: 12),
          // OTP digits — use LayoutBuilder so all 6 fit on any screen width
          LayoutBuilder(
            builder: (context, constraints) {
              const int digitCount = 6;
              const double totalSpacing = (digitCount - 1) * 8; // 4px gap each side
              final double digitWidth =
                  ((constraints.maxWidth - totalSpacing) / digitCount)
                      .clamp(36.0, 52.0);
              final double digitHeight = digitWidth * 1.15;
              final double fontSize = (digitWidth * 0.48).clamp(18.0, 26.0);

              final digits =
                  ((_claim?.otp == null || _claim!.otp.isEmpty) ? '------' : _claim!.otp)
                      .split('');

              return Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: digits
                    .asMap()
                    .entries
                    .map((e) => Container(
                          margin: EdgeInsets.only(
                              left: e.key == 0 ? 0 : 4,
                              right: e.key == digits.length - 1 ? 0 : 4),
                          width: digitWidth,
                          height: digitHeight,
                          decoration: BoxDecoration(
                            color: AppTheme.primaryColor.withValues(alpha: 0.15),
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(
                              color: AppTheme.primaryColor.withValues(alpha: 0.3),
                            ),
                          ),
                          child: Center(
                            child: Text(
                              e.value,
                              style: TextStyle(
                                fontSize: fontSize,
                                fontWeight: FontWeight.w700,
                                color: Colors.white,
                              ),
                            ),
                          ),
                        ))
                    .toList(),
              );
            },
          ),
          const SizedBox(height: 12),
          // Timer
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.timer_outlined, size: 18, color: AppTheme.accentColor),
              const SizedBox(width: 4),
              Text(
                '$_formattedTime remaining',
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                  color: _remainingSeconds < 60
                      ? AppTheme.errorColor
                      : AppTheme.accentColor,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildChecklist() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.surfaceColor,
        borderRadius: BorderRadius.circular(AppTheme.cardRadius),
      ),
      child: Column(
        children: [
          _buildCheckItem(
            index: 1,
            title: 'OTP Code matches: ${(_claim?.otp == null || _claim!.otp.isEmpty) ? "------" : _claim!.otp}',
            checked: _otpChecked,
            onChanged: (v) => setState(() => _otpChecked = v ?? false),
          ),
          const Divider(color: AppTheme.surfaceVariant, height: 1),
          _buildCheckItem(
            index: 2,
            title: 'Ask claimant for Student ID Card',
            checked: _idCardChecked,
            onChanged: (v) => setState(() => _idCardChecked = v ?? false),
          ),
          const Divider(color: AppTheme.surfaceVariant, height: 1),
          _buildCheckItem(
            index: 3,
            title: 'Name on ID matches: ${_claim?.claimantName ?? "Unknown"}',
            checked: _nameChecked,
            onChanged: (v) => setState(() => _nameChecked = v ?? false),
          ),
          const Divider(color: AppTheme.surfaceVariant, height: 1),
          _buildCheckItem(
            index: 4,
            title: 'Face on ID matches the person',
            checked: _faceChecked,
            onChanged: (v) => setState(() => _faceChecked = v ?? false),
          ),
        ],
      ),
    );
  }

  Widget _buildCheckItem({
    required int index,
    required String title,
    required bool checked,
    required ValueChanged<bool?> onChanged,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: CheckboxListTile(
        value: checked,
        onChanged: onChanged,
        title: Text(
          '$index. $title',
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w500,
            color: checked ? AppTheme.successColor : Colors.white,
            decoration: checked ? TextDecoration.lineThrough : null,
          ),
        ),
        activeColor: AppTheme.successColor,
        checkColor: Colors.black,
        controlAffinity: ListTileControlAffinity.leading,
        contentPadding: EdgeInsets.zero,
        dense: true,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      ),
    );
  }

  Widget _buildWarningBanner() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.errorColor.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: AppTheme.errorColor.withValues(alpha: 0.3),
        ),
      ),
      child: Row(
        children: [
          const Icon(Icons.warning_amber_rounded,
              color: AppTheme.errorColor, size: 24),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              'If ANYTHING doesn\'t match: DO NOT hand over. Tap "Report".',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: AppTheme.errorColor,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildActionButtons() {
    return Column(
      children: [
        // Message button
        SizedBox(
          width: double.infinity,
          height: 52,
          child: OutlinedButton.icon(
            onPressed: () async {
              if (_claim == null) return;
              final currentUserId = FirebaseAuth.instance.currentUser?.uid;
              if (currentUserId == null) return;
              
              setState(() => _isProcessing = true);
              final chat = await _firestoreService.getOrCreateChat(
                _claim!.itemId, 
                [_claim!.claimantId, currentUserId]
              );
              if (mounted) {
                setState(() => _isProcessing = false);
                Navigator.pushNamed(context, AppRoutes.chat, arguments: {'chatId': chat.chatId});
              }
            },
            icon: const Icon(Icons.chat_bubble_outline),
            label: const Text(
              'Message Claimant',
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
        // Confirm Handover
        SizedBox(
          width: double.infinity,
          height: 56,
          child: ElevatedButton.icon(
            onPressed: _allChecked ? _confirmHandover : null,
            icon: const Icon(Icons.check_circle_outline),
            label: const Text(
              'Confirm Handover ✓',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
            ),
            style: ElevatedButton.styleFrom(
              backgroundColor: _allChecked ? AppTheme.primaryColor : AppTheme.surfaceVariant,
              foregroundColor: _allChecked ? Colors.white : AppTheme.textHint,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(AppTheme.buttonRadius),
              ),
            ),
          ),
        ),
        const SizedBox(height: 12),
        // Report Fraud
        SizedBox(
          width: double.infinity,
          height: 56,
          child: ElevatedButton.icon(
            onPressed: _reportFraud,
            icon: const Icon(Icons.report_outlined),
            label: const Text(
              'Report Fraud ⚠️',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
            ),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.errorColor,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(AppTheme.buttonRadius),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
