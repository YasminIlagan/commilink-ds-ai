part of 'wallet_flow_screens.dart';

// =====================================================================
// Page 10 · Method & amount
// =====================================================================

class WalletAmountScreen extends StatefulWidget {
  const WalletAmountScreen({
    super.key,
    required this.type,
    this.initialAmount,
    this.doneLabel = 'Back to wallet',
  });

  final WalletFlowType type;
  final int? initialAmount;

  /// Text of the button on the success page.
  final String doneLabel;

  @override
  State<WalletAmountScreen> createState() => _WalletAmountScreenState();
}

class _WalletAmountScreenState extends State<WalletAmountScreen> {
  final _controller = TextEditingController();
  int _method = 0;
  String? _error;

  bool get _isTopUp => widget.type == WalletFlowType.topUp;
  List<WalletMethod> get _methods =>
      _isTopUp ? _topUpMethods : _withdrawMethods;
  int get _amount => int.tryParse(_controller.text) ?? 0;

  @override
  void initState() {
    super.initState();
    final initial = widget.initialAmount;
    if (initial != null && initial > 0) {
      final value = initial > kMaxTopUp ? kMaxTopUp : initial;
      _controller.text = '$value';
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _setAmount(int value) {
    _controller.value = TextEditingValue(
      text: '$value',
      selection: TextSelection.collapsed(offset: '$value'.length),
    );
    setState(() => _error = null);
  }

  void _continue() {
    final amount = _amount;
    final balance = AppState.instance.balance.value;
    String? error;

    if (amount < kMinAmount) {
      error = 'Minimum is ${formatPeso(kMinAmount)}';
    } else if (_isTopUp && amount > kMaxTopUp) {
      error = 'Maximum is ${formatPeso(kMaxTopUp)}';
    } else if (!_isTopUp && amount > balance) {
      error = 'You only have ${formatPeso(balance)} available';
    }

    if (error != null) {
      setState(() => _error = error);
      return;
    }

    FocusScope.of(context).unfocus();
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => WalletOtpScreen(
          type: widget.type,
          method: _methods[_method],
          amount: amount,
          doneLabel: widget.doneLabel,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final balance = AppState.instance.balance.value;

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            AppTopBar(title: _isTopUp ? 'Top up wallet' : 'Withdraw'),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(24, 4, 24, 24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _InfoNote(
                      icon: Icons.info_outline_rounded,
                      text: _isTopUp
                          ? 'MockPay is a simulation. No real money is used.'
                          : 'Withdrawals are simulated for now. No real money is sent.',
                    ),
                    const SizedBox(height: 20),
                    Text(
                      _isTopUp ? 'Pay with' : 'Withdraw to',
                      style: AppText.label14,
                    ),
                    const SizedBox(height: 12),
                    for (var i = 0; i < _methods.length; i++) ...[
                      _MethodTile(
                        method: _methods[i],
                        selected: i == _method,
                        onTap: () => setState(() => _method = i),
                      ),
                      const SizedBox(height: 10),
                    ],
                    const SizedBox(height: 10),
                    Text('Amount', style: AppText.label14),
                    const SizedBox(height: 8),
                    _buildAmountField(balance),
                    const SizedBox(height: 14),
                    _buildQuickAmounts(balance),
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
                label: 'Continue',
                icon: Icons.arrow_forward_rounded,
                onPressed: _continue,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAmountField(int balance) {
    final hasError = _error != null;
    final helper = _isTopUp
        ? 'Minimum ${formatPeso(kMinAmount)} · maximum ${formatPeso(kMaxTopUp)}'
        : 'Available ${formatPeso(balance)} · minimum ${formatPeso(kMinAmount)}';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          height: 64,
          padding: const EdgeInsets.symmetric(horizontal: 20),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: hasError ? AppColors.danger : AppColors.border,
              width: hasError ? 1.5 : 1,
            ),
          ),
          child: Row(
            children: [
              Text(
                '₱',
                style: AppText.heading24.copyWith(
                  color: AppColors.textSecondary,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: TextField(
                  controller: _controller,
                  keyboardType: TextInputType.number,
                  inputFormatters: [
                    FilteringTextInputFormatter.digitsOnly,
                    LengthLimitingTextInputFormatter(6),
                  ],
                  onChanged: (_) => setState(() => _error = null),
                  style: AppText.heading24,
                  cursorColor: AppColors.wine700,
                  decoration: InputDecoration(
                    hintText: '0',
                    hintStyle: AppText.heading24.copyWith(
                      color: AppColors.textTertiary,
                    ),
                    filled: false,
                    border: InputBorder.none,
                    enabledBorder: InputBorder.none,
                    focusedBorder: InputBorder.none,
                    isDense: true,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        Text(
          _error ?? helper,
          style: AppText.caption11.copyWith(
            color: hasError ? AppColors.danger : AppColors.textTertiary,
          ),
        ),
      ],
    );
  }

  Widget _buildQuickAmounts(int balance) {
    final List<int> values = _isTopUp
        ? [500, 1000, 5000, 10000]
        : [500, 1000, 5000].where((v) => v <= balance).toList();

    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        for (final v in values)
          _QuickChip(
            label: formatPeso(v),
            selected: _amount == v,
            onTap: () => _setAmount(v),
          ),
        if (!_isTopUp && balance >= kMinAmount)
          _QuickChip(
            label: 'All',
            selected: _amount == balance,
            onTap: () => _setAmount(balance),
          ),
      ],
    );
  }
}

class _QuickChip extends StatelessWidget {
  const _QuickChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? AppColors.wine700 : AppColors.surface,
      shape: StadiumBorder(
        side: selected
            ? BorderSide.none
            : const BorderSide(color: AppColors.border),
      ),
      child: InkWell(
        customBorder: const StadiumBorder(),
        onTap: onTap,
        child: Container(
          height: 40,
          padding: const EdgeInsets.symmetric(horizontal: 18),
          alignment: Alignment.center,
          child: Text(
            label,
            style: AppText.body14Medium.copyWith(
              color:
              selected ? AppColors.textOnBrand : AppColors.textSecondary,
            ),
          ),
        ),
      ),
    );
  }
}

class _MethodTile extends StatelessWidget {
  const _MethodTile({
    required this.method,
    required this.selected,
    required this.onTap,
  });

  final WalletMethod method;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: BorderSide(
          color: selected ? AppColors.wine700 : AppColors.border,
          width: selected ? 1.5 : 1,
        ),
      ),
      child: InkWell(
        customBorder: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
        ),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: AppColors.peach100,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(method.icon, size: 20, color: AppColors.wine700),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(method.name, style: AppText.label14),
                    Text(method.subtitle, style: AppText.caption11),
                  ],
                ),
              ),
              Container(
                width: 22,
                height: 22,
                decoration: BoxDecoration(
                  color: selected ? AppColors.wine700 : Colors.transparent,
                  shape: BoxShape.circle,
                  border: selected
                      ? null
                      : Border.all(color: AppColors.textTertiary, width: 1.5),
                ),
                child: selected
                    ? const Icon(
                  Icons.check_rounded,
                  size: 14,
                  color: AppColors.textOnBrand,
                )
                    : null,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _InfoNote extends StatelessWidget {
  const _InfoNote({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.peach100,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 20, color: AppColors.wine700),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              text,
              style: AppText.small12.copyWith(color: AppColors.wine700),
            ),
          ),
        ],
      ),
    );
  }
}
