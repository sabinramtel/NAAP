import 'package:flutter/material.dart';

import '../constants/app_colors.dart';
import '../constants/app_strings.dart';
import '../models/avatar.dart';
import '../models/saved_look.dart';
import '../services/avatar_store.dart';
import '../services/look_store.dart';
import '../utils/avatar_mesh.dart';
import '../widgets/avatar/posed_avatar.dart';
import 'post_screen.dart';

/// US-083 AC2: a saved look, drawn again on my avatar from the saved garment
/// shape and colour (no picture was stored, US-082), with a link to the
/// product. AC4: delete it after confirming.
class SavedLookScreen extends StatefulWidget {
  final SavedLook look;

  const SavedLookScreen({super.key, required this.look});

  @override
  State<SavedLookScreen> createState() => _SavedLookScreenState();
}

class _SavedLookScreenState extends State<SavedLookScreen> {
  Avatar? avatar;
  AvatarShape? shape;
  bool loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final (a, s) = await (AvatarStore.instance.load(), AvatarStore.instance.shape()).wait;
    if (!mounted) return;
    setState(() {
      avatar = a;
      shape = s;
      loading = false;
    });
  }

  Future<void> _delete() async {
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
    if (sure != true || !mounted) return;
    LookStore.instance.delete(widget.look.id);
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final look = widget.look;
    final a = avatar;
    final s = shape;
    return Scaffold(
      appBar: AppBar(
        title: Text(look.title, maxLines: 1, overflow: TextOverflow.ellipsis),
        actions: [
          IconButton(tooltip: AppStrings.deleteLook, onPressed: _delete, icon: const Icon(Icons.delete_outline)),
        ],
      ),
      body: SafeArea(
        child: loading
            ? const Center(child: CircularProgressIndicator())
            : (a == null || s == null)
            ? Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Text(AppStrings.lookNeedsAvatar,
                textAlign: TextAlign.center, style: TextStyle(color: AppColors.textSecondary)),
          ),
        )
            : Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
              child: Text(AppStrings.lookLine(look.shopName, look.size),
                  style: TextStyle(fontWeight: FontWeight.w700, color: AppColors.navy)),
            ),
            Expanded(
              child: PosedAvatar(shape: s, avatar: a, garment: look.layer, garmentColour: look.colour),
            ),
            Text(AppStrings.lookDrawnNow, style: TextStyle(fontSize: 12, color: AppColors.textSecondary)),
          ],
        ),
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
          child: FilledButton(
            onPressed: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => PostScreen(postId: look.postId))),
            child: Text(AppStrings.viewProduct),
          ),
        ),
      ),
    );
  }
}