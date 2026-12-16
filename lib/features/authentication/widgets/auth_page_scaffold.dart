// Shared page shell for the driver auth screens: back button, Rakna
// logo/title/subtitle header, scrollable body, and the bottom
// prompt (e.g. "Don't have an account? Sign Up"). Screens supply
// only their form; layout and the loading lockout live here.
import 'package:lucide_icons_flutter/lucide_icons_300.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/constants/app_dimensions.dart';
import '../../../core/widgets/rakna_logo.dart';

/// Shared scaffold, header, and footer layout for driver auth screens.
/// Wraps one auth screen's [body]. With no [title] it renders the
/// body bare, which the success states use to draw their own
/// heading instead of the standard header.
class AuthPageScaffold extends StatelessWidget {
  const AuthPageScaffold({
    super.key,
    required this.isLoading,
    required this.body,
    this.title,
    this.subtitle,
    this.bottomPrompt,
    this.bottomActionLabel,
    this.onBottomAction,
    this.showBackIfCanPop = false,
  });

  /// While true, back navigation (button and system pop) and the
  /// bottom action are disabled, so the driver cannot leave in the
  /// middle of a sign-in or registration request.
  final bool isLoading;
  final Widget body;
  final String? title;
  final String? subtitle;
  final String? bottomPrompt;
  final String? bottomActionLabel;
  final VoidCallback? onBottomAction;
  /// True: show the back button only when there is a route to pop
  /// to. False (default): always show it.
  final bool showBackIfCanPop;

  /// Builds the shell: app bar with back button, then a scrollable
  /// column that stretches to the screen height so the bottom
  /// prompt stays pinned at the bottom on tall screens.
  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final colors = Theme.of(context).colorScheme;
    // Screens reached by stack replacement have nothing to pop to;
    // showBackIfCanPop hides the arrow there instead of showing a
    // button that does nothing.
    final canGoBack = !showBackIfCanPop || Navigator.canPop(context);

    return PopScope(
      canPop: !isLoading,
      child: Scaffold(
        backgroundColor: Colors.white,
        appBar: AppBar(
          backgroundColor: Colors.white,
          elevation: 0,
          automaticallyImplyLeading: false,
          leading: canGoBack
              ? IconButton(
                  icon: const Icon(LucideIcons300.arrowLeft, color: Colors.black),
                  onPressed: isLoading
                      ? null
                      : () => Navigator.of(context).maybePop(),
                )
              : null,
        ),
        body: SafeArea(
          child: LayoutBuilder(
            builder: (context, constraints) => SingleChildScrollView(
              padding: const EdgeInsets.symmetric(
                horizontal: AppDimensions.pageHorizontalPadding,
              ),
              child: ConstrainedBox(
                constraints: BoxConstraints(minHeight: constraints.maxHeight),
                child: IntrinsicHeight(
                  child: title == null
                      ? body
                      : Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            const SizedBox(height: 8),
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                RaknaLogo(size: 36),
                                SizedBox(width: 10),
                                Text(
                                  'Rakna',
                                  style: textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w800, color: colors.primary, letterSpacing: -0.3),
                                ),
                              ],
                            ),
                            const SizedBox(height: 18),
                            Text(
                              title!,
                              style: textTheme.displaySmall?.copyWith(color: Colors.black),
                            ),
                            if (subtitle != null) ...[
                              const SizedBox(height: 8),
                              Text(
                                subtitle!,
                                style: textTheme.bodyMedium?.copyWith(fontSize: 15, color: colors.onSurfaceVariant),
                              ),
                            ],
                            const SizedBox(height: 28),
                            body,
                            if (bottomPrompt != null &&
                                bottomActionLabel != null) ...[
                              const Spacer(),
                              const SizedBox(height: AppDimensions.spacingLg),
                              Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Text(
                                    bottomPrompt!,
                                    style: textTheme.bodyMedium?.copyWith(color: colors.onSurfaceVariant),
                                  ),
                                  GestureDetector(
                                    onTap: isLoading ? null : onBottomAction,
                                    child: Text(
                                      bottomActionLabel!,
                                      style: textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.bold, letterSpacing: 0.1, color: colors.primary),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                            const SizedBox(height: AppDimensions.spacingLg),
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
