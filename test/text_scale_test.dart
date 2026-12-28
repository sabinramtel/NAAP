import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:naap/app_flow.dart';
import 'package:naap/constants/app_strings.dart';
import 'package:naap/constants/app_theme.dart';
import 'package:naap/screens/help_screen.dart';
import 'package:naap/screens/login_screen.dart';
import 'package:naap/screens/onboarding_screen.dart';
import 'package:naap/screens/sign_up_screen.dart';
import 'package:naap/screens/tabs/coming_soon_tab.dart';
import 'package:naap/widgets/setup_step_scaffold.dart';

/// US-060: nothing overflows when the phone's text is made bigger. Each
/// screen is drawn on a small phone (360 x 640) at 1.3 and 2.0 times the
/// text size; an overflow would show up as an exception.
void main() {
  final screens = <String, Widget Function()>{
    'login': () => const LoginScreen(),
    'sign up': () => const SignUpScreen(),
    'onboarding': () => const OnboardingScreen(),
    'help': () => const HelpScreen(),
    'coming soon tab': () => ComingSoonTab(title: 'Explore', icon: Icons.search, scrollController: ScrollController()),
    'setup step': () => SetupStepScaffold(
          step: SetupStep.fit,
          editing: false,
          title: AppStrings.aboutYou,
          help: AppStrings.heightHelp,
          onContinue: () {},
          child: const SizedBox.expand(),
        ),
  };

  for (final scale in [1.3, 2.0]) {
    for (final entry in screens.entries) {
      testWidgets('${entry.key} fits at text scale $scale', (tester) async {
        tester.view.physicalSize = const Size(360 * 3, 640 * 3);
        tester.view.devicePixelRatio = 3;
        addTearDown(tester.view.reset);

        await tester.pumpWidget(MaterialApp(
          theme: AppTheme.build(),
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(scale)),
            child: child!,
          ),
          home: entry.value(),
        ));
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
      });
    }
  }
}
