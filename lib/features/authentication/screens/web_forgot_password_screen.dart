import 'package:material_ui/material_ui.dart';

import '../../../core/constants/app_dimensions.dart';
import '../../../core/widgets/primary_button.dart';
import '../../../data/repositories/auth_repository.dart';
import '../widgets/auth_text_field.dart';
import '../widgets/web_auth_card.dart';

/// Where Firebase sends the browser once the reset is finished. Must be a
/// domain authorized in Firebase Authentication.
const String _continueUrl = 'https://rakna.work.gd/';

/// The admin sign-in route this page links back to.
const String _signInRoute = '/login';

/// Public forgot-password page at https://rakna.work.gd/#/forgot-password.
///
/// The email itself is sent by Firebase Auth through the custom SMTP sender
/// (admin@rakna.work.gd). [_continueUrl] is passed as the continue URL so the
/// browser comes back to rakna.work.gd once the reset is done.
class WebForgotPasswordScreen extends StatefulWidget {
  const WebForgotPasswordScreen({super.key, required this.authRepository});

  final AuthRepository authRepository;

  @override
  State<WebForgotPasswordScreen> createState() =>
      _WebForgotPasswordScreenState();
}

class _WebForgotPasswordScreenState extends State<WebForgotPasswordScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();

  bool _isLoading = false;
  String? _errorMessage;
  String? _sentTo;

  @override
  void dispose() {
    _emailController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_isLoading) return;
    if (!_formKey.currentState!.validate()) return;

    final email = _emailController.text.trim();
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      await widget.authRepository.sendPasswordReset(
        email: email,
        continueUrl: _continueUrl,
      );
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _sentTo = email;
      });
    } on AuthException catch (e) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _errorMessage = e.message;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _errorMessage = 'Could not send the reset link. Please try again.';
      });
    }
  }

  void _goToSignIn() {
    Navigator.of(context).pushReplacementNamed(_signInRoute);
  }

  @override
  Widget build(BuildContext context) {
    final sentTo = _sentTo;
    if (sentTo != null) {
      return WebAuthCard(
        title: 'Check your email',
        subtitle: 'Reset link sent',
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            AuthStateHeader(
              icon: Icons.mark_email_read_outlined,
              title: 'Reset link sent',
              message:
                  'We sent a password reset link to $sentTo. Open it and choose '
                  'a new password.',
            ),
            const SizedBox(height: 20),
            const AuthBanner(
              tone: AuthBannerTone.info,
              message: 'Emails from Rakna arrive from admin@rakna.work.gd. '
                  'Check the spam folder if it is not there in a minute.',
            ),
            const SizedBox(height: 24),
            PrimaryButton(label: 'Back to sign in', onPressed: _goToSignIn),
          ],
        ),
      );
    }

    return WebAuthCard(
      title: 'Forgot password',
      subtitle: 'We will email you a reset link',
      footer: AuthLinkRow(
        prompt: 'Remembered it?',
        actionLabel: 'Sign in',
        onAction: _goToSignIn,
        isEnabled: !_isLoading,
      ),
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            AuthTextField(
              controller: _emailController,
              keyboardType: TextInputType.emailAddress,
              textInputAction: TextInputAction.done,
              onFieldSubmitted: (_) => _submit(),
              label: 'Email address',
              hint: 'you@example.com',
              icon: Icons.email_outlined,
              validator: AuthTextField.validateEmail,
            ),
            if (_errorMessage != null) ...[
              const SizedBox(height: AppDimensions.spacingMd),
              AuthBanner(message: _errorMessage!),
            ],
            const SizedBox(height: AppDimensions.spacingLg),
            PrimaryButton(
              label: 'Send reset link',
              isLoading: _isLoading,
              onPressed: _submit,
            ),
          ],
        ),
      ),
    );
  }
}
