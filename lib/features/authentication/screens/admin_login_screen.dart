// Admin sign-in screen (web): email + password, then an
// admins/{uid} authorization check. Signing in to Firebase only
// proves identity; a non-admin is signed straight back out and
// shown "Access denied" in an inline error banner.
import 'package:firebase_auth/firebase_auth.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_dimensions.dart';
import '../../../core/constants/app_strings.dart';
import '../../../core/widgets/primary_button.dart';
import '../../../core/widgets/rakna_logo.dart';
import '../../../data/repositories/auth_repository.dart';
import '../widgets/auth_text_field.dart';

/// Sign-in screen for the Rakna Admin Web Dashboard.
/// What the admin sees: a centered card with the Rakna logo, email
/// and password fields (show/hide eye), an error banner when needed,
/// the Sign In button, and a Forgot password link. There is
/// deliberately no sign-up: admin access is granted by adding an
/// admins/{uid} document in Firestore, outside the app.
class AdminLoginScreen extends StatefulWidget {
  const AdminLoginScreen({
    super.key,
    required this.authRepository,
    required this.onAdminSignedIn,
    this.onSigningInChanged,
    this.onForgotPasswordTap,
    this.initialErrorMessage,
  });

  final AuthRepository authRepository;
  /// Called after sign-in AND the admin check pass; AdminApp then
  /// flips its verified flag and navigates to the dashboard.
  final VoidCallback onAdminSignedIn;
  /// Tells AdminApp a login check is running, so its auth listener
  /// does not race this screen's own verification.
  final ValueChanged<bool>? onSigningInChanged;
  final VoidCallback? onForgotPasswordTap;
  /// Startup error from main_admin.dart (e.g. access denied or a
  /// verification timeout on refresh), shown in the banner on arrival.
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

  /// Seeds the error banner with any startup error, so a refresh
  /// that failed verification explains itself immediately.
  @override
  void initState() {
    super.initState();
    _errorMessage = widget.initialErrorMessage;
  }

  /// Releases the text controllers with the screen.
  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  /// Signs in, then verifies admins/{uid} before letting the admin
  /// in. A non-admin, and any failure after sign-in, signs the
  /// session back out, so a rejected attempt never leaves a live
  /// session behind. Errors stay in the inline banner (not a toast)
  /// so they remain visible while the admin fixes the input.
  Future<void> _submit() async {
    if (_isLoading) return;
    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });
    // Pause AdminApp's listener check while this screen verifies,
    // avoiding a double check or a sign-out race between the two.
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

      // The actual authorization step: Auth proved who they are,
      // this Firestore check decides whether they may enter.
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

  /// Signs out only if a session actually exists, used to clean up
  /// after a failed attempt that may have signed in first.
  Future<void> _signOutIfSignedIn() async {
    if (FirebaseAuth.instance.currentUser != null) {
      await _signOutQuietly();
    }
  }

  /// Best-effort sign-out for cleanup paths; failures are ignored
  /// because the error banner already informs the user and the
  /// route guards still block every admin screen.
  Future<void> _signOutQuietly() async {
    try {
      await widget.authRepository.signOut();
    } catch (_) {
      // Ignore cleanup sign-out failure; the error banner already informs user.
    }
  }

  /// Centers a fixed-width (420px) white card on the page; it
  /// scrolls on small screens instead of overflowing.
  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final colors = Theme.of(context).colorScheme;
    return Scaffold(
      backgroundColor: AppColors.surface,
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
                            child: const RaknaLogo(size: 28),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  AppStrings.adminAppTitle,
                                  style: textTheme.headlineMedium,
                                ),
                                Text(
                                  'Sign in with an authorized admin account',
                                  style: textTheme.bodySmall?.copyWith(color: colors.onSurfaceVariant),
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
                            color: AppColors.dangerSoft,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: AppColors.dangerBorder),
                          ),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Icon(
                                Icons.error_outline,
                                size: 18,
                                color: AppColors.danger,
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  _errorMessage!,
                                  style: textTheme.bodySmall?.copyWith(fontWeight: FontWeight.w500, color: colors.error),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                      const SizedBox(height: AppDimensions.spacingLg),
                      PrimaryButton(
                        label: AppStrings.signIn,
                        isLoading: _isLoading,
                        onPressed: _submit,
                      ),
                      if (widget.onForgotPasswordTap != null) ...[
                        const SizedBox(height: 8),
                        TextButton(
                          onPressed: _isLoading
                              ? null
                              : widget.onForgotPasswordTap,
                          child: const Text('Forgot password?'),
                        ),
                      ],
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
