import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:material_ui/material_ui.dart';

import '../../../core/constants/app_dimensions.dart';
import '../../../core/widgets/primary_button.dart';
import '../../../data/repositories/auth_repository.dart';
import '../widgets/auth_text_field.dart';
import '../widgets/web_auth_card.dart';

/// Route this page links back to when the driver wants to sign in again.
const String _signInRoute = '/login';

/// Route of the page that sends a fresh reset email.
const String _forgotPasswordRoute = '/forgot-password';

/// The `mode` and `oobCode` query parameters Firebase appends to every email
/// action link.
class _ActionParams {
  const _ActionParams({this.mode, this.oobCode});

  final String? mode;
  final String? oobCode;

  static const _ActionParams empty = _ActionParams();

  bool get hasCode => (oobCode ?? '').trim().isNotEmpty;

  /// Reads the parameters from the current browser URL, for both the
  /// `/#/auth/action?mode=...` and `/auth/action?mode=...` URL styles.
  factory _ActionParams.fromCurrentUrl() {
    if (!kIsWeb) return empty;
    final uri = Uri.base;
    final fragment = uri.fragment;
    final query = fragment.contains('?')
        ? Uri.splitQueryString(fragment.substring(fragment.indexOf('?') + 1))
        : uri.queryParameters;
    return _ActionParams(mode: query['mode'], oobCode: query['oobCode']);
  }
}

/// Landing page for Firebase Auth email links:
/// https://rakna.work.gd/#/auth/action?mode=...&oobCode=...
///
/// Handles the three modes Firebase sends:
///  * resetPassword - checks the code, then collects the new password
///  * verifyEmail   - applies the code and confirms the address
///  * recoverEmail  - applies the code and undoes an email change
class AuthActionScreen extends StatefulWidget {
  const AuthActionScreen({super.key, required this.authRepository});

  final AuthRepository authRepository;

  @override
  State<AuthActionScreen> createState() => _AuthActionScreenState();
}

enum _ActionStage {
  loading,
  resetForm,
  passwordChanged,
  verified,
  recovered,
  noCode,
  failed,
}

class _AuthActionScreenState extends State<AuthActionScreen> {
  final _formKey = GlobalKey<FormState>();
  final _passwordController = TextEditingController();
  final _confirmController = TextEditingController();

