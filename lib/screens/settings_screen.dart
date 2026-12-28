import 'package:flutter/material.dart';

import '../constants/app_colors.dart';
import '../constants/app_strings.dart';
import '../data/style_options.dart';
import '../models/user_profile.dart';
import '../services/auth_service.dart';
import '../services/language_controller.dart';
import '../services/profile_store.dart';
import '../services/theme_controller.dart';
import '../utils/fit_labels.dart';
import '../utils/profile_helpers.dart';
import '../utils/size_recommender.dart';
import '../utils/unit_converter.dart';
import '../widgets/logout_sheet.dart';
import 'appearance_screen.dart';
import 'change_password_screen.dart';
import 'family_screen.dart';
import 'following_screen.dart';
import 'height_screen.dart';
import 'help_screen.dart';
import 'measurements_screen.dart';
import 'profile_setup_screen.dart';
import 'setup/brand_screen.dart';
import 'setup/fit_screen.dart';
import 'setup/language_screen.dart';
import 'setup/style_screen.dart';

/// US-018: Settings, opened from the menu button on the Profile tab. It holds
/// every list item the Profile tab used to have, in the same groups and
/// order: the Sprint 1 account pieces, sizes (US-038, US-043), Preferences
/// where the user changes fit (US-013), styles (US-014), brands (US-015),
/// language (US-016) and appearance (US-060), then Following (US-053),
/// Help and feedback (US-023) and Log out. Sell on NAAP (US-046) is on the
/// Profile tab itself, as a card or the Your shop button.
class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  UserProfile? profile;

  @override
  void initState() {
    super.initState();
    // The subtitles show saved values, so they follow every edit.
    ProfileStore.instance.revision.addListener(_load);
    _load();
  }

  @override
  void dispose() {
    ProfileStore.instance.revision.removeListener(_load);
    super.dispose();
  }

  /// One profile document, from memory after the first read: O(1).
  Future<void> _load() async {
    final email = AuthService.instance.currentUser?.email;
    if (email == null) return;
    final p = await ProfileStore.instance.load(email);
    if (mounted) setState(() => profile = p);
  }

  void _open(Widget screen) => Navigator.of(context).push(MaterialPageRoute(builder: (_) => screen));

  String _appearanceLabel() {
    switch (ThemeController.instance.value) {
      case AppAppearance.light:
        return AppStrings.appearanceLight;
      case AppAppearance.dark:
        return AppStrings.appearanceDark;
      case AppAppearance.auto:
        return AppStrings.appearanceAuto;
    }
  }

  Widget _card(List<Widget> tiles) {
    return Card(
      elevation: 0,
      color: AppColors.card,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: BorderSide(color: AppColors.border),
      ),
      child: Column(
        children: [
          for (var i = 0; i < tiles.length; i++) ...[if (i > 0) const Divider(height: 1), tiles[i]],
        ],
      ),
    );
  }

  Widget _tile(IconData icon, String title, String? subtitle, VoidCallback onTap) => ListTile(
        leading: Icon(icon),
        title: Text(title),
        subtitle: subtitle == null ? null : Text(subtitle, maxLines: 1, overflow: TextOverflow.ellipsis),
        trailing: const Icon(Icons.chevron_right),
        onTap: onTap,
      );

  Widget _heading(String text) => Padding(
        padding: const EdgeInsets.fromLTRB(4, 18, 4, 8),
        child: Text(text, style: TextStyle(fontWeight: FontWeight.w700, color: AppColors.navy)),
      );

  @override
  Widget build(BuildContext context) {
    final p = profile;
    final height = p?.heightCm;
    final heightText = height == null
        ? AppStrings.notSet
        : (p!.prefersImperial ? UnitConverter.formatFeetInches(height) : UnitConverter.formatCm(height));
    final styles = p?.styles ?? const <String>[];
    final brands = p?.brands ?? const <String>[];

    return Scaffold(
      appBar: AppBar(title: Text(AppStrings.settings)),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
        children: [
          _heading(AppStrings.account),
          _card([
            _tile(
              Icons.person_outline,
              AppStrings.editProfile,
              p?.birthDate == null ? AppStrings.dateNotSet : AppStrings.bornOn(ProfileHelpers.formatDate(p!.birthDate!)),
              () => _open(const ProfileSetupScreen(editing: true)),
            ),
            _tile(Icons.height, AppStrings.height, heightText, () => _open(const HeightScreen(editing: true))),
            _tile(Icons.lock_outline, AppStrings.changePassword, null, () => _open(const ChangePasswordScreen())),
          ]),
          // US-038 and US-043: measurements and family profiles.
          // Sprint 6 adds "My avatar" to this group on Thursday.
          _heading(AppStrings.sizesHeading),
          _card([
            _tile(Icons.accessibility_new, AppStrings.myMeasurements, null, () => _open(const MeasurementsScreen())),
            _tile(Icons.group_outlined, AppStrings.familyProfiles, null, () => _open(const FamilyScreen())),
          ]),
          _heading(AppStrings.preferences),
          _card([
            _tile(Icons.straighten, AppStrings.fit, FitPreferenceCode.fromCode(p?.fit).label,
                () => _open(const FitScreen(editing: true))),
            _tile(
              Icons.style_outlined,
              AppStrings.styles,
              styles.isEmpty ? AppStrings.noneChosen : styles.map(StyleOptions.labelFor).join(', '), // O(styles)
              () => _open(const StyleScreen(editing: true)),
            ),
            _tile(Icons.local_offer_outlined, AppStrings.brands,
                brands.isEmpty ? AppStrings.noneChosen : '${brands.length}', () => _open(const BrandScreen(editing: true))),
            _tile(Icons.translate, AppStrings.language,
                LanguageController.instance.isNepali ? AppStrings.nepali : AppStrings.english,
                () => _open(const LanguageScreen(editing: true))),
            // US-060: light, dark or follow the phone.
            _tile(Icons.dark_mode_outlined, AppStrings.appearance, _appearanceLabel(), () => _open(const AppearanceScreen())),
          ]),
          const SizedBox(height: 16),
          _card([
            // US-053 AC4: every shop I follow.
            _tile(Icons.favorite_outline, AppStrings.following, null, () => _open(const FollowingScreen())),
          ]),
          const SizedBox(height: 16),
          _card([
            _tile(Icons.help_outline, AppStrings.helpAndFeedback, null, () => _open(const HelpScreen())),
          ]),
          const SizedBox(height: 16),
          // Sprint 6 adds "Team review" here on Thursday, shown to admins only.
          _card([
            ListTile(
              leading: Icon(Icons.logout, color: AppColors.error),
              title: Text(AppStrings.logOut, style: TextStyle(color: AppColors.error)),
              onTap: () => showLogoutSheet(context),
            ),
          ]),
          const SizedBox(height: 16),
          Text(AppStrings.sprintNote, style: TextStyle(color: AppColors.textSecondary)),
        ],
      ),
    );
  }
}
