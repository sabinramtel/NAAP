
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'constants/app_theme.dart';
import 'firebase_options.dart';
import 'screens/post_screen.dart';
import 'screens/splash_screen.dart';
import 'services/language_controller.dart';
import 'services/theme_controller.dart';
import 'utils/share_post.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Connects to the NAAP Firebase project (naap-48a5d). The settings were
  // made by `flutterfire configure`; Android only for now.
  // Not awaited here: the splash shows at once and waits for it itself.
  final firebaseReady = _initializeFirebaseAndRememberMe();
  // US-016 and US-060: open in the language and appearance chosen last time.
  await Future.wait([
    LanguageController.instance.load(),
    ThemeController.instance.load()
  ]);
  // US-057: opened from a shared post link. The splash opens it after sign in.
  SharePost.pendingPostId = SharePost.postIdFrom(
    WidgetsBinding.instance.platformDispatcher.defaultRouteName,
  );
  runApp(NaapApp(firebaseReady: firebaseReady));
}

Future<void> _initializeFirebaseAndRememberMe() async {
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  final prefs = await SharedPreferences.getInstance();
  final rememberMe = prefs.getBool('remember_me') ?? false;

  if (!rememberMe) {
    await FirebaseAuth.instance.signOut();
  }
}

class NaapApp extends StatelessWidget {
  const NaapApp({super.key, required this.firebaseReady});

  /// Finishes when Firebase is connected; the splash waits for it before any sign-in check.
  final Future<void> firebaseReady;

  /// US-057: a shared link like https://naap-48a5d.web.app/p/(postId) tapped
  /// while NAAP is already open goes straight to that post.
  Route<dynamic>? _route(RouteSettings settings) {
    final id = SharePost.postIdFrom(settings.name);
    return id == null
        ? null
        : MaterialPageRoute(builder: (_) => PostScreen(postId: id));
  }

  @override
  Widget build(BuildContext context) {
    // Rebuilds the theme when the appearance changes (US-060).
    return ValueListenableBuilder<AppAppearance>(
      valueListenable: ThemeController.instance,
      builder: (context, _, __) => MaterialApp(
        debugShowCheckedModeBanner: false,
        title: 'NAAP',
        // US-060: the full theme for the current mode, from the design tokens.
        theme: AppTheme.build(),
        themeAnimationDuration: AppTheme.themeChange,
        // The splash always comes first; a link the app opened with waits for it.
        initialRoute: '/',
        onGenerateRoute: _route,
        home: SplashScreen(firebaseReady: firebaseReady),
      ),
    );
  }
}
