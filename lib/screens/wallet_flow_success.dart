part of 'wallet_flow_screens.dart';

// =====================================================================
// Page 12 · Success
// =====================================================================

class WalletSuccessScreen extends StatelessWidget {
  const WalletSuccessScreen({
    super.key,
    required this.type,
    required this.method,
    required this.amount,
    required this.reference,
    required this.doneLabel,
  });

  final WalletFlowType type;
  final WalletMethod method;
  final int amount;
  final String reference;
  final String doneLabel;

  bool get _isTopUp => type == WalletFlowType.topUp;

  /// Back to the page before the amount screen (wallet or request).
  void _done(BuildContext context) {
    final nav = Navigator.of(context);
    nav.pop(); // success
    nav.pop(); // amount
  }

  @override
  Widget build(BuildContext context) {
    final balance = AppState.instance.balance.value;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop) _done(context);
      },
      child: Scaffold(
        body: SafeArea(
          child: Column(
            children: [
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(24, 40, 24, 24),
                  child: Column(
                    children: [
                      Container(
                        width: 128,
                        height: 128,
                        alignment: Alignment.center,
                        decoration: const BoxDecoration(
                          color: Color(0xFFDDF0E6),
                          shape: BoxShape.circle,
                        ),
                        child: Container(
                          width: 84,
                          height: 84,
                          decoration: const BoxDecoration(
                            color: Color(0xFF2F7D5B),
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.check_rounded,
                            size: 44,
                            color: Colors.white,
                          ),
                        ),
                      ),
                      const SizedBox(height: 20),
                      Text(
                        _isTopUp
                            ? 'Top-up successful'
                            : 'Withdrawal successful',
                        style: AppText.heading24,
                      ),
                      const SizedBox(height: 8),
                      Text(
                        _isTopUp
                            ? '${formatPeso(amount)}.00 was added to your CommiLink wallet.'
                            : '${formatPeso(amount)}.00 was sent to ${method.name} (simulated).',
                        textAlign: TextAlign.center,
                        style: AppText.body14.copyWith(
                          color: AppColors.textSecondary,
                        ),
                      ),
                      const SizedBox(height: 24),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(20),
                        decoration: BoxDecoration(
                          color: AppColors.surface,
                          borderRadius: BorderRadius.circular(24),
                          border: Border.all(color: AppColors.border),
                        ),
                        child: Column(
                          children: [
                            _ReceiptRow(
                              label: _isTopUp ? 'Paid with' : 'Sent to',
                              value: method.name,
                            ),
                            _ReceiptRow(
                              label: 'Amount',
                              value: '${formatPeso(amount)}.00',
                            ),
                            _ReceiptRow(label: 'Reference', value: reference),
                            _ReceiptRow(
                              label: 'Date',
                              value: shortDate(DateTime.now()),
                            ),
                            const Divider(color: AppColors.border, height: 24),
                            _ReceiptRow(
                              label: 'New balance',
                              value: '${formatPeso(balance)}.00',
                              bold: true,
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),
                      const _InfoNote(
                        icon: Icons.info_outline_rounded,
                        text:
                        'MockPay is a simulation. No real money was moved.',
                      ),
                    ],
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.fromLTRB(24, 16, 24, 16),
                decoration: const BoxDecoration(
                  color: AppColors.surface,
                  border: Border(top: BorderSide(color: AppColors.border)),
                ),
                child: CtaButton(
                  label: doneLabel,
                  icon: Icons.arrow_forward_rounded,
                  onPressed: () => _done(context),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ReceiptRow extends StatelessWidget {
  const _ReceiptRow({
    required this.label,
    required this.value,
    this.bold = false,
  });

  final String label;
  final String value;
  final bool bold;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: bold
                ? AppText.label14
                : AppText.body14.copyWith(color: AppColors.textSecondary),
          ),
          const SizedBox(width: 12),
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.right,
              overflow: TextOverflow.ellipsis,
              style: bold
                  ? AppText.title16.copyWith(color: AppColors.wine700)
                  : AppText.body14Medium,
            ),
          ),
        ],
      ),
    );
  }
}
