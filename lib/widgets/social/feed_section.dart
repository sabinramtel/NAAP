import 'package:flutter/material.dart';

import '../../constants/app_spacing.dart';
import '../../constants/app_strings.dart';
import '../../models/post.dart';
import '../../services/feed_store.dart';
import '../../services/follow_store.dart';
import '../ui/skeleton.dart';
import '../ui/state_view.dart';
import 'post_card.dart';

/// US-052: the feed at the bottom of Home. It loads 10 posts, then the next
/// 10 when you scroll near the end (AC2), using Home's own scroll controller
/// so the page scrolls as one. Already-loaded posts stay put, so nothing jumps.
///
/// It is a sliver: cards are built only as they scroll into view, so a long
/// feed doesn't keep hundreds of cards in memory.
///
/// US-060: the first page shows two shimmer cards instead of a spinner, and
/// an empty feed uses the shared StateView.
class FeedSection extends StatefulWidget {
  final ScrollController scrollController;

  const FeedSection({super.key, required this.scrollController});

  @override
  State<FeedSection> createState() => FeedSectionState();
}

class FeedSectionState extends State<FeedSection> {
  final List<Post> posts = [];
  bool loading = false;

  @override
  void initState() {
    super.initState();
    widget.scrollController.addListener(_onScroll);
    FollowStore.instance.revision.addListener(_followsChanged);
    FeedStore.instance.reset();
    _more();
  }

  @override
  void dispose() {
    widget.scrollController.removeListener(_onScroll);
    FollowStore.instance.revision.removeListener(_followsChanged);
    super.dispose();
  }

  /// Within 600 px of the bottom, load the next page. Only one page loads at a time.
  void _onScroll() {
    final c = widget.scrollController;
    if (!c.hasClients || loading || !FeedStore.instance.hasMore) return;
    if (c.position.pixels > c.position.maxScrollExtent - 600) _more();
  }

  Future<void> _more({bool fresh = false}) async {
    if (loading) return;
    setState(() => loading = true);
    final page = await FeedStore.instance.nextPage(fresh: fresh);
    if (!mounted) return;
    setState(() {
      posts.addAll(page);
      loading = false;
    });
  }

  /// Pull to refresh on Home: start again from the newest post, from the server.
  Future<void> refresh() async {
    FeedStore.instance.reset();
    setState(posts.clear);
    await _more(fresh: true);
  }

  /// After a follow, the order changes, so start again from the phone's copy.
  void _followsChanged() => refresh();

  @override
  Widget build(BuildContext context) {
    // Row 0 is the heading, then one row per post, then the loader or empty note.
    return SliverList.builder(
      itemCount: posts.length + 2,
      itemBuilder: (context, i) {
        if (i == 0) {
          return Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.sm),
            child: Text(AppStrings.fromShops, style: Theme.of(context).textTheme.titleLarge),
          );
        }
        if (i <= posts.length) {
          final p = posts[i - 1];
          return PostCard(
            key: ValueKey(p.id),
            post: p,
            onHidden: () => setState(() => posts.removeWhere((x) => x.id == p.id)),
          );
        }
        if (loading) {
          // First page: the shape of two posts. Later pages: a small spinner.
          if (posts.isEmpty) return const Column(children: [Skeleton.feedCard(), Skeleton.feedCard()]);
          return const Padding(
              padding: EdgeInsets.all(AppSpacing.md), child: Center(child: CircularProgressIndicator()));
        }
        if (posts.isEmpty) {
          return StateView(icon: Icons.storefront_outlined, title: AppStrings.profileNoPosts);
        }
        return AppSpacing.gapXs;
      },
    );
  }
}
