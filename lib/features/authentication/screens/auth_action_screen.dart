import 'package:material_ui/material_ui.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_dimensions.dart';
import '../../../core/widgets/primary_button.dart';
import '../../../data/repositories/auth_repository.dart';
import '../widgets/admin_auth_card.dart';
import '../widgets/auth_text_field.dart';

enum _ActionState { loading, resetForm, success, error }

/// Landing page for Firebase email action links
/// (`/#/auth/action?mode=...&oobCode=...`).
///
/// Handles password reset, email verification, and email recovery.
/// Works when the code is appended to the URL by hand, since the
/// project's Firebase action URL cannot currently be customized.
class AuthActionScreen extends StatefulWidget {
  const AuthActionScreen({
    super.key,
    required this.authRepository,
    required this.mode,
    required this.oobCode,
    required this.onBackToSignIn,
  });

  final AuthRepository authRepository;
  final String? mode;
  final String? oobCode;
  final VoidCallback onBackToSignIn;

  @override
  State<AuthActionScreen> createState() => _AuthActionScreenState();
}

class _AuthActionScreenState extends State<AuthActionScreen> {
  final _formKey = GlobalKey<FormState>();
  final _passwordController = TextEditingController();
  final _confirmController = TextEditingController();

  _ActionState _state = _ActionState.loading;
  String _title = 'Checking your link';
  String _message = 'Please wait a moment.';
  String? _email;
  String? _errorMessage;
  bool _isSaving = false;
  bool _obscurePassword = true;
  bool _obscureConfirm = true;

  @override
  void initState() {
    super.initState();
    _handleAction();
  }

  @override
  void dispose() {
    _passwordController.dispose();
    _confirmController.dispose();
    super.dispose();
  }

  Future<void> _handleAction() async {
    final code = widget.oobCode?.trim() ?? '';
    if (code.isEmpty) {
      _showError(
        'Missing link code',
        'This link does not contain a code. Please use the full link '
            'from your email, or request a new one.',
      );
      return;
    }

    try {
      switch (widget.mode) {
        case 'resetPassword':
          final email =
              await widget.authRepository.verifyPasswordResetCode(code);
          if (!mounted) return;
          setState(() {
            _state = _ActionState.resetForm;
            _email = email;
            _title = 'Choose a new password';
            _message = 'Set a new password for $email.';
          });
        case 'verifyEmail':
          final info = await widget.authRepository.checkActionCode(code);
          if (info.operation != 'verifyEmail') {
            _showError(
              'Invalid link',
              'This link is not an email verification link. '
                  'Please request a new one.',
            );
            return;
          }
          await widget.authRepository.applyActionCode(code);
          if (!mounted) return;
          _showSuccess(
            'Email verified',
            info.email == null
                ? 'Your email address has been verified.'
                : '${info.email} has been verified. You can now sign in.',
          );
        case 'recoverEmail':
          final info = await widget.authRepository.checkActionCode(code);
          if (info.operation != 'recoverEmail') {
            _showError(
              'Invalid link',
              'This link is not an email recovery link. '
                  'Please request a new one.',
            );
            return;
          }
          await widget.authRepository.applyActionCode(code);
          if (!mounted) return;
          _showSuccess(
            'Email restored',
            info.email == null
                ? 'Your account email address has been restored.'
                : 'Your account email address has been restored to '
                      '${info.email}.',
          );
        default:
          _showError(
            'Unsupported link',
            'This link type is not supported here. Please use the '
                'link from your email, or request a new one.',
          );
      }
    } on AuthException catch (e) {
      if (!mounted) return;
      _showError('Link problem', e.message);
    } catch (_) {
      if (!mounted) return;
      _showError(
        'Link problem',
        'Something went wrong while checking this link. '
            'Please try again or request a new one.',
      );
    }
  }

  void _showSuccess(String title, String message) {
    setState(() {
      _state = _ActionState.success;
      _title = title;
      _message = message;
    });
  }

  void _showError(String title, String message) {
    setState(() {
      _state = _ActionState.error;
      _title = title;
      _message = message;
    });
  }

  Future<void> _saveNewPassword() async {
    if (_isSaving) return;
    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _isSaving = true;
      _errorMessage = null;
    });

    try {
      await widget.authRepository.confirmPasswordReset(
        code: widget.oobCode!.trim(),
        newPassword: _passwordController.text,
      );
      if (!mounted) return;
      _showSuccess(
        'Password updated',
        _email == null
            ? 'Your password has been updated. You can now sign in.'
            : 'The password for $_email has been updated. '
                  'You can now sign in.',
      );
    } on AuthException catch (e) {
      if (!mounted) return;
      setState(() => _errorMessage = e.message);
    } catch (_) {
      if (!mounted) return;
      setState(
        () => _errorMessage =
            'Could not save your new password. Please try again.',
      );
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final colors = Theme.of(context).colorScheme;

    return AdminAuthCard(
      subtitle: _subtitle,
      child: switch (_state) {
        _ActionState.loading => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Center(
              child: CircularProgressIndicator(color: AppColors.primary),
            ),
            const SizedBox(height: AppDimensions.spacingMd),
            Text(
              _title,
              textAlign: TextAlign.center,
              style: textTheme.titleLarge,
            ),
            const SizedBox(height: 8),
            Text(
              _message,
              textAlign: TextAlign.center,
              style: textTheme.bodyMedium?.copyWith(
                color: colors.onSurfaceVariant,
              ),
            ),
          ],
        ),
        _ActionState.resetForm => Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                _title,
                style: textTheme.titleLarge,
              ),
              const SizedBox(height: 8),
              Text(
                _message,
                style: textTheme.bodyMedium?.copyWith(
                  color: colors.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: AppDimensions.spacingMd),
              AuthTextField(
                controller: _passwordController,
                obscureText: _obscurePassword,
                textInputAction: TextInputAction.next,
                hint: 'New password',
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
                onFieldSubmitted: (_) => _saveNewPassword(),
                hint: 'Confirm new password',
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
                AdminAuthErrorBanner(message: _errorMessage!),
              ],
              const SizedBox(height: AppDimensions.spacingLg),
              PrimaryButton(
                label: 'Save New Password',
                isLoading: _isSaving,
                onPressed: _saveNewPassword,
              ),
            ],
          ),
        ),
        _ActionState.success => _resultBody(
          context,
          icon: Icons.check_circle_outline,
          iconColor: AppColors.success,
        ),
        _ActionState.error => _resultBody(
          context,
          icon: Icons.error_outline,
          iconColor: AppColors.danger,
        ),
      },
    );
  }

  String get _subtitle => switch (widget.mode) {
    'resetPassword' => 'Reset your password',
    'verifyEmail' => 'Verify your email',
    'recoverEmail' => 'Recover your email',
    _ => 'Email link',
  };

  Widget _resultBody(
    BuildContext context, {
    required IconData icon,
    required Color iconColor,
  }) {
    final textTheme = Theme.of(context).textTheme;
    final colors = Theme.of(context).colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Icon(icon, color: iconColor, size: 48),
        const SizedBox(height: AppDimensions.spacingMd),
        Text(
          _title,
          textAlign: TextAlign.center,
          style: textTheme.titleLarge,
        ),
        const SizedBox(height: 8),
        Text(
          _message,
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
    );
  }
}
