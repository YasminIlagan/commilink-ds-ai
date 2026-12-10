import 'dart:convert';

import 'package:flutter/services.dart' show rootBundle;

import 'ds_ai_api.dart';

/// Insights from the service, or the copy bundled with the app if it is offline.
class LoadedInsights {
  const LoadedInsights(this.data, {required this.isSavedCopy});
  final Insights data;
  final bool isSavedCopy;
}

Future<LoadedInsights> loadInsights() async {
  try {
    return LoadedInsights(await const DsAiApi().insights(), isSavedCopy: false);
  } catch (_) {
    // Any problem with the service (offline, waking up, odd reply): use the saved copy.
    final text =
        await rootBundle.loadString('ds/data/processed/insights.json');
    return LoadedInsights(
      Insights.fromMap(jsonDecode(text) as Map<String, dynamic>),
      isSavedCopy: true,
    );
  }
}
