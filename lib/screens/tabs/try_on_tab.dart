import 'package:flutter/material.dart';

import '../../constants/app_colors.dart';
import '../../constants/app_strings.dart';
import '../../models/saved_look.dart';
import '../../services/look_store.dart';
import '../avatar_screen.dart';
import '../saved_look_screen.dart';

/// The Try-On tab (US-018 tab, filled in Sprint 7): my avatar and my saved
/// looks (US-083). Each look opens on my avatar with a link to the product,
/// and can be deleted after confirming (AC4). It keeps its own scroll
/// controller, so tapping the tab again goes back to the top.
class TryOnTab extends StatefulWidget {
  final ScrollController scrollController;

  const TryOnTab({super.key, required this.scrollController});

  @override
  State<TryOnTab> createState() => _TryOnTabState();
}

class _TryOnTabState extends State<TryOnTab> {
  bool loading = true;

  @override
  void initState() {
    super.initState();
    LookStore.instance.revision.addListener(_changed);
    LookStore.instance.load().then((_) => _changed());
  }

  @override
  void dispose() {
    LookStore.instance.revision.removeListener(_changed);
    super.dispose();
  }

  void _changed() {
    if (mounted) setState(() => loading = false);
  }

  void _open(Widget screen) => Navigator.of(context).push(MaterialPageRoute(builder: (_) => screen));

  Future<void> _delete(SavedLook look) async {
    final sure = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(AppStrings.deleteLookTitle),
        content: Text(AppStrings.deleteLookBody),
        actions: [
          TextButton(onPressed: () => Navigator.of(context).pop(false), child: Text(AppStrings.cancel)),
          FilledButton(onPressed: () => Navigator.of(context).pop(true), child: Text(AppStrings.delete)),
        ],
      ),
    );
    if (sure == true) LookStore.instance.delete(look.id);
  }

  @override
  Widget build(BuildContext context) {
    final looks = LookStore.instance.looks;
    return Scaffold(
      appBar: AppBar(title: Text(AppStrings.tabTryOn)),
      body: ListView(
        controller: widget.scrollController,
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
        children: [
          Card(
            elevation: 0,
            color: AppColors.blueSoft,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
            child: ListTile(
              contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              leading: Icon(Icons.face_retouching_natural, color: AppColors.blue, size: 32),
              title: Text(AppStrings.myAvatar, style: TextStyle(fontWeight: FontWeight.w700, color: AppColors.navy)),
              subtitle: Text(AppStrings.tryOnTabHelp),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => _open(const AvatarScreen()),
            ),
          ),
          const SizedBox(height: 18),
          Text(AppStrings.savedLooks, style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700, color: AppColors.navy)),
          const SizedBox(height: 6),
          if (loading)
            const Padding(padding: EdgeInsets.all(24), child: Center(child: CircularProgressIndicator()))
          else if (looks.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 32),
              child: Column(
                children: [
                  Icon(Icons.collections_bookmark_outlined, size: 56, color: AppColors.blue),
                  const SizedBox(height: 10),
                  Text(AppStrings.noSavedLooks,
                      textAlign: TextAlign.center, style: TextStyle(color: AppColors.textSecondary, height: 1.4)),
                ],
              ),
            )
          else
            for (final look in looks)
              ListTile(
                contentPadding: EdgeInsets.zero,
                onTap: () => _open(SavedLookScreen(look: look)),
                leading: CircleAvatar(
                  backgroundColor: Color(look.colour),
                  child: const Icon(Icons.checkroom, color: Colors.white),
                ),
                title: Text(look.title, maxLines: 1, overflow: TextOverflow.ellipsis),
                subtitle: Text(AppStrings.lookLine(look.shopName, look.size)),
                trailing: IconButton(
                  tooltip: AppStrings.deleteLook,
                  onPressed: () => _delete(look),
                  icon: const Icon(Icons.delete_outline),
                ),
              ),
        ],
      ),
    );
  }
}