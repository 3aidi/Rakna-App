import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_dimensions.dart';
import '../../../core/widgets/app_toast.dart';
import '../../../core/widgets/primary_button.dart';
import '../../../data/repositories/auth_repository.dart';
import '../widgets/auth_page_scaffold.dart';

/// Tells a driver to confirm their email address.
///
/// Shown right after registration and from the booking sheet when an
/// unverified driver tries to confirm a reservation. Signing in and browsing
/// the map stay open; only confirming a booking is gated.
class VerifyEmailScreen extends StatefulWidget {
  const VerifyEmailScreen({
    super.key,
    required this.authRepository,
    required this.onVerified,
    required this.onSkip,
  });

  final AuthRepository authRepository;

  /// Called once the address is confirmed. The caller decides where to go.
  final VoidCallback onVerified;

  /// Called when the driver chooses to continue without verifying.
  final VoidCallback onSkip;

  @override
  State<VerifyEmailScreen> createState() => _VerifyEmailScreenState();
}

class _VerifyEmailScreenState extends State<VerifyEmailScreen> {
  static const int _resendCooldownSeconds = 60;

  bool _isChecking = false;
  bool _isResending = false;
  int _secondsUntilResend = 0;
  Timer? _cooldownTimer;

  String get _email => widget.authRepository.currentUserEmail ?? '';

  @override
  void dispose() {
    _cooldownTimer?.cancel();
    super.dispose();
  }

  Future<void> _checkVerification() async {
    if (_isChecking) return;
    setState(() => _isChecking = true);
    try {
      final verified = await widget.authRepository.refreshEmailVerified();
      if (!mounted) return;
      setState(() => _isChecking = false);
      if (verified) {
        widget.onVerified();
        return;
      }
      showToast(
        context,
        'Not verified yet. Open the link in your inbox, then tap again.',
        ToastType.error,
      );
    } on AuthException catch (e) {
      if (!mounted) return;
      setState(() => _isChecking = false);
      showToast(context, e.message, ToastType.error);
    } catch (_) {
      if (!mounted) return;
      setState(() => _isChecking = false);
      showToast(
        context,
        'Could not check your email right now. Please try again.',
        ToastType.error,
      );
    }
  }

  Future<void> _resend() async {
    if (_isResending || _secondsUntilResend > 0) return;
    setState(() => _isResending = true);
    try {
      await widget.authRepository.sendVerificationEmail();
      if (!mounted) return;
      setState(() {
        _isResending = false;
        _secondsUntilResend = _resendCooldownSeconds;
      });
      _startCooldown();
      showToast(
        context,
        'Verification email sent. Check your inbox.',
        ToastType.success,
      );
    } on AuthException catch (e) {
      if (!mounted) return;
      setState(() => _isResending = false);
      showToast(context, e.message, ToastType.error);
    } catch (_) {
      if (!mounted) return;
      setState(() => _isResending = false);
      showToast(
        context,
        'Could not send the email right now. Please try again.',
        ToastType.error,
      );
    }
  }

  void _startCooldown() {
    _cooldownTimer?.cancel();
    _cooldownTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      setState(() {
        _secondsUntilResend--;
        if (_secondsUntilResend <= 0) {
          _secondsUntilResend = 0;
          timer.cancel();
        }
      });
    });
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final email = _email;
    final canResend = _secondsUntilResend == 0 && !_isResending;

    return AuthPageScaffold(
      isLoading: _isChecking || _isResending,
      title: 'Verify your email',
      subtitle: email.isEmpty
          ? 'Confirm your address to reserve parking.'
          : 'We sent a verification link to $email.',
      bottomPrompt: 'Not now? ',
      bottomActionLabel: 'Continue without verifying',
      onBottomAction: widget.onSkip,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: AppColors.primarySoft,
              borderRadius: BorderRadius.circular(AppDimensions.radiusMd),
              border: Border.all(color: AppColors.primaryTint),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(
                  Icons.mark_email_read_outlined,
                  size: 20,
                  color: AppColors.primary,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Open the link in that email, then come back and tap '
                    '"I have verified". You can still browse the map and pick '
                    'a parking area without it.',
                    style: textTheme.bodyMedium?.copyWith(
                      fontSize: 13.5,
                      height: 1.45,
                      color: AppColors.textBody,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppDimensions.spacingLg),
          PrimaryButton(
            label: 'I have verified',
            isLoading: _isChecking,
            onPressed: _checkVerification,
          ),
          const SizedBox(height: 8),
          TextButton(
            onPressed: canResend ? _resend : null,
            child: Text(
              _secondsUntilResend > 0
                  ? 'Resend email in ${_secondsUntilResend}s'
                  : 'Resend email',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: canResend ? AppColors.primary : AppColors.textHint,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
