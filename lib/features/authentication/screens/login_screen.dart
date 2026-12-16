// Driver sign-in screen: email + password form. On success it hands
// control back to the router via onSuccess (which opens Home); it
// also links out to forgot-password and sign-up. Talks only to
// AuthRepository, never to Firebase directly.
import 'package:lucide_icons_flutter/lucide_icons_300.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/constants/app_dimensions.dart';
import '../../../core/constants/app_strings.dart';
import '../../../core/widgets/app_toast.dart';
import '../../../core/widgets/primary_button.dart';
import '../../../data/repositories/auth_repository.dart';
import '../widgets/auth_page_scaffold.dart';
import '../widgets/auth_text_field.dart';

/// What the driver sees: "Welcome Back", email and password fields
/// (with show/hide password), a Forgot Password link, the Sign In
/// button, and a Sign Up prompt at the bottom. Navigation is
/// callback-driven, so this screen knows no route names.
class LoginScreen extends StatefulWidget {
  const LoginScreen({
    super.key,
    required this.authRepository,
    required this.onSuccess,
    required this.onForgotPasswordTap,
    required this.onSignUpTap,
  });

  // Injected by DriverRouter, together with the navigation callbacks
  // below; this screen never navigates directly.
  final AuthRepository authRepository;
  final VoidCallback onSuccess;
  final VoidCallback onForgotPasswordTap;
  final VoidCallback onSignUpTap;

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _obscurePassword = true;
  bool _isLoading = false;

  /// Releases the text controllers with the screen.
  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  /// Validates the form, signs in through Firebase Auth, then calls
  /// onSuccess. AuthException messages (wrong password, unknown
  /// account) show as an error toast; the loading flag blocks
  /// double submits and disables the links while in flight.
  Future<void> _submit() async {
    if (_isLoading) return;
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isLoading = true);
    try {
      // Email is trimmed, the password is not: spaces can be part of
      // a password, so it is sent exactly as typed.
      await widget.authRepository.signIn(
        email: _emailController.text.trim(),
        password: _passwordController.text,
      );
      if (!mounted) return;
      widget.onSuccess();
    } on AuthException catch (e) {
      if (!mounted) return;
      showToast(context, e.message, ToastType.error);
    } catch (_) {
      if (!mounted) return;
      showToast(context, 'Sign in failed. Please try again.', ToastType.error);
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  /// Lays out the form inside AuthPageScaffold, which provides the
  /// header, bottom Sign Up prompt, and back-navigation lockout
  /// while sign-in is in flight.
  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final colors = Theme.of(context).colorScheme;
    return AuthPageScaffold(
      isLoading: _isLoading,
      showBackIfCanPop: true,
      title: 'Welcome Back',
      subtitle: 'Sign in to find and reserve your parking spot.',
      bottomPrompt: "Don't have an account? ",
      bottomActionLabel: 'Sign Up',
      onBottomAction: widget.onSignUpTap,
      body: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            AuthTextField(
              controller: _emailController,
              keyboardType: TextInputType.emailAddress,
              textInputAction: TextInputAction.next,
              label: 'Email Address',
              hint: 'driver@example.com',
              icon: LucideIcons300.mail,
              validator: AuthTextField.validateEmail,
            ),
            const SizedBox(height: AppDimensions.spacingMd),
            AuthTextField(
              controller: _passwordController,
              obscureText: _obscurePassword,
              textInputAction: TextInputAction.done,
              onFieldSubmitted: (_) => _submit(),
              label: 'Password',
              hint: 'Enter your password',
              icon: LucideIcons300.lock,
              onToggleObscure: () =>
                  setState(() => _obscurePassword = !_obscurePassword),
              validator: AuthTextField.validatePassword,
            ),
            const SizedBox(height: 8),
            Align(
              alignment: Alignment.centerRight,
              child: TextButton(
                onPressed: _isLoading ? null : widget.onForgotPasswordTap,
                style: TextButton.styleFrom(
                  padding: EdgeInsets.zero,
                  minimumSize: Size.zero,
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
                child: Text(
                  'Forgot Password?',
                  style: textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w600, letterSpacing: 0.1, color: colors.primary),
                ),
              ),
            ),
            const SizedBox(height: 24),
            PrimaryButton(
              label: AppStrings.signIn,
              isLoading: _isLoading,
              onPressed: _submit,
            ),
          ],
        ),
      ),
    );
  }
}
