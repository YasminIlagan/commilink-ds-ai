import 'package:flutter/material.dart';

import '../data/app_state.dart';
import '../screens/my_profile_screen.dart';
import '../screens/my_services_screen.dart';
import '../screens/market_insights_screen.dart';
import '../screens/project_planner_screen.dart';
import '../screens/settings_screen.dart';
import '../screens/wallet_screen.dart';
import '../screens/welcome_screen.dart';
import '../theme/app_colors.dart';
import '../theme/app_theme.dart';
import '../utils/format.dart';
import 'initials_avatar.dart';

/// Side drawer (Figma "05 · Side drawer").
class AppDrawer extends StatelessWidget {
  const AppDrawer({
    super.key,
    required this.userName,
    required this.onOpenOrders,
  });

  final String userName;
  final VoidCallback onOpenOrders;

  /// Switches between "Hire talent" (client) and "Offer services" (freelancer).
  Future<void> _switchRole(BuildContext context, String role) async {
    final messenger = ScaffoldMessenger.of(context);

    try {
      await AppState.instance.switchRole(role);
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(role == 'freelancer'
                ? 'You can now offer services.'
                : 'You can now hire talent.'),
          ),
        );
    } on AppException catch (e) {
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(e.message)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = AppState.instance;
    final profile = state.profile.value;

    return Drawer(
      width: 312,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.horizontal(right: Radius.circular(28)),
      ),
      child: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) => SingleChildScrollView(
            child: ConstrainedBox(
              constraints: BoxConstraints(minHeight: constraints.maxHeight),
              child: IntrinsicHeight(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(24, 32, 24, 16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Center(
                        child: Column(
                          children: [
                            InitialsAvatar(
                              name: userName,
                              imageUrl: profile?.avatarUrl,
                              size: 96,
                            ),
                            const SizedBox(height: 10),
                            Text(userName, style: AppText.heading20),
                            Text(
                              profile?.roleLabel ?? '',
                              style: AppText.small12,
                            ),
                            const SizedBox(height: 14),
                            SizedBox(
                              width: double.infinity,
                              height: 44,
                              child: OutlinedButton.icon(
                                onPressed: () {
                                  final nav = Navigator.of(context);
                                  nav.pop();
                                  nav.push(
                                    MaterialPageRoute(
                                      builder: (_) => const MyProfileScreen(),
                                    ),
                                  );
                                },
                                icon: const Icon(
                                  Icons.person_outline_rounded,
                                  size: 18,
                                  color: AppColors.wine700,
                                ),
                                label: Text(
                                  'View profile',
                                  style: AppText.label14.copyWith(
                                    color: AppColors.wine700,
                                  ),
                                ),
                                style: OutlinedButton.styleFrom(
                                  side: const BorderSide(
                                    color: AppColors.border,
                                  ),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(999),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 20),
                      const Divider(color: AppColors.border, height: 1),
                      if (profile != null && !profile.isAdmin) ...[
                        const SizedBox(height: 16),
                        Text('I want to', style: AppText.small12Medium),
                        const SizedBox(height: 8),
                        _RoleSwitch(
                          isFreelancer: profile.isFreelancer,
                          onChanged: (role) => _switchRole(context, role),
                        ),
                        const SizedBox(height: 16),
                        const Divider(color: AppColors.border, height: 1),
                      ],
                      const SizedBox(height: 16),
                      Text(
                        'ACCOUNT',
                        style: AppText.caption11.copyWith(letterSpacing: 1),
                      ),
                      const SizedBox(height: 12),
                      AnimatedBuilder(
                        animation: Listenable.merge(
                          [state.balance, state.orders, state.myServices],
                        ),
                        builder: (context, _) {
                          final count = state.activeCount;
                          return Column(
                            children: [
                              _DrawerItem(
                                icon: Icons.account_balance_wallet_outlined,
                                title: 'Wallet',
                                subtitle:
                                '${formatPeso(state.balance.value)} available',
                                onTap: () {
                                  final nav = Navigator.of(context);
                                  nav.pop();
                                  nav.push(
                                    MaterialPageRoute(
                                      builder: (_) => const WalletScreen(),
                                    ),
                                  );
                                },
                              ),
                              _DrawerItem(
                                icon: Icons.work_outline_rounded,
                                title: 'My orders',
                                subtitle: '$count active commission'
                                    '${count == 1 ? '' : 's'}',
                                onTap: () {
                                  Navigator.of(context).pop();
                                  onOpenOrders();
                                },
                              ),
                              if (state.profile.value?.isFreelancer == true)
                                _DrawerItem(
                                  icon: Icons.storefront_outlined,
                                  title: 'My services',
                                  subtitle:
                                  '${state.myServices.value.length} posted',
                                  onTap: () {
                                    final nav = Navigator.of(context);
                                    nav.pop();
                                    nav.push(
                                      MaterialPageRoute(
                                        builder: (_) =>
                                        const MyServicesScreen(),
                                      ),
                                    );
                                  },
                                ),
                              _DrawerItem(
                                icon: Icons.insights_rounded,
                                title: 'Market insights',
                                subtitle: 'Typical prices & delivery',
                                onTap: () {
                                  final nav = Navigator.of(context);
                                  nav.pop();
                                  nav.push(
                                    MaterialPageRoute(
                                      builder: (_) => const MarketInsightsScreen(),
                                    ),
                                  );
                                },
                              ),
                              _DrawerItem(
                                icon: Icons.route_rounded,
                                title: 'Project planner',
                                subtitle: 'Plan a multi-step project',
                                onTap: () {
                                  final nav = Navigator.of(context);
                                  nav.pop();
                                  nav.push(
                                    MaterialPageRoute(
                                      builder: (_) => const ProjectPlannerScreen(),
                                    ),
                                  );
                                },
                              ),
                              _DrawerItem(
                                icon: Icons.settings_outlined,
                                title: 'Settings',
                                subtitle: 'Profile & security',
                                onTap: () {
                                  final nav = Navigator.of(context);
                                  nav.pop();
                                  nav.push(
                                    MaterialPageRoute(
                                      builder: (_) => const SettingsScreen(),
                                    ),
                                  );
                                },
                              ),
                            ],
                          );
                        },
                      ),
                      const Spacer(),
                      const SizedBox(height: 16),
                      Material(
                        color: AppColors.muted,
                        borderRadius: BorderRadius.circular(16),
                        child: InkWell(
                          borderRadius: BorderRadius.circular(16),
                          onTap: () async {
                            final nav = Navigator.of(context);
                            await state.signOut();
                            nav.pushAndRemoveUntil(
                              MaterialPageRoute(
                                builder: (_) => const WelcomeScreen(),
                              ),
                                  (route) => false,
                            );
                          },
                          child: SizedBox(
                            height: 48,
                            child: Row(
                              children: [
                                const SizedBox(width: 16),
                                const Icon(
                                  Icons.logout_rounded,
                                  size: 20,
                                  color: AppColors.danger,
                                ),
                                const SizedBox(width: 12),
                                Text(
                                  'Sign out',
                                  style: AppText.label14.copyWith(
                                    color: AppColors.danger,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 14),
                      Center(
                        child: Text(
                          'CommiLink v1.0 · MockPay top-ups (no real money)',
                          style: AppText.caption11,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// "Hire talent" / "Offer services" switch.
class _RoleSwitch extends StatelessWidget {
  const _RoleSwitch({required this.isFreelancer, required this.onChanged});

  final bool isFreelancer;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 48,
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: AppColors.muted,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        children: [
          Expanded(
            child: _RoleSegment(
              label: 'Hire talent',
              icon: Icons.search_rounded,
              selected: !isFreelancer,
              onTap: () {
                if (isFreelancer) onChanged('client');
              },
            ),
          ),
          const SizedBox(width: 4),
          Expanded(
            child: _RoleSegment(
              label: 'Offer services',
              icon: Icons.edit_outlined,
              selected: isFreelancer,
              onTap: () {
                if (!isFreelancer) onChanged('freelancer');
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _RoleSegment extends StatelessWidget {
  const _RoleSegment({
    required this.label,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = selected ? AppColors.textOnBrand : AppColors.textSecondary;

    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        decoration: BoxDecoration(
          color: selected ? AppColors.wine700 : Colors.transparent,
          borderRadius: BorderRadius.circular(999),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 16, color: color),
            const SizedBox(width: 6),
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppText.label14.copyWith(color: color, fontSize: 13),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DrawerItem extends StatelessWidget {
  const _DrawerItem({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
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
              child: Icon(icon, size: 20, color: AppColors.wine700),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: AppText.label14),
                  Text(subtitle, style: AppText.caption11),
                ],
              ),
            ),
            const Icon(
              Icons.chevron_right_rounded,
              size: 18,
              color: AppColors.textTertiary,
            ),
          ],
        ),
      ),
    );
  }
}
