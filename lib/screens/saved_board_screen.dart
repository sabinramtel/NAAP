import 'package:flutter/material.dart';

import '../constants/app_strings.dart';
import '../services/saved_store.dart';
import '../utils/profile_helpers.dart';
import '../widgets/profile/post_grid.dart';
import '../widgets/profile/saved_boards.dart';

/// US-018: one board from the Profile tab, with its items in a grid.
/// It starts with the items it was opened with, and follows SavedStore, so
/// something unsaved from its post page also leaves the board.
class SavedBoardScreen extends StatefulWidget {
  final SavedBoard board;

  const SavedBoardScreen({super.key, required this.board});

  @override
  State<SavedBoardScreen> createState() => _SavedBoardScreenState();
}

class _SavedBoardScreenState extends State<SavedBoardScreen> {
  late List<SavedItem> items = widget.board.items;

  @override
  void initState() {
    super.initState();
    SavedStore.instance.revision.addListener(_load);
  }

  @override
  void dispose() {
    SavedStore.instance.revision.removeListener(_load);
    super.dispose();
  }

  /// The saved posts are in memory by now, so this is O(saved items) with no network.
  Future<void> _load() async {
    final boards = ProfileHelpers.boardsOf(await SavedStore.instance.items());
    if (!mounted) return;
    setState(() {
      items = [
        for (final b in boards)
          if (b.kind == widget.board.kind) ...b.items,
      ];
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(savedBoardName(widget.board.kind))),
      body: CustomScrollView(
        slivers: [
          if (items.isEmpty)
            SliverToBoxAdapter(
              child: ProfileEmpty(
                icon: Icons.bookmark_border,
                title: AppStrings.nothingSaved,
                help: AppStrings.profileNothingSavedHelp,
              ),
            )
          else
            PostGridSliver(
              posts: [for (final i in items) i.post], // O(items)
              dropped: {
                for (final i in items)
                  if (i.priceDropped) i.post.id,
              },
            ),
        ],
      ),
    );
  }
}
