import 'package:flutter/material.dart';

import '../data/app_state.dart';
import '../theme/app_colors.dart';
import '../theme/app_theme.dart';
import '../utils/format.dart';
import '../widgets/app_top_bar.dart';
import 'wallet_flow_screens.dart';

/// Page 09 · Wallet (Figma node 8:446)
class WalletScreen extends StatelessWidget {
  const WalletScreen({super.key});

  static const int _previewCount = 4;

  void _toast(BuildContext context, String text) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(text)));
  }

  void _openTopUp(BuildContext context) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => const WalletAmountScreen(type: WalletFlowType.topUp),
      ),
    );
  }

  void _openWithdraw(BuildContext context) {
    if (AppState.instance.balance.value < kMinAmount) {
      _toast(context, 'You need at least ${formatPeso(kMinAmount)} to withdraw.');
      return;
    }
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => const WalletAmountScreen(type: WalletFlowType.withdraw),
      ),
    );
  }

  void _openAllActivity(BuildContext context) {
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => const _AllActivityScreen()),
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = AppState.instance;

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            const AppTopBar(title: 'Wallet'),
            Expanded(
              child: AnimatedBuilder(
                animation: Listenable.merge(
                  [state.balance, state.orders, state.transactions],
                ),
                builder: (context, _) {
                  final txns = state.transactions.value;
                  final shown = txns.take(_previewCount).toList();

                  return SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(24, 4, 24, 24),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _buildBalanceCard(context, state),
                        const SizedBox(height: 16),
                        Row(
                          children: [
                            Expanded(
                              child: state.profile.value?.isFreelancer == true
                                  ? _StatCard(
                                icon: Icons.south_west_rounded,
                                label: 'Earned this month',
                                value: formatPeso(state.earned),
                              )
                                  : _StatCard(
                                icon: Icons.north_east_rounded,
                                label: 'Spent this month',
                                value: formatPeso(state.spent),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: _StatCard(
                                icon: Icons.replay_rounded,
                                label: 'Refunded',
                                value: formatPeso(state.refunded),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 20),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text('Recent activity', style: AppText.title16),
                            if (txns.length > _previewCount)
                              InkWell(
                                borderRadius: BorderRadius.circular(8),
                                onTap: () => _openAllActivity(context),
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 6,
                                    vertical: 4,
                                  ),
                                  child: Text(
                                    'See all',
                                    style: AppText.small12Medium.copyWith(
                                      color: AppColors.wine700,
                                    ),
                                  ),
                                ),
                              ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        if (txns.isEmpty)
                          _buildEmpty()
                        else
                          _TxnList(txns: shown),
                      ],
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBalanceCard(BuildContext context, AppState state) {
    final held = state.held;
    final count = state.activeCount;

    return ClipRRect(
      borderRadius: BorderRadius.circular(28),
      child: Container(
        color: AppColors.wine900,
        padding: const EdgeInsets.all(22),
        child: Stack(
          children: [
            Positioned(
              right: -60,
              top: -80,
              child: Container(
                width: 200,
                height: 200,
                decoration: const BoxDecoration(
                  color: Color(0x1FFFFFFF),
                  shape: BoxShape.circle,
                ),
              ),
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Available balance',
                          style: AppText.small12.copyWith(
                            color: const Color(0xB8FFFFFF),
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '${formatPeso(state.balance.value)}.00',
                          style: AppText.heading24.copyWith(
                            color: AppColors.textOnBrand,
                          ),
                        ),
                      ],
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0x26FFFFFF),
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        'MockPay',
                        style: AppText.caption11.copyWith(
                          color: AppColors.textOnBrand,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0x1FFFFFFF),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.lock_outline_rounded,
                        size: 16,
                        color: AppColors.peach400,
                      ),
                      const SizedBox(width: 8),
                      Flexible(
                        child: Text(
                          count == 0
                              ? 'Nothing on hold right now'
                              : '${formatPeso(held)} on hold for '
                              '$count commission${count == 1 ? '' : 's'}',
                          style: AppText.small12.copyWith(
                            color: AppColors.textOnBrand,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: _CardButton(
                        label: 'Top up',
                        icon: Icons.add_rounded,
                        filled: true,
                        onTap: () => _openTopUp(context),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _CardButton(
                        label: 'Withdraw',
                        icon: Icons.north_east_rounded,
                        filled: false,
                        onTap: () => _openWithdraw(context),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmpty() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 32, horizontal: 24),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        children: [
          const Icon(
            Icons.receipt_long_outlined,
            size: 30,
            color: AppColors.textTertiary,
          ),
          const SizedBox(height: 10),
          Text('No activity yet', style: AppText.title16),
          const SizedBox(height: 4),
          Text(
            'Top-ups and held payments will show up here.',
            textAlign: TextAlign.center,
            style: AppText.small12,
          ),
        ],
      ),
    );
  }
}

/// "See all" page for the wallet history.
class _AllActivityScreen extends StatelessWidget {
  const _AllActivityScreen();

  @override
  Widget build(BuildContext context) {
    final state = AppState.instance;

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            const AppTopBar(title: 'All activity'),
            Expanded(
              child: AnimatedBuilder(
                animation: state.transactions,
                builder: (context, _) => SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(24, 4, 24, 24),
                  child: _TxnList(txns: state.transactions.value),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TxnList extends StatelessWidget {
  const _TxnList({required this.txns});

  final List<WalletTxn> txns;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        children: [
          for (var i = 0; i < txns.length; i++) ...[
            _TxnRow(txn: txns[i]),
            if (i < txns.length - 1)
              const Divider(color: AppColors.border, height: 1),
          ],
        ],
      ),
    );
  }
}

class _CardButton extends StatelessWidget {
  const _CardButton({
    required this.label,
    required this.icon,
    required this.filled,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final bool filled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final fg = filled ? AppColors.wine900 : AppColors.textOnBrand;

    return Material(
      color: filled ? AppColors.peach400 : Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: filled
            ? BorderSide.none
            : const BorderSide(color: Color(0x4DFFFFFF)),
      ),
      child: InkWell(
        customBorder: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
        ),
        onTap: onTap,
        child: SizedBox(
          height: 52,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 18, color: fg),
              const SizedBox(width: 8),
              Text(label, style: AppText.label14.copyWith(color: fg)),
            ],
          ),
        ),
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  const _StatCard({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: AppColors.peach100,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, size: 18, color: AppColors.wine700),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: AppText.caption11,
                  overflow: TextOverflow.ellipsis,
                ),
                Text(value, style: AppText.title16),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _TxnRow extends StatelessWidget {
  const _TxnRow({required this.txn});

  final WalletTxn txn;

  @override
  Widget build(BuildContext context) {
    final incoming = txn.amount > 0;
    final withdrawal = txn.title == 'Withdrawal';
    final sign = incoming ? '+' : '-';

    final IconData icon = incoming
        ? Icons.south_west_rounded
        : (withdrawal ? Icons.north_east_rounded : Icons.lock_outline_rounded);

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: incoming ? const Color(0xFFDDF0E6) : AppColors.peach100,
              shape: BoxShape.circle,
            ),
            child: Icon(
              icon,
              size: 18,
              color: incoming ? const Color(0xFF2F7D5B) : AppColors.wine700,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(txn.title, style: AppText.label14),
                Text(
                  '${txn.subtitle} · ${shortDate(txn.date)}',
                  style: AppText.caption11,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Text(
            '$sign${formatPeso(txn.amount.abs())}',
            style: AppText.label14.copyWith(
              color: incoming ? const Color(0xFF2F7D5B) : AppColors.textPrimary,
            ),
          ),
        ],
      ),
    );
  }
}