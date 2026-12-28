import 'package:flutter/material.dart';

import '../app_flow.dart';
import '../constants/app_colors.dart';
import '../constants/app_motion.dart';
import '../constants/app_spacing.dart';
import '../constants/app_strings.dart';
import 'primary_button.dart';

/// Shared layout for the Sprint 2 setup steps (language, fit, styles, brands):
/// step label, title, help text, content, and a button pinned to the bottom.
/// In [editing] mode (opened from Profile) the step label becomes a back arrow
/// and the button says Save.
///
/// US-060: during setup a thin bar under the app bar shows how far along the
/// steps are, the title uses the theme's headline type, and the button stays
/// pinned at the bottom.
class SetupStepScaffold extends StatelessWidget {
  final SetupStep step;
  final bool editing;
  final String title;
  final String help;
  final Widget child;
  final VoidCallback? onContinue;
  final String? buttonLabel;
  final bool loading;
  final Widget? footer;

  const SetupStepScaffold({
    super.key,
    required this.step,
    required this.editing,
    required this.title,
    required this.help,
    required this.child,
    required this.onContinue,
    this.buttonLabel,
    this.loading = false,
    this.footer,
  });

  @override
  Widget build(BuildContext context) {
    final type = Theme.of(context).textTheme;
    final progress = (step.index + 1) / SetupStep.values.length;
    return Scaffold(
      appBar: AppBar(
        title: Text(editing ? title : AppFlow.stepLabel(step)),
        bottom: editing
            ? null
            : PreferredSize(
                preferredSize: const Size.fromHeight(4),
                // The step label above already says "Step 2 of 6" to screen readers.
                child: ExcludeSemantics(
                  child: TweenAnimationBuilder<double>(
                    tween: Tween(begin: step.index / SetupStep.values.length, end: progress),
                    duration: AppMotion.of(context, AppMotion.slow),
                    curve: AppMotion.move,
                    builder: (context, v, _) => LinearProgressIndicator(
                      value: v,
                      minHeight: 4,
                      backgroundColor: AppColors.border,
                      color: AppColors.blue,
                    ),
                  ),
                ),
              ),
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(AppSpacing.screen, AppSpacing.md, AppSpacing.screen, AppSpacing.lg),
          child: LayoutBuilder(
            builder: (context, box) => Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // With big text on a small phone the title and help scroll in
                // at most 40% of the height, so the choices and button still fit.
                ConstrainedBox(
                  constraints: BoxConstraints(maxHeight: box.maxHeight * 0.4),
                  child: SingleChildScrollView(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        if (!editing) ...[
                          Text(title, style: type.headlineLarge),
                          AppSpacing.gapXs,
                        ],
                        Text(help, style: type.bodyLarge?.copyWith(color: AppColors.textSecondary)),
                      ],
                    ),
                  ),
                ),
                AppSpacing.gapLg,
                Expanded(child: child),
                if (footer != null) footer!,
                AppSpacing.gapSm,
                PrimaryButton(
                  label: buttonLabel ?? (editing ? AppStrings.save : AppStrings.continueText),
                  loading: loading,
                  onPressed: onContinue,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
