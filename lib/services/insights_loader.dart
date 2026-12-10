import 'dart:convert';

import 'package:flutter/services.dart' show rootBundle;

import 'ds_ai_api.dart';

/// Insights produced by the Data Science pipeline (ds/), bundled with the app.
class LoadedInsights {
  const LoadedInsights(this.data, {required this.isSavedCopy});
  final Insights data;
  final bool isSavedCopy;
}

Future<LoadedInsights> loadInsights() async {
  final text = await rootBundle.loadString('ds/data/processed/insights.json');
  return LoadedInsights(
    Insights.fromMap(jsonDecode(text) as Map<String, dynamic>),
    isSavedCopy: false,
  );
}
