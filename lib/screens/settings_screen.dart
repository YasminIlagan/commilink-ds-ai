import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../data/app_state.dart';
import '../theme/app_colors.dart';
import '../theme/app_theme.dart';
import '../widgets/app_top_bar.dart';
import 'my_profile_screen.dart';
import 'welcome_screen.dart';

/// Settings: personal info, password, about, sign out.
class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  Future<void> _changePassword(BuildContext context) async {
    final messenger = ScaffoldMessenger.of(context);
    final email = Supabase.instance.client.auth.currentUser?.email;
    if (email == null) return;

    final ok = await showDialog<bool>(
      context: context,
      builder: (d) => AlertDialog(
        backgroundColor: AppColors.surface,
        title: Text('Change password?', style: AppText.heading20),
        content: Text(
          'We will email a password reset link to $email.',
          style: AppText.body14,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(d).pop(false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.of(d).pop(true),
            child: const Text('Send link'),
          ),
        ],
      ),
    );
    if (ok != true) return;

    try {
      await AppState.instance.sendPasswordReset(email);
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(const SnackBar(content: Text('Reset link sent.')));
    } on AppException catch (e) {
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(e.message)));
    }
  }

  Future<void> _signOut(BuildContext context) async {
    final nav = Navigator.of(context);
    await AppState.instance.signOut();
    nav.pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const WelcomeScreen()),
          (route) => false,
    );
  }

  Widget _section(String text) => Padding(
    padding: const EdgeInsets.only(top: 20, bottom: 10),
    child: Text(
      text,
      style: AppText.caption11.copyWith(letterSpacing: 1),
    ),
  );

  Widget _tile({
    required IconData icon,
    required String title,
    required String subtitle,
    VoidCallback? onTap,
    Color? color,
  }) {
    return InkWell(
      borderRadius: BorderRadius.circular(16),
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Row(
          children: [
            Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                color: AppColors.peach100,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Icon(icon, size: 20, color: color ?? AppColors.wine700),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: AppText.label14
                        .copyWith(color: color ?? AppColors.textPrimary),
                  ),
                  Text(subtitle, style: AppText.caption11),
                ],
              ),
            ),
            if (onTap != null)
              const Icon(Icons.chevron_right_rounded,
                  size: 18, color: AppColors.textTertiary),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final email = Supabase.instance.client.auth.currentUser?.email ?? '';

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            const AppTopBar(title: 'Settings'),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
                children: [
                  _section('ACCOUNT'),
                  _tile(
                    icon: Icons.person_outline_rounded,
                    title: 'Personal information',
                    subtitle: 'Name, birthday, phone, location, school',
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => const MyProfileScreen(),
                      ),
                    ),
                  ),
                  _tile(
                    icon: Icons.mail_outline_rounded,
                    title: 'Email',
                    subtitle: email,
                  ),
                  _section('SECURITY'),
                  _tile(
                    icon: Icons.lock_outline_rounded,
                    title: 'Change password',
                    subtitle: 'Get a reset link by email',
                    onTap: () => _changePassword(context),
                  ),
                  _section('ABOUT'),
                  _tile(
                    icon: Icons.info_outline_rounded,
                    title: 'CommiLink v1.0',
                    subtitle: 'MockPay top-ups (no real money)',
                  ),
                  _section('SESSION'),
                  _tile(
                    icon: Icons.logout_rounded,
                    title: 'Sign out',
                    subtitle: 'Return to the welcome page',
                    color: AppColors.danger,
                    onTap: () => _signOut(context),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}