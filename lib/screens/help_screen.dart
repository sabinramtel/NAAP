import 'package:flutter/material.dart';

import '../constants/app_colors.dart';
import '../constants/app_spacing.dart';
import '../constants/app_strings.dart';
import '../data/help_questions.dart';
import '../repo/team_repo.dart';
import '../widgets/primary_button.dart';
import '../widgets/ui/state_view.dart';
import 'home_guide_screen.dart';

/// US-023: common questions with search, and a feedback form.
/// The Send button stays disabled until something is typed.
/// US-060: theme fields and type, the shared empty state when no question
/// matches, and Replay guide opens the real Home guide (US-027) again; a
/// leftover placeholder dialog with English-only text used to hide it.
class HelpScreen extends StatefulWidget {
  const HelpScreen({super.key});

  @override
  State<HelpScreen> createState() => _HelpScreenState();
}

class _HelpScreenState extends State<HelpScreen> {
  final searchController = TextEditingController();
  final feedbackController = TextEditingController();
  List<HelpQuestion> shown = HelpQuestions.all;
  bool sending = false;

  Future<void> _send() async {
    final text = feedbackController.text.trim();
    if (text.isEmpty) return;
    setState(() => sending = true);
    // Goes to the team's feedback list in Firestore.
    TeamRepo.instance.sendFeedback(text);
    if (!mounted) return;
    feedbackController.clear();
    setState(() => sending = false);
    FocusScope.of(context).unfocus();
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(AppStrings.feedbackThanks)));
  }

  @override
  void dispose() {
    searchController.dispose();
    feedbackController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final type = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(title: Text(AppStrings.helpAndFeedback)),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(AppSpacing.screen, AppSpacing.xs, AppSpacing.screen, AppSpacing.xxl),
        children: [
          Text(AppStrings.commonQuestions, style: type.titleLarge),
          AppSpacing.gapSm,
          TextField(
            controller: searchController,
            textInputAction: TextInputAction.search,
            onChanged: (text) => setState(() => shown = HelpQuestions.search(text)),
            decoration: InputDecoration(hintText: AppStrings.searchHelp, prefixIcon: const Icon(Icons.search)),
          ),
          AppSpacing.gapXs,
          if (shown.isEmpty)
            StateView(icon: Icons.search_off, title: AppStrings.noHelpMatchTitle, message: AppStrings.noHelpMatch),
          // A short fixed list (under 20 questions), so building them all is fine: O(questions).
          for (final h in shown)
            ExpansionTile(
              tilePadding: const EdgeInsets.symmetric(horizontal: AppSpacing.xxs),
              childrenPadding: const EdgeInsets.fromLTRB(AppSpacing.xxs, 0, AppSpacing.xxs, AppSpacing.sm),
              expandedAlignment: Alignment.centerLeft,
              shape: const Border(),
              title: Text(h.question, style: type.bodyLarge?.copyWith(fontWeight: FontWeight.w600)),
              children: [Text(h.answer, style: type.bodyMedium?.copyWith(color: AppColors.textSecondary))],
            ),
          AppSpacing.gapXs,
          TextButton.icon(
            onPressed: () => HomeGuideScreen.show(context),
            icon: const Icon(Icons.slideshow_outlined),
            label: Text(AppStrings.replayGuide),
          ),
          AppSpacing.gapLg,
          Text(AppStrings.sendFeedback, style: type.titleLarge),
          AppSpacing.gapSm,
          TextField(
            controller: feedbackController,
            minLines: 4,
            maxLines: 8,
            maxLength: 1000,
            onChanged: (_) => setState(() {}), // turns Send on and off
            decoration: InputDecoration(hintText: AppStrings.feedbackHint),
          ),
          AppSpacing.gapXs,
          PrimaryButton(
            label: AppStrings.send,
            loading: sending,
            onPressed: feedbackController.text.trim().isEmpty ? null : _send,
          ),
        ],
      ),
    );
  }
}
