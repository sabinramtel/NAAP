import 'package:flutter/material.dart';

import '../constants/app_colors.dart';
import '../constants/app_strings.dart';
import '../services/look_store.dart';

/// US-082: Privacy and data for try-on. Try-on is drawn on the phone from my
/// measurements, so no photo of me is ever uploaded for it and an unsaved
/// result is gone as soon as I leave the screen (AC1, AC2). The only try-on
/// data kept is the looks I chose to save, which hold no picture; this screen
/// shows how many there are and can delete them all (AC3). Everything the
/// app sends to Firebase travels encrypted over HTTPS (AC4).
class PrivacyScreen extends StatefulWidget {
  const PrivacyScreen({super.key});

  @override
  State<PrivacyScreen> createState() => _PrivacyScreenState();
}

class _PrivacyScreenState extends State<PrivacyScreen> {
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

  Future<void> _deleteAll() async {
    final sure = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(AppStrings.deleteAllLooksTitle),
        content: Text(AppStrings.deleteAllLooksBody),
        actions: [
          TextButton(onPressed: () => Navigator.of(context).pop(false), child: Text(AppStrings.cancel)),
          FilledButton(onPressed: () => Navigator.of(context).pop(true), child: Text(AppStrings.delete)),
        ],
      ),
    );
    if (sure != true) return;
    await LookStore.instance.deleteAll();
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(AppStrings.looksDeleted)));
  }

  Widget _point(IconData icon, String text) => ListTile(
    leading: Icon(icon, color: AppColors.blue),
    title: Text(text, style: TextStyle(height: 1.4, color: AppColors.textPrimary)),
  );

  @override
  Widget build(BuildContext context) {
    final count = LookStore.instance.count;
    return Scaffold(
      appBar: AppBar(title: Text(AppStrings.privacyAndData)),
      body: ListView(
        padding: const EdgeInsets.symmetric(vertical: 8),
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
            child: Text(AppStrings.tryOnHeading, style: TextStyle(fontWeight: FontWeight.w700, color: AppColors.navy)),
          ),
          _point(Icons.phone_android, AppStrings.tryOnOnPhone),
          _point(Icons.no_photography_outlined, AppStrings.tryOnNoPhoto),
          _point(Icons.lock_outline, AppStrings.tryOnEncrypted),
          const Divider(),
          // AC3: how many saved looks are stored.
          ListTile(
            leading: const Icon(Icons.collections_bookmark_outlined),
            title: Text(AppStrings.savedLooks),
            subtitle: Text(loading ? AppStrings.loading : AppStrings.savedLooksCount(count)),
            trailing: count == 0
                ? null
                : TextButton(
              onPressed: _deleteAll,
              child: Text(AppStrings.deleteAll, style: TextStyle(color: AppColors.error)),
            ),
          ),
        ],
      ),
    );
  }
}