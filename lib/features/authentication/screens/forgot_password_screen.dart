// Driver forgot-password screen: one email field and a Send Reset
// Link button, then a "check your email" confirmation state. The
// password itself is changed on Firebase's hosted page opened from
// the email link; the app never collects the new password.
import 'package:material_ui/material_ui.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_dimensions.dart';
import '../../../core/constants/app_strings.dart';
import '../../../core/widgets/app_toast.dart';
import '../../../core/widgets/primary_button.dart';
import '../../../data/repositories/auth_repository.dart';
import '../widgets/auth_page_scaffold.dart';
import '../widgets/auth_text_field.dart';

/// What the driver sees: "Forgot Password" with an email field, or,
/// after sending, a confirmation naming the address the reset link
/// went to, with a Back to Sign In button as the only exit.
class ForgotPasswordScreen extends StatefulWidget {
  const ForgotPasswordScreen({
    super.key,
    required this.authRepository,
    required this.onBackToSignIn,
  });

  // Injected by DriverRouter, together with the back callback.
  final AuthRepository authRepository;
  final VoidCallback onBackToSignIn;

  @override
  State<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends State<ForgotPasswordScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  bool _isLoading = false;
  bool _sent = false;

  /// Releases the email controller with the screen.
  @override
  void dispose() {
    _emailController.dispose();
    super.dispose();
  }

  /// Asks Firebase to email a password-reset link to the entered
  /// address, then flips to the confirmation state. Errors (for
  /// example an unknown account) show as an error toast instead.
  Future<void> _submit() async {
    if (_isLoading) return;
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isLoading = true);
    try {
      await widget.authRepository.sendPasswordReset(
        email: _emailController.text.trim(),
      );
      if (!mounted) return;
      setState(() => _sent = true);
    } on AuthException catch (e) {
      if (!mounted) return;
      showToast(context, e.message, ToastType.error);
    } catch (_) {
      if (!mounted) return;
      showToast(
        context,
        'Could not send reset link. Please try again.',
        ToastType.error,
      );
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  /// Shows the confirmation state once the link is sent; otherwise
  /// the email form. Both sit inside AuthPageScaffold.
  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final colors = Theme.of(context).colorScheme;
    // Success replaces the form entirely; there is no resend here,
    // going back to sign-in is the only action offered.
    if (_sent) {
      return AuthPageScaffold(
        isLoading: _isLoading,
        body: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const SizedBox(height: 48),
            Container(
              width: 72,
              height: 72,
              decoration: const BoxDecoration(
                color: AppColors.primarySoft,
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.mark_email_read_outlined,
                color: AppColors.primary,
                size: 36,
              ),
            ),
            const SizedBox(height: AppDimensions.spacingLg),
            Text(
              'Check your email',
              textAlign: TextAlign.center,
              style: textTheme.displaySmall?.copyWith(color: Colors.black),
            ),
            const SizedBox(height: 8),
            Text(
              'We sent a password reset link to ${_emailController.text.trim()}.',
              textAlign: TextAlign.center,
              style: textTheme.bodyMedium?.copyWith(fontSize: 15, color: colors.onSurfaceVariant),
            ),
            const SizedBox(height: 32),
            PrimaryButton(
              label: 'Back to Sign In',
              onPressed: widget.onBackToSignIn,
            ),
            const SizedBox(height: AppDimensions.spacingLg),
          ],
        ),
      );
    }

    return AuthPageScaffold(
      isLoading: _isLoading,
      title: 'Forgot Password',
      subtitle:
          'Enter your email and we will send you a link to reset your password.',
      bottomPrompt: 'Remember your password? ',
      bottomActionLabel: AppStrings.signIn,
      onBottomAction: widget.onBackToSignIn,
      body: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            AuthTextField(
              controller: _emailController,
              keyboardType: TextInputType.emailAddress,
              textInputAction: TextInputAction.done,
              onFieldSubmitted: (_) => _submit(),
              hint: 'Email address',
              icon: Icons.email_outlined,
              validator: AuthTextField.validateEmail,
            ),
            const SizedBox(height: AppDimensions.spacingLg),
            PrimaryButton(
              label: 'Send Reset Link',
              isLoading: _isLoading,
              onPressed: _submit,
            ),
          ],
        ),
      ),
    );
  }
}