  late final _ActionParams _params;
  _ActionStage _stage = _ActionStage.loading;
  String? _email;
  String? _errorMessage;
  bool _obscurePassword = true;
  bool _obscureConfirm = true;
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _params = _ActionParams.fromCurrentUrl();
    _resolveLink();
  }

  @override
  void dispose() {
    _passwordController.dispose();
    _confirmController.dispose();
    super.dispose();
  }

  Future<void> _resolveLink() async {
    if (!_params.hasCode) {
      setState(() => _stage = _ActionStage.noCode);
      return;
    }

    final code = _params.oobCode!.trim();
    final mode = (_params.mode ?? '').trim();

    try {
      if (mode == 'resetPassword') {
        final email = await widget.authRepository.verifyPasswordResetCode(code);
        if (!mounted) return;
        setState(() {
          _email = email;
          _stage = _ActionStage.resetForm;
        });
      } else if (mode == 'verifyEmail') {
        await widget.authRepository.applyActionCode(code);
        if (!mounted) return;
        setState(() => _stage = _ActionStage.verified);
      } else if (mode == 'recoverEmail') {
        await widget.authRepository.applyActionCode(code);
        if (!mounted) return;
        setState(() => _stage = _ActionStage.recovered);
      } else {
        if (!mounted) return;
        setState(() {
          _errorMessage =
              'This link is missing its action type. Open the link from your '
              'email again.';
          _stage = _ActionStage.failed;
        });
      }
    } on AuthException catch (e) {
      if (!mounted) return;
      setState(() {
        _errorMessage = e.message;
        _stage = _ActionStage.failed;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _errorMessage =
            'Something went wrong while opening this link. Request a new '
            'email and try again.';
        _stage = _ActionStage.failed;
      });
    }
  }

  Future<void> _savePassword() async {
    if (_isLoading) return;
    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      await widget.authRepository.confirmPasswordReset(
        code: _params.oobCode!.trim(),
        newPassword: _passwordController.text,
      );
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _stage = _ActionStage.passwordChanged;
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
        _errorMessage = 'Could not save the new password. Please try again.';
      });
    }
  }

  void _goToSignIn() {
    Navigator.of(context).pushReplacementNamed(_signInRoute);
  }

  void _goToForgotPassword() {
    Navigator.of(context).pushReplacementNamed(_forgotPasswordRoute);
  }

  @override
  Widget build(BuildContext context) {
    if (_stage == _ActionStage.loading) {
      return const WebAuthCard(
        title: 'Rakna',
        subtitle: 'Checking your link',
        child: Padding(
          padding: EdgeInsets.symmetric(vertical: 28),
          child: Center(child: CircularProgressIndicator()),
        ),
      );
    }

    if (_stage == _ActionStage.resetForm) {
      return _buildResetForm();
    }

    return _buildResult();
  }

  Widget _buildResetForm() {
    return WebAuthCard(
      title: 'Choose a new password',
      subtitle: _email ?? 'Password reset',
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
              controller: _passwordController,
              obscureText: _obscurePassword,
              textInputAction: TextInputAction.next,
              label: 'New password',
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
              onFieldSubmitted: (_) => _savePassword(),
              label: 'Confirm new password',
              hint: 'Repeat the new password',
              icon: Icons.lock_outline,
              onToggleObscure: () =>
                  setState(() => _obscureConfirm = !_obscureConfirm),
              validator: (value) {
                if ((value ?? '').isEmpty) {
                  return 'Please confirm your new password';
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
              label: 'Save new password',
              isLoading: _isLoading,
              onPressed: _savePassword,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildResult() {
    if (_stage == _ActionStage.passwordChanged) {
      return WebAuthCard(
        title: 'Password updated',
        subtitle: 'You are all set',
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            AuthStateHeader(
              icon: Icons.check_circle_outline_rounded,
              title: 'Password updated',
              message: _email == null
                  ? 'Your new password is saved. Sign in to continue.'
                  : 'The password for $_email is saved. Sign in to continue.',
            ),
            const SizedBox(height: 24),
            PrimaryButton(label: 'Sign in', onPressed: _goToSignIn),
          ],
        ),
      );
    }

    if (_stage == _ActionStage.verified) {
      return WebAuthCard(
        title: 'Email verified',
        subtitle: 'Thank you',
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const AuthStateHeader(
              icon: Icons.check_circle_outline_rounded,
              title: 'Email verified',
              message: 'Your email address is confirmed. Sign in to continue '
                  'with Rakna.',
            ),
            const SizedBox(height: 24),
            PrimaryButton(label: 'Sign in', onPressed: _goToSignIn),
          ],
        ),
      );
    }

    if (_stage == _ActionStage.recovered) {
      return WebAuthCard(
        title: 'Email restored',
        subtitle: 'Change cancelled',
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const AuthStateHeader(
              icon: Icons.sync,
              title: 'Email restored',
              message: 'The email change on your account was undone. Sign in '
                  'with your original address.',
            ),
            const SizedBox(height: 24),
            PrimaryButton(label: 'Sign in', onPressed: _goToSignIn),
          ],
        ),
      );
    }

    if (_stage == _ActionStage.noCode) {
      return WebAuthCard(
        title: 'Rakna',
        subtitle: 'Email link page',
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const AuthStateHeader(
              icon: Icons.error_outline_rounded,
              title: 'No link code found',
              message: 'This page opens the link in a Rakna email. Open the '
                  'link from your inbox, or request a new one below.',
              isSuccess: false,
            ),
            const SizedBox(height: 24),
            PrimaryButton(
              label: 'Request a reset link',
              onPressed: _goToForgotPassword,
            ),
            const SizedBox(height: 10),
            AuthLinkRow(
              prompt: 'Or',
              actionLabel: 'go to sign in',
              onAction: _goToSignIn,
            ),
          ],
        ),
      );
    }

    return WebAuthCard(
      title: 'Link problem',
      subtitle: 'Rakna',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AuthStateHeader(
            icon: Icons.error_outline_rounded,
            title: 'This link cannot be used',
            message: _errorMessage ??
                'The link is invalid or has expired. Request a new email and '
                    'try again.',
            isSuccess: false,
          ),
          const SizedBox(height: 24),
          PrimaryButton(
            label: 'Request a new link',
            onPressed: _goToForgotPassword,
          ),
          const SizedBox(height: 10),
          AuthLinkRow(
            prompt: 'Or',
            actionLabel: 'go to sign in',
            onAction: _goToSignIn,
          ),
        ],
      ),
    );
  }
}
