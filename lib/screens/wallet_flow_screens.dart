import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../data/app_state.dart';
import '../theme/app_colors.dart';
import '../theme/app_theme.dart';
import '../utils/format.dart';
import '../widgets/app_top_bar.dart';
import '../widgets/cta_button.dart';

enum WalletFlowType { topUp, withdraw }

/// Demo verification code (MockPay is a simulation).
const String kDemoOtp = '123456';
const int kMinAmount = 100;
const int kMaxTopUp = 50000;

class WalletMethod {
  const WalletMethod(this.name, this.subtitle, this.icon);

  final String name;
  final String subtitle;
  final IconData icon;
}

const List<WalletMethod> _topUpMethods = [
  WalletMethod(
    'MockPay Wallet',
    'Instant · simulated',
    Icons.account_balance_wallet_outlined,
  ),
  WalletMethod(
    'MockPay Bank Transfer',
    'BDO, BPI, Metrobank (simulated)',
    Icons.account_balance_outlined,
  ),
  WalletMethod(
    'MockPay Card',
    'Visa or Mastercard (simulated)',
    Icons.credit_card_outlined,
  ),
];

const List<WalletMethod> _withdrawMethods = [
  WalletMethod(
    'Bank transfer',
    'BDO, BPI, Metrobank (simulated)',
    Icons.account_balance_outlined,
  ),
  WalletMethod(
    'GCash',
    'E-wallet (simulated)',
    Icons.phone_android_rounded,
  ),
  WalletMethod(
    'Maya',
    'E-wallet (simulated)',
    Icons.account_balance_wallet_outlined,
  ),
];

/// Calls the database function that takes the money out of the wallet.
Future<void> _withdrawFromWallet(int amount, String method) async {
  try {
    await Supabase.instance.client.rpc(
      'mock_withdraw',
      params: {'p_amount': amount, 'p_method': method},
    );
    await AppState.instance.refresh();
  } on AppException {
    rethrow;
  } on PostgrestException catch (e) {
    throw AppException(e.message);
  } catch (_) {
    throw AppException(
      'Something went wrong. Check your internet connection and try again.',
    );
  }
}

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

// =====================================================================
// Page 11 · Verify code (demo code: 123456)
// =====================================================================

class WalletOtpScreen extends StatefulWidget {
  const WalletOtpScreen({
    super.key,
    required this.type,
    required this.method,
    required this.amount,
    required this.doneLabel,
  });

  final WalletFlowType type;
  final WalletMethod method;
  final int amount;
  final String doneLabel;

  @override
  State<WalletOtpScreen> createState() => _WalletOtpScreenState();
}

class _WalletOtpScreenState extends State<WalletOtpScreen> {
  final _controller = TextEditingController();
  final _focus = FocusNode();
  Timer? _timer;
  int _seconds = 30;
  bool _wrong = false;
  bool _busy = false;

  bool get _isTopUp => widget.type == WalletFlowType.topUp;

  @override
  void initState() {
    super.initState();
    _startTimer();
  }

  @override
  void dispose() {
    _timer?.cancel();
    _controller.dispose();
    _focus.dispose();
    super.dispose();
  }

