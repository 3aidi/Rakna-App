import 'package:material_ui/material_ui.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_dimensions.dart';
import '../../../core/router/auth_web_router.dart';
import '../../../core/widgets/primary_button.dart';
import '../../../data/repositories/auth_repository.dart';
import '../widgets/auth_text_field.dart';
import '../widgets/web_auth_card.dart';

/// Public driver sign-up page at https://rakna.work.gd/#/signup.
///
/// Creates the Firebase Auth account, writes `users/{uid}`, sends the
/// verification email and signs the browser session out again, so the admin
/// dashboard keeps its admin-only rule.
class SignUpScreen extends StatefulWidget {
  const SignUpScreen({super.key, required this.authRepository});

  final AuthRepository authRepository;

  @override
  State<SignUpScreen> createState() => _SignUpScreenState();
}

class _SignUpScreenState extends State<SignUpScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmController = TextEditingController();

  bool _obscurePassword = true;
  bool _obscureConfirm = true;
  bool _isLoading = false;
  String? _errorMessage;
  String? _createdEmail;

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _confirmController.dispose();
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
      await widget.authRepository.registerWithEmailAndPassword(
        name: _nameController.text.trim(),
        email: email,
        password: _passwordController.text,
      );

      // The account already exists at this point: a failed verification mail
      // must not turn a successful sign-up into an error.
      try {
        await widget.authRepository.sendVerificationEmail(
          continueUrl: AuthWebLinks.home,
        );
      } on AuthException {
        // Ignored on purpose; the user can request a new link later.
      }

      try {
        await widget.authRepository.signOut();
      } on AuthException {
        // The account is created either way.
      }

      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _createdEmail = email;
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
        _errorMessage = 'Registration failed. Please try again.';
      });
    }
  }

  void _goToSignIn() {
    Navigator.of(context).pushReplacementNamed(AuthWebRouter.signInRoute);
  }

  @override
  Widget build(BuildContext context) {
    final createdEmail = _createdEmail;
    if (createdEmail != null) {
      return WebAuthCard(
        title: 'Check your email',
        subtitle: 'One more step',
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            AuthStateHeader(
              icon: Icons.mark_email_read_outlined,
              title: 'Account created',
              message:
                  'We sent a verification link to $createdEmail. Open it to confirm '
                  'your address, then sign in to start booking.',
            ),
            const SizedBox(height: 20),
            const AuthBanner(
              tone: AuthBannerTone.info,
              message: 'Emails from Rakna arrive from admin@rakna.work.gd.',
            ),
            const SizedBox(height: 24),
            PrimaryButton(label: 'Go to sign in', onPressed: _goToSignIn),
          ],
        ),
      );
    }

    return WebAuthCard(
      title: 'Create your account',
      subtitle: 'Sign up with your email to reserve parking',
      footer: AuthLinkRow(
        prompt: 'Already have an account?',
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
              controller: _nameController,
              textInputAction: TextInputAction.next,
              label: 'Full name',
              hint: 'Mahmoud Elaidi',
              icon: Icons.person_outline,
              validator: (value) {
                if ((value?.trim() ?? '').isEmpty) {
                  return 'Please enter your name';
                }
                if ((value?.trim() ?? '').length > 80) {
                  return 'Name must be 80 characters or fewer';
                }
                return null;
              },
            ),
            const SizedBox(height: AppDimensions.spacingMd),
            AuthTextField(
              controller: _emailController,
              keyboardType: TextInputType.emailAddress,
              textInputAction: TextInputAction.next,
              label: 'Email address',
              hint: 'you@example.com',
              icon: Icons.email_outlined,
              validator: AuthTextField.validateEmail,
            ),
            const SizedBox(height: AppDimensions.spacingMd),
            AuthTextField(
              controller: _passwordController,
              obscureText: _obscurePassword,
              textInputAction: TextInputAction.next,
              label: 'Password',
              hint: 'At least 6 characters',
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
              label: 'Confirm password',
              hint: 'Repeat your password',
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
            if (_errorMessage != null) ...[
              const SizedBox(height: AppDimensions.spacingMd),
              AuthBanner(message: _errorMessage!),
            ],
            const SizedBox(height: AppDimensions.spacingLg),
            PrimaryButton(
              label: 'Create account',
              isLoading: _isLoading,
              onPressed: _submit,
            ),
            const SizedBox(height: 12),
            const Text(
              'Driver accounts only. Admin accounts are added by hand in the '
              'Firebase console.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 12, color: AppColors.textHint),
            ),
          ],
        ),
      ),
    );
  }
}
