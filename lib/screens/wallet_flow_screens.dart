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

part 'wallet_flow_amount.dart';
part 'wallet_flow_otp.dart';
part 'wallet_flow_success.dart';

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
