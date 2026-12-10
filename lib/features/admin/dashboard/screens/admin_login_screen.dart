import 'package:firebase_auth/firebase_auth.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_dimensions.dart';
import '../../../../core/constants/app_strings.dart';
import '../../../../data/repositories/auth_repository.dart';
import '../../../authentication/widgets/auth_primary_button.dart';
import '../../../authentication/widgets/auth_text_field.dart';

/// Sign-in screen for the Rakna Admin Web Dashboard.
class AdminLoginScreen extends StatefulWidget {
  const AdminLoginScreen({
    super.key,
    required this.authRepository,
    required this.onAdminSignedIn,
    this.onSigningInChanged,
    this.initialErrorMessage,
  });

  final AuthRepository authRepository;
  final VoidCallback onAdminSignedIn;
  final ValueChanged<bool>? onSigningInChanged;
  final String? initialErrorMessage;

  @override
  State<AdminLoginScreen> createState() => _AdminLoginScreenState();
}

class _AdminLoginScreenState extends State<AdminLoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();

  bool _obscurePassword = true;
  bool _isLoading = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _errorMessage = widget.initialErrorMessage;
  }

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_isLoading) return;
    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });
    widget.onSigningInChanged?.call(true);

    try {
      await widget.authRepository.signIn(
        email: _emailController.text.trim(),
        password: _passwordController.text,
      );

      final uid = FirebaseAuth.instance.currentUser?.uid;
      if (uid == null) {
        throw const AuthException(
          'Unable to sign in right now. Please try again.',
        );
      }

      final hasAdminAccess = await widget.authRepository.isAdmin(uid);
      if (!hasAdminAccess) {
        await _signOutQuietly();
        if (!mounted) return;
        setState(() {
          _isLoading = false;
          _errorMessage =
              'Access denied. This account does not have admin privileges.';
        });
        return;
      }

      if (!mounted) return;
      widget.onAdminSignedIn();
    } on AuthException catch (e) {
      await _signOutIfSignedIn();
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _errorMessage = e.message;
      });
    } on FirebaseAuthException catch (e) {
      await _signOutIfSignedIn();
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _errorMessage = e.message ?? 'Sign in failed. Please try again.';
      });
    } catch (_) {
      await _signOutIfSignedIn();
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _errorMessage = 'Sign in failed. Please try again.';
      });
    } finally {
      widget.onSigningInChanged?.call(false);
    }
  }

  Future<void> _signOutIfSignedIn() async {
    if (FirebaseAuth.instance.currentUser != null) {
      await _signOutQuietly();
    }
  }

  Future<void> _signOutQuietly() async {
    try {
      await widget.authRepository.signOut();
    } catch (_) {
      // Ignore cleanup sign-out failure; the error banner already informs user.
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF6F7FB),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(AppDimensions.pageHorizontalPadding),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Container(
                padding: const EdgeInsets.all(28),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: AppColors.border),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.05),
                      blurRadius: 18,
                      offset: const Offset(0, 6),
                    ),
                  ],
                ),
                child: Form(
                  key: _formKey,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          Container(
                            width: 44,
                            height: 44,
                            decoration: BoxDecoration(
                              color: AppColors.primarySoft,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            alignment: Alignment.center,
                            child: const Icon(
                              Icons.admin_panel_settings_outlined,
                              color: AppColors.primary,
                              size: 24,
                            ),
                          ),
                          const SizedBox(width: 12),
                          const Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  AppStrings.adminAppTitle,
                                  style: TextStyle(
                                    fontSize: 22,
                                    fontWeight: FontWeight.bold,
                                    color: AppColors.textPrimary,
                                  ),
                                ),
                                Text(
                                  'Sign in with an authorized admin account',
                                  style: TextStyle(
                                    fontSize: 13,
                                    color: AppColors.textSecondary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 28),
                      AuthTextField(
                        controller: _emailController,
                        keyboardType: TextInputType.emailAddress,
                        textInputAction: TextInputAction.next,
                        hint: 'Admin email',
                        icon: Icons.email_outlined,
                        validator: AuthTextField.validateEmail,
                      ),
                      const SizedBox(height: AppDimensions.spacingMd),
                      AuthTextField(
                        controller: _passwordController,
                        obscureText: _obscurePassword,
                        textInputAction: TextInputAction.done,
                        onFieldSubmitted: (_) => _submit(),
                        hint: 'Password',
                        icon: Icons.lock_outline,
                        onToggleObscure: () => setState(
                          () => _obscurePassword = !_obscurePassword,
                        ),
                        validator: AuthTextField.validatePassword,
                      ),
                      if (_errorMessage != null) ...[
                        const SizedBox(height: AppDimensions.spacingMd),
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: const Color(0xFFFEF2F2),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: const Color(0xFFFECACA)),
                          ),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Icon(
                                Icons.error_outline,
                                size: 18,
                                color: Color(0xFFDC2626),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  _errorMessage!,
                                  style: const TextStyle(
                                    fontSize: 13,
                                    color: Color(0xFFDC2626),
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                      const SizedBox(height: AppDimensions.spacingLg),
                      AuthPrimaryButton(
                        label: AppStrings.signIn,
                        isLoading: _isLoading,
                        onPressed: _submit,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
