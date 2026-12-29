import 'package:flutter/material.dart';

import '../app_flow.dart';
import '../constants/app_colors.dart';
import '../constants/app_motion.dart';
import '../constants/app_spacing.dart';
import '../constants/app_strings.dart';
import '../services/auth_service.dart';
import '../services/profile_store.dart';
import '../utils/share_post.dart';
import '../widgets/naap_logo.dart';
import 'login_screen.dart';
import 'onboarding_screen.dart';
import 'post_screen.dart';

/// US-010: animated logo while the app starts (under 3 seconds), then
/// US-005: goes straight to the account if a session is still valid.
/// US-060: the wordmark uses the theme's display type and rises 16 px as it
/// fades in; the timings are the same as before, so the splash never waits
/// longer than it did.
class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key, required this.firebaseReady});

  /// Started in main(); the logo shows while it finishes.
  final Future<void> firebaseReady;

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> with SingleTickerProviderStateMixin {
  late final AnimationController controller =
  AnimationController(vsync: this, duration: const Duration(milliseconds: 1200));
  bool started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (started) return;
    started = true;
    // Respect the phone's "remove animations" setting.
    final reduceMotion = AppMotion.reduced(context);
    if (reduceMotion) {
      controller.value = 1;
    } else {
      controller.forward();
    }
    _openNextScreen(reduceMotion);
  }

  /// Loads the session while the logo plays, so the wait is never longer than the animation.
  Future<void> _openNextScreen(bool reduceMotion) async {
    final minimumShow = Future.delayed(Duration(milliseconds: reduceMotion ? 300 : 1400));
    Widget next;
    await widget.firebaseReady;
    final user = await AuthService.instance.restoreSession();
    if (user != null) {
      next = await AppFlow.screenAfterLogin(user);
    } else if (await ProfileStore.instance.hasSeenOnboarding()) {
      next = const LoginScreen();
    } else {
      next = const OnboardingScreen();
    }
    await minimumShow;
    if (!mounted) return;
    final navigator = Navigator.of(context);
    navigator.pushReplacement(PageRouteBuilder(
      transitionDuration: AppMotion.slow,
      pageBuilder: (_, __, ___) => next,
      transitionsBuilder: (_, animation, __, child) => FadeTransition(opacity: animation, child: child),
    ));
    // US-057: opened from a shared post link, so show that post once signed in.
    final postId = SharePost.pendingPostId;
    if (user != null && postId != null) {
      SharePost.pendingPostId = null;
      navigator.push(MaterialPageRoute(builder: (_) => PostScreen(postId: postId)));
    }
  }

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final type = Theme.of(context).textTheme;
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: AnimatedBuilder(
          animation: controller,
          builder: (context, _) {
            final t = controller.value;
            final wordOpacity = ((t - 0.7) / 0.3).clamp(0.0, 1.0);
            return Stack(
              children: [
                Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      NaapLogo(size: 112, progress: t),
                      AppSpacing.gapLg,
                      Opacity(
                        opacity: wordOpacity,
                        child: Transform.translate(
                          offset: Offset(0, 16 * (1 - AppMotion.enter.transform(wordOpacity))),
                          child: Column(
                            children: [
                              Text(AppStrings.appName, style: type.displayLarge?.copyWith(letterSpacing: 1)),
                              AppSpacing.gapXxs,
                              Text('${AppStrings.appNameNepali} · ${AppStrings.measure}',
                                  style: type.bodyLarge?.copyWith(color: AppColors.textSecondary)),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                Positioned(
                  left: 0,
                  right: 0,
                  bottom: AppSpacing.xxl,
                  child: Opacity(
                    opacity: (t / 0.6).clamp(0.0, 1.0),
                    child: Text(AppStrings.fromTeam,
                        textAlign: TextAlign.center,
                        style: type.labelLarge?.copyWith(color: AppColors.textSecondary)),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}
