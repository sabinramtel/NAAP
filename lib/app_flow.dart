import 'package:flutter/material.dart';

import 'models/user_profile.dart';
import 'screens/home_screen.dart';
import 'screens/profile_setup_screen.dart';
import 'services/profile_store.dart';

enum SetupStep { brands, measurements, profile, height, fit, styles }

/// Decides where a signed-in user lands: profile setup until it's finished, then Home.
class AppFlow {
  AppFlow._();

  static Future<Widget> screenAfterLogin(NaapUser user) async {
    final profile = await ProfileStore.instance.load(user.email);
    if (profile == null || !profile.isComplete) return const ProfileSetupScreen();
    return HomeScreen(scrollController: ScrollController(), onOpenTryOn: () {});
  }

  /// Opens [next] and clears every earlier screen, so Back can't return to log in.
  static void goAndClear(BuildContext context, Widget next) {
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => next),
      (route) => false,
    );
  }

  static String stepLabel(SetupStep step) {
    switch (step) {
      case SetupStep.brands:
        return 'Brands';
      case SetupStep.measurements:
        return 'Measurements';
      case SetupStep.profile:
        return 'Profile';
      case SetupStep.height:
        return 'Height';
      case SetupStep.fit:
        return 'Fit';
      case SetupStep.styles:
        return 'Styles';
    }
  }

  static Future<void> finishStep(BuildContext context, {required bool editing}) async {
    if (editing) {
      Navigator.of(context).pop();
    } else {
      Navigator.of(context).pop();
    }
  }
}
