// Admin forgot-password page (web): requests the Firebase reset
// email inside the admin card shell, then shows a "check your
// email" state. The new password is set on Firebase's hosted page
// opened from the email link; this app never collects it.
import 'package:material_ui/material_ui.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_dimensions.dart';
import '../../../core/widgets/primary_button.dart';
import '../../../data/repositories/auth_repository.dart';
import '../widgets/admin_auth_card.dart';
import '../widgets/auth_text_field.dart';

/// Forgot-password page for the Rakna Admin Web Dashboard.
///
/// Sends the Firebase password-reset email, then shows a
/// "check your email" state.
class AdminForgotPasswordScreen extends StatefulWidget {
  const AdminForgotPasswordScreen({
    super.key,
    required this.authRepository,
    required this.onBackToSignIn,
  });

  // Injected by AdminRouter, together with the back callback.
  final AuthRepository authRepository;
  final VoidCallback onBackToSignIn;

  @override
  State<AdminForgotPasswordScreen> createState() =>
      _AdminForgotPasswordScreenState();
}

class _AdminForgotPasswordScreenState extends State<AdminForgotPasswordScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();

  bool _isLoading = false;
  bool _sent = false;
  String? _errorMessage;

  /// Releases the email controller with the screen.
  @override
  void dispose() {
    _emailController.dispose();
    super.dispose();
  }

  /// Asks Firebase to email a password-reset link to the entered
  /// admin address, then flips to the confirmation state. Errors
  /// show in the inline banner inside the card.
  Future<void> _submit() async {
    if (_isLoading) return;
    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      await widget.authRepository.sendPasswordReset(
        email: _emailController.text.trim(),
      );
      if (!mounted) return;
      setState(() => _sent = true);
    } on AuthException catch (e) {
      if (!mounted) return;
      setState(() => _errorMessage = e.message);
    } catch (_) {
      if (!mounted) return;
      setState(
        () => _errorMessage =
            'Could not send reset link. Please try again.',
      );
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  /// Shows the confirmation state once the link is sent; otherwise
  /// the email form. Both sit inside AdminAuthCard, matching the
  /// admin login card.
  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final colors = Theme.of(context).colorScheme;

    // Success replaces the form entirely; back to sign-in is the
    // only action, the reset itself happens from the email link.
    if (_sent) {
      return AdminAuthCard(
        subtitle: 'Check your email',
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Icon(
              Icons.mark_email_read_outlined,
              color: AppColors.primary,
              size: 48,
            ),
            const SizedBox(height: AppDimensions.spacingMd),
            Text(
              'Check your email',
              textAlign: TextAlign.center,
              style: textTheme.titleLarge,
            ),
            const SizedBox(height: 8),
            Text(
              'We sent a password reset link to '
              '${_emailController.text.trim()}. Open it to choose a '
              'new password.',
              textAlign: TextAlign.center,
              style: textTheme.bodyMedium?.copyWith(
                color: colors.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: AppDimensions.spacingLg),
            PrimaryButton(
              label: 'Back to Sign In',
              onPressed: widget.onBackToSignIn,
            ),
          ],
        ),
      );
    }

    return AdminAuthCard(
      subtitle: 'Reset your admin password',
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Enter your admin email and we will send you a link '
              'to reset your password.',
              style: textTheme.bodyMedium?.copyWith(
                color: colors.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: AppDimensions.spacingMd),
            AuthTextField(
              controller: _emailController,
              keyboardType: TextInputType.emailAddress,
              textInputAction: TextInputAction.done,
              onFieldSubmitted: (_) => _submit(),
              hint: 'Admin email',
              icon: Icons.email_outlined,
              validator: AuthTextField.validateEmail,
            ),
            if (_errorMessage != null) ...[
              const SizedBox(height: AppDimensions.spacingMd),
              AdminAuthErrorBanner(message: _errorMessage!),
            ],
            const SizedBox(height: AppDimensions.spacingLg),
            PrimaryButton(
              label: 'Send Reset Link',
              isLoading: _isLoading,
              onPressed: _submit,
            ),
            const SizedBox(height: 8),
            TextButton(
              onPressed: _isLoading ? null : widget.onBackToSignIn,
              child: const Text('Back to Sign In'),
            ),
          ],
        ),
      ),
    );
  }
}
