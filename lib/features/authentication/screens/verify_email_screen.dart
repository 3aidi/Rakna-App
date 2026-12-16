// Driver email-verification waiting screen: sends the Firebase
// verification link on arrival, counts down before a resend, and
// re-checks verification on demand. Shown after registration and
// again as the hard gate before booking (see VerifyEmailScreen).
import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_dimensions.dart';
import '../../../core/widgets/app_toast.dart';
import '../../../core/widgets/primary_button.dart';
import '../../../data/repositories/auth_repository.dart';
import '../widgets/auth_page_scaffold.dart';

/// Email verification waiting step for drivers.
///
/// Sends the Firebase verification email on arrival and lets the driver
/// resend it (60 second cooldown) or confirm verification. Shown after
/// registration (where the driver may continue unverified to browse) and
/// as a hard gate before booking: booking requires a verified email,
/// while sign-in and browsing are never blocked.
class VerifyEmailScreen extends StatefulWidget {
  const VerifyEmailScreen({
    super.key,
    required this.authRepository,
    required this.email,
    required this.onContinue,
    this.onVerified,
    this.showContinueWithoutVerifying = true,
  });

  final AuthRepository authRepository;
  final String email;
  final VoidCallback onContinue;

  /// Called when verification is confirmed. Defaults to [onContinue];
  /// the booking gate passes this to resume into booking, while
  /// [onContinue] there only goes back.
  final VoidCallback? onVerified;

  /// False when shown as the booking gate: no unverified way through,
  /// only verify or go back.
  final bool showContinueWithoutVerifying;

  @override
  State<VerifyEmailScreen> createState() => _VerifyEmailScreenState();
}

class _VerifyEmailScreenState extends State<VerifyEmailScreen> {
  // Resend lockout: matches Firebase's own rate limiting and stops
  // the driver from spamming verification emails by tapping resend.
  static const int _cooldownSeconds = 60;

  Timer? _cooldownTimer;
  int _cooldownRemaining = 0;
  bool _isSending = false;
  bool _isChecking = false;

  /// Sends the verification email immediately on arrival, so the
  /// driver does not have to tap anything to get the first link.
  @override
  void initState() {
    super.initState();
    _sendVerificationEmail();
  }

  /// Cancels the cooldown countdown timer with the screen.
  @override
  void dispose() {
    _cooldownTimer?.cancel();
    super.dispose();
  }

  /// Sends (or resends) the verification email, unless one is already
  /// sending or the 60-second cooldown is still running. A successful
  /// send starts the cooldown; failures show as an error toast.
  Future<void> _sendVerificationEmail() async {
    if (_isSending || _cooldownRemaining > 0) return;
    setState(() => _isSending = true);
    try {
      await widget.authRepository.sendEmailVerification();
      if (!mounted) return;
      _startCooldown();
    } on AuthException catch (e) {
      if (!mounted) return;
      showToast(context, e.message, ToastType.error);
    } catch (_) {
      if (!mounted) return;
      showToast(
        context,
        'Could not send the verification email. Please try again.',
        ToastType.error,
      );
    } finally {
      if (mounted) setState(() => _isSending = false);
    }
  }

  /// Runs the one-second countdown that disables the resend button
  /// and shows the remaining seconds in its label.
  void _startCooldown() {
    _cooldownTimer?.cancel();
    setState(() => _cooldownRemaining = _cooldownSeconds);
    _cooldownTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      setState(() {
        _cooldownRemaining--;
        if (_cooldownRemaining <= 0) {
          _cooldownRemaining = 0;
          timer.cancel();
        }
      });
    });
  }

  /// Reloads the Firebase user and reads emailVerified fresh from
  /// the server; the cached user object would still say unverified
  /// after the driver taps the link. If verified, calls onVerified
  /// (booking gate: resume booking) or onContinue (registration).
  Future<void> _checkVerified() async {
    if (_isChecking) return;
    setState(() => _isChecking = true);
    try {
      final verified =
          await widget.authRepository.reloadAndCheckEmailVerified();
      if (!mounted) return;
      if (verified) {
        (widget.onVerified ?? widget.onContinue)();
      } else {
        showToast(
          context,
          'Your email is not verified yet. Open the link in your '
          'inbox, then try again.',
          ToastType.info,
        );
      }
    } on AuthException catch (e) {
      if (!mounted) return;
      showToast(context, e.message, ToastType.error);
    } catch (_) {
      if (!mounted) return;
      showToast(
        context,
        'Could not check your verification. Please try again.',
        ToastType.error,
      );
    } finally {
      if (mounted) setState(() => _isChecking = false);
    }
  }

  /// What the driver sees: inbox instructions naming their email, an
  /// "I have verified" button, a resend button with countdown, and,
  /// after registration only, "Continue without verifying".
  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final colors = Theme.of(context).colorScheme;
    final email = widget.email.trim().isNotEmpty
        ? widget.email.trim()
        : (widget.authRepository.currentUserEmail ?? 'your email');

    return AuthPageScaffold(
      isLoading: _isSending || _isChecking,
      showBackIfCanPop: true,
      title: 'Verify your email',
      subtitle:
          'We sent a verification link to $email. Open it to verify '
          'your account.',
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Icon(
            Icons.mark_email_unread_outlined,
            color: AppColors.primary,
            size: 56,
          ),
          const SizedBox(height: AppDimensions.spacingMd),
          Text(
            'Check your inbox (and spam folder), tap the verification '
            'link, then come back here. Booking a spot requires a '
            'verified email.',
            textAlign: TextAlign.center,
            style: textTheme.bodyMedium?.copyWith(
              color: colors.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: AppDimensions.spacingLg),
          PrimaryButton(
            label: 'I have verified',
            isLoading: _isChecking,
            onPressed: _checkVerified,
          ),
          const SizedBox(height: AppDimensions.spacingMd),
          OutlinedButton(
            onPressed: (_isSending || _cooldownRemaining > 0)
                ? null
                : _sendVerificationEmail,
            child: Text(
              _isSending
                  ? 'Sending...'
                  : _cooldownRemaining > 0
                  ? 'Resend email in ${_cooldownRemaining}s'
                  : 'Resend email',
            ),
          ),
          if (widget.showContinueWithoutVerifying) ...[
            const SizedBox(height: 8),
            TextButton(
              onPressed: widget.onContinue,
              child: const Text('Continue without verifying'),
            ),
          ],
        ],
      ),
    );
  }
}
