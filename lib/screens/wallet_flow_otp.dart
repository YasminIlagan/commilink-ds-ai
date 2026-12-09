part of 'wallet_flow_screens.dart';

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
