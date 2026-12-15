import 'package:material_ui/material_ui.dart';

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
  final VoidCallback onSuccess;
  final VoidCallback onSignInTap;

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmController = TextEditingController();
  bool _obscurePassword = true;
  bool _obscureConfirm = true;
  bool _isLoading = false;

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

    setState(() => _isLoading = true);
    try {
      await widget.authRepository.registerWithEmailAndPassword(
        name: _nameController.text.trim(),
        email: _emailController.text.trim(),
        password: _passwordController.text,
      );

      // The account exists at this point: a failed verification mail must not
      // turn a successful registration into an error. The verify screen offers
      // a resend.
      try {
        await widget.authRepository.sendVerificationEmail();
      } on AuthException {
        // Ignored on purpose.
      }

      if (!mounted) return;
      widget.onSuccess();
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
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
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
}
