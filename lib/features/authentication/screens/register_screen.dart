import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_dimensions.dart';
import '../../../core/constants/app_strings.dart';
import '../../../core/widgets/app_toast.dart';
import '../../../core/widgets/primary_button.dart';
import '../../../data/repositories/auth_repository.dart';
import '../widgets/auth_page_scaffold.dart';
import '../widgets/auth_text_field.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({
    super.key,
    required this.authRepository,
    required this.onSuccess,
    required this.onSignInTap,
  });

  final AuthRepository authRepository;

  /// Called once the account exists and the driver is done verifying, or
  /// chooses to continue without verifying.
  final VoidCallback onSuccess;
  final VoidCallback onSignInTap;

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  static const int _resendCooldownSeconds = 60;

  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmController = TextEditingController();
  bool _obscurePassword = true;
  bool _obscureConfirm = true;
  bool _isLoading = false;

  // Verification step, shown once the account has been created.
  bool _awaitingVerification = false;
  bool _isChecking = false;
  bool _isResending = false;
  int _secondsUntilResend = 0;
  Timer? _cooldownTimer;

  @override
  void dispose() {
    _cooldownTimer?.cancel();
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _confirmController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_isLoading) return;
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isLoading = true);
    try {
      await widget.authRepository.registerWithEmailAndPassword(
        name: _nameController.text.trim(),
        email: _emailController.text.trim(),
        password: _passwordController.text,
      );

      // The account exists at this point: a failed verification mail must not
      // turn a successful registration into an error. The next step offers a
      // resend.
      try {
        await widget.authRepository.sendVerificationEmail();
      } on AuthException {
        // Ignored on purpose.
      }

      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _awaitingVerification = true;
      });
    } on AuthException catch (e) {
      if (!mounted) return;
      showToast(context, e.message, ToastType.error);
    } catch (_) {
      if (!mounted) return;
      showToast(
        context,
        'Registration failed. Please try again.',
        ToastType.error,
      );
    } finally {
      if (mounted && !_awaitingVerification) {
        setState(() => _isLoading = false);
      }
    }
  }

  Future<void> _checkVerification() async {
    if (_isChecking) return;
    setState(() => _isChecking = true);
    try {
      final verified = await widget.authRepository.refreshEmailVerified();
      if (!mounted) return;
      setState(() => _isChecking = false);
      if (verified) {
        widget.onSuccess();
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

  Future<void> _resendVerificationEmail() async {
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
    if (_awaitingVerification) return _buildVerificationStep();

    return AuthPageScaffold(
      isLoading: _isLoading,
      title: 'Create Account',
      subtitle: 'Create an account to reserve your parking spot.',
      bottomPrompt: 'Already have an account? ',
      bottomActionLabel: AppStrings.signIn,
      onBottomAction: widget.onSignInTap,
      body: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            AuthTextField(
              controller: _nameController,
              textInputAction: TextInputAction.next,
              hint: 'Full name',
              icon: Icons.person_outline,
              validator: (value) {
                if ((value?.trim() ?? '').isEmpty) {
                  return 'Please enter your name';
                }
                return null;
              },
            ),
            const SizedBox(height: AppDimensions.spacingMd),
            AuthTextField(
              controller: _emailController,
              keyboardType: TextInputType.emailAddress,
              textInputAction: TextInputAction.next,
              hint: 'Email address',
              icon: Icons.email_outlined,
              validator: AuthTextField.validateEmail,
            ),
            const SizedBox(height: AppDimensions.spacingMd),
            AuthTextField(
              controller: _passwordController,
              obscureText: _obscurePassword,
              textInputAction: TextInputAction.next,
              hint: 'Password',
              icon: Icons.lock_outline,
              onToggleObscure: () =>
                  setState(() => _obscurePassword = !_obscurePassword),
              validator: AuthTextField.validatePassword,
            ),
            const SizedBox(height: AppDimensions.spacingMd),
            AuthTextField(
              controller: _confirmController,
              obscureText: _obscureConfirm,
              textInputAction: TextInputAction.done,
              onFieldSubmitted: (_) => _submit(),
              hint: 'Confirm password',
              icon: Icons.lock_outline,
              onToggleObscure: () =>
                  setState(() => _obscureConfirm = !_obscureConfirm),
              validator: (value) {
                if ((value ?? '').isEmpty) {
                  return 'Please confirm your password';
                }
                if (value != _passwordController.text) {
                  return 'Passwords do not match';
                }
                return null;
              },
            ),
            const SizedBox(height: AppDimensions.spacingLg),
            PrimaryButton(
              label: 'Create Account',
              isLoading: _isLoading,
              onPressed: _submit,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildVerificationStep() {
    final textTheme = Theme.of(context).textTheme;
    final email = widget.authRepository.currentUserEmail ??
        _emailController.text.trim();
    final canResend = _secondsUntilResend == 0 && !_isResending;

    return AuthPageScaffold(
      isLoading: _isChecking || _isResending,
      title: 'Verify your email',
      subtitle: email.isEmpty
          ? 'Confirm your address to reserve parking.'
          : 'We sent a verification link to $email.',
      bottomPrompt: 'Not now? ',
      bottomActionLabel: 'Continue without verifying',
      onBottomAction: widget.onSuccess,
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
                    '"I have verified".',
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
            onPressed: canResend ? _resendVerificationEmail : null,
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