  void _startTimer() {
    _timer?.cancel();
    _seconds = 30;
    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) return;
      setState(() {
        if (_seconds > 0) _seconds--;
      });
      if (_seconds == 0) t.cancel();
    });
  }

  void _toast(String text) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(text)));
  }

  void _fillDemoCode() {
    _controller.value = const TextEditingValue(
      text: kDemoOtp,
      selection: TextSelection.collapsed(offset: 6),
    );
    setState(() => _wrong = false);
  }

  void _resend() {
    setState(() {
      _wrong = false;
      _controller.clear();
      _startTimer();
    });
    _toast('Demo code sent again: $kDemoOtp');
  }

  Future<void> _verify() async {
    if (_controller.text != kDemoOtp) {
      setState(() => _wrong = true);
      return;
    }

    setState(() => _busy = true);
    try {
      if (_isTopUp) {
        await AppState.instance.topUp(widget.amount);
      } else {
        await _withdrawFromWallet(widget.amount, widget.method.name);
      }
      if (!mounted) return;

      final reference =
          'MP-${DateTime.now().millisecondsSinceEpoch % 100000000}';
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(
          builder: (_) => WalletSuccessScreen(
            type: widget.type,
            method: widget.method,
            amount: widget.amount,
            reference: reference,
            doneLabel: widget.doneLabel,
          ),
        ),
      );
    } on AppException catch (e) {
      _toast(e.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final name = AppState.instance.userName;

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            AppTopBar(title: _isTopUp ? 'Verify top-up' : 'Verify withdrawal'),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(
                        vertical: 22,
                        horizontal: 16,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.surface,
                        borderRadius: BorderRadius.circular(24),
                        border: Border.all(color: AppColors.border),
                      ),
                      child: Column(
                        children: [
                          Container(
                            width: 56,
                            height: 56,
                            decoration: const BoxDecoration(
                              color: AppColors.peach100,
                              shape: BoxShape.circle,
                            ),
                            child: Icon(
                              widget.method.icon,
                              size: 24,
                              color: AppColors.wine700,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            _isTopUp
                                ? 'Pay with ${widget.method.name}'
                                : 'Withdraw to ${widget.method.name}',
                            style: AppText.small12,
                          ),
                          const SizedBox(height: 4),
                          Text(
                            '${formatPeso(widget.amount)}.00',
                            style: AppText.heading24,
                          ),
                          const SizedBox(height: 4),
                          Text(
                            _isTopUp
                                ? 'To: CommiLink wallet · $name'
                                : 'From: CommiLink wallet · $name',
                            textAlign: TextAlign.center,
                            style: AppText.caption11,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 24),
                    Text('Enter the 6-digit code', style: AppText.heading20),
                    const SizedBox(height: 6),
                    Text(
                      'This is a demo, so no real SMS is sent. '
                          'Use the demo code below.',
                      style: AppText.small12,
                    ),
                    const SizedBox(height: 20),
                    _buildOtp(),
                    const SizedBox(height: 10),
                    if (_wrong)
                      Center(
                        child: Text(
                          'Incorrect code. Try again.',
                          style: AppText.small12.copyWith(
                            color: AppColors.danger,
                          ),
                        ),
                      ),
                    const SizedBox(height: 14),
                    Center(
                      child: GestureDetector(
                        onTap: _fillDemoCode,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.peach100,
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(
                                Icons.info_outline_rounded,
                                size: 14,
                                color: AppColors.wine700,
                              ),
                              const SizedBox(width: 6),
                              Text(
                                'Demo OTP: $kDemoOtp (tap to fill)',
                                style: AppText.caption11.copyWith(
                                  color: AppColors.wine700,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 18),
                    Center(
                      child: _seconds > 0
                          ? Text(
                        'Resend code in 0:${_seconds.toString().padLeft(2, '0')}',
                        style: AppText.small12,
                      )
                          : GestureDetector(
                        onTap: _resend,
                        child: Text(
                          'Resend code',
                          style: AppText.label14.copyWith(
                            color: AppColors.wine700,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            Container(
              padding: const EdgeInsets.fromLTRB(24, 16, 24, 12),
              decoration: const BoxDecoration(
                color: AppColors.surface,
                border: Border(top: BorderSide(color: AppColors.border)),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  CtaButton(
                    label: _busy
                        ? 'Verifying…'
                        : (_isTopUp
                        ? 'Verify & pay ${formatPeso(widget.amount)}'
                        : 'Verify & withdraw'),
                    icon: Icons.verified_user_outlined,
                    onPressed: (_controller.text.length == 6 && !_busy)
                        ? _verify
                        : null,
                  ),
                  const SizedBox(height: 4),
                  TextButton(
                    onPressed: _busy ? null : () => Navigator.of(context).pop(),
                    child: Text(
                      'Cancel',
                      style: AppText.label14.copyWith(
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildOtp() {
    final text = _controller.text;

    return GestureDetector(
      onTap: () => _focus.requestFocus(),
      child: SizedBox(
        height: 58,
        child: Stack(
          children: [
            IgnorePointer(
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  for (var i = 0; i < 6; i++) _otpBox(i, text),
                ],
              ),
            ),
            // Invisible field that receives the typing.
            Positioned.fill(
              child: TextField(
                controller: _controller,
                focusNode: _focus,
                autofocus: true,
                keyboardType: TextInputType.number,
                maxLength: 6,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                showCursor: false,
                enableInteractiveSelection: false,
                style: const TextStyle(color: Colors.transparent),
                cursorColor: Colors.transparent,
                decoration: const InputDecoration(
                  counterText: '',
                  filled: false,
                  border: InputBorder.none,
                  enabledBorder: InputBorder.none,
                  focusedBorder: InputBorder.none,
                ),
                onChanged: (_) => setState(() => _wrong = false),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _otpBox(int i, String text) {
    final filled = i < text.length;
    final active = i == text.length;

    return Container(
      width: 48,
      height: 58,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: _wrong
              ? AppColors.danger
              : (active ? AppColors.wine700 : AppColors.border),
          width: (active || _wrong) ? 1.8 : 1,
        ),
      ),
      child: filled
          ? Text(text[i], style: AppText.heading20)
          : (active
          ? Container(width: 2, height: 24, color: AppColors.wine700)
          : null),
    );
  }
}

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