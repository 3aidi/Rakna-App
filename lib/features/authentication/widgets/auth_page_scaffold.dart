import 'package:lucide_icons_flutter/lucide_icons_300.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/constants/app_dimensions.dart';
import '../../../core/widgets/rakna_logo.dart';

/// Shared scaffold, header, and footer layout for driver auth screens.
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

  final bool isLoading;
  final Widget body;
  final String? title;
  final String? subtitle;
  final String? bottomPrompt;
  final String? bottomActionLabel;
  final VoidCallback? onBottomAction;
  final bool showBackIfCanPop;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final colors = Theme.of(context).colorScheme;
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
