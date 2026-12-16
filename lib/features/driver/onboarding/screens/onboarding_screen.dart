// First screen a signed-out driver sees: full-bleed photo,
// headline, and the two entry actions.
// Display-only; the router decides where Get Started (register)
// and Sign In lead, this screen just reports the taps.
import 'package:material_ui/material_ui.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_dimensions.dart';
import '../../../../core/constants/app_strings.dart';
import '../../../../core/widgets/primary_button.dart';

/// "Find the best Rakna" over the onboarding photo fading into
/// black, a one-line pitch (nearby areas, live availability,
/// reserve in advance), the Get Started button, and a Sign In
/// link for returning drivers. Content is bottom-anchored and
/// scrollable so short screens never clip the actions.
class OnboardingScreen extends StatelessWidget {
  const OnboardingScreen({
    super.key,
    required this.onGetStarted,
    required this.onSignIn,
  });

  final VoidCallback onGetStarted;
  final VoidCallback onSignIn;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        fit: StackFit.expand,
        children: [
          // Photo occupies the upper 78% of the screen so the 2:3 portrait
          // image keeps the full car, driver, and valet framed cleanly without
          // excessive side-cropping on tall phones.
          Align(
            alignment: Alignment.topCenter,
            child: FractionallySizedBox(
              heightFactor: 0.78,
              widthFactor: 1.0,
              child: Image.asset(
                'assets/images/onboarding/onboarding_bg.jpg',
                fit: BoxFit.cover,
                alignment: Alignment.bottomCenter,
              ),
            ),
          ),
          // Dark gradient overlay: clear over the building/driver/valet,
          // fading smoothly to solid black before the bottom edge of the photo.
          const DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                stops: <double>[0.36, 0.56, 0.73, 1.0],
                colors: <Color>[
                  Colors.transparent,
                  Color.fromRGBO(0, 0, 0, 0.55),
                  Colors.black,
                  Colors.black,
                ],
              ),
            ),
          ),
          SafeArea(
            child: LayoutBuilder(
              builder: (context, constraints) {
    final textTheme = Theme.of(context).textTheme;
                return SingleChildScrollView(
                  child: ConstrainedBox(
                    constraints: BoxConstraints(
                      minHeight: constraints.maxHeight,
                    ),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppDimensions.pageHorizontalPadding,
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.end,
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text(
                            'Find the best Rakna',
                            textAlign: TextAlign.center,
                            style: textTheme.displayLarge?.copyWith(fontWeight: FontWeight.bold, color: Colors.white, height: 1.25),
                          ),
                          const SizedBox(height: 20),
                          Text(
                            'Discover nearby parking areas, check live space '
                            'availability, and reserve your spot in advance.',
                            textAlign: TextAlign.center,
                            style: textTheme.bodyMedium?.copyWith(fontSize: 15, color: AppColors.borderStrong, height: 1.5),
                          ),
                          const SizedBox(height: 36),
                          PrimaryButton(
                            label: "Let's get Started",
                            onPressed: onGetStarted,
                          ),
                          const SizedBox(height: 20),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text(
                                'Already have an account? ',
                                style: textTheme.bodyMedium?.copyWith(color: AppColors.textHint),
                              ),
                              TextButton(
                                onPressed: onSignIn,
                                style: TextButton.styleFrom(
                                  padding: EdgeInsets.zero,
                                  minimumSize: Size.zero,
                                  tapTargetSize:
                                      MaterialTapTargetSize.shrinkWrap,
                                ),
                                child: Text(
                                  AppStrings.signIn,
                                  style: textTheme.titleSmall?.copyWith(fontWeight: FontWeight.bold, color: Color.fromARGB(255, 13, 19, 190)),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: AppDimensions.spacingMd),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
