import 'package:flutter/material.dart';

import '../../constants/app_strings.dart';
import '../../widgets/ui/state_view.dart';

/// US-018: Explore and Try-On are built in later sprints. Each tab still
/// exists, scrolls, and has its own controller so "tap again to go to the top" works.
/// US-060: the shared StateView, and its own storage key so the tab keeps
/// its scroll position.
class ComingSoonTab extends StatelessWidget {
  final String title;
  final IconData icon;
  final ScrollController scrollController;

  const ComingSoonTab({super.key, required this.title, required this.icon, required this.scrollController});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: CustomScrollView(
        key: PageStorageKey<String>('coming-soon-$title'),
        controller: scrollController,
        slivers: [
          SliverAppBar.large(title: Text(title)),
          SliverFillRemaining(
            hasScrollBody: false,
            child: Center(
              child: StateView(icon: icon, title: AppStrings.comingSoonTitle, message: AppStrings.comingSoon),
            ),
          ),
        ],
      ),
    );
  }
}
