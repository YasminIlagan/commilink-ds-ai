// Client for the planner service (api/main.py): /steps and /plan.
// Plain Dart on purpose (no Flutter imports), so it is easy to test.
import 'dart:convert';

import 'package:http/http.dart' as http;

/// Where the service runs. Default works on the Android emulator.
/// Real phone: flutter run --dart-define=PLANNER_URL=http://YOUR-LAPTOP-IP:8000
/// Web/desktop: flutter run --dart-define=PLANNER_URL=http://localhost:8000
const String plannerUrl = String.fromEnvironment(
  'PLANNER_URL',
  defaultValue: 'http://10.0.2.2:8000',
);

// The hosted planner sleeps when idle, so the first request can take a while.
const Duration _timeout = Duration(seconds: 75);

/// One chosen listing in a plan.
class PlanStep {
  const PlanStep({
    required this.step,
    required this.title,
    required this.tier,
    required this.price,
    required this.days,
    required this.trust,
    required this.reviewCount,
  });

  factory PlanStep.fromMap(Map<String, dynamic> m) => PlanStep(
        step: m['step'] as String,
        title: m['title'] as String,
        tier: m['tier'] as String,
        price: (m['price'] as num).toDouble(),
        days: (m['days'] as num).toInt(),
        trust: (m['trust'] as num).toDouble(),
        reviewCount: (m['review_count'] as num).toInt(),
      );

  final String step;
  final String title;
  final String tier;
  final double price;
  final int days;
  final double trust;
  final int reviewCount;
}

class PlanResult {
  const PlanResult({
    required this.found,
    required this.steps,
    this.reason,
    this.totalPrice = 0,
    this.totalDays = 0,
    this.expanded = 0,
  });

  factory PlanResult.fromMap(Map<String, dynamic> m) => PlanResult(
        found: m['found'] as bool,
        reason: m['reason'] as String?,
        totalPrice: ((m['total_price'] ?? 0) as num).toDouble(),
        totalDays: ((m['total_days'] ?? 0) as num).toInt(),
        expanded: ((m['expanded'] ?? 0) as num).toInt(),
        steps: [
          for (final s in (m['steps'] ?? const []) as List)
            PlanStep.fromMap(s as Map<String, dynamic>),
        ],
      );

  final bool found;
  final String? reason;
  final double totalPrice;
  final int totalDays;
  final int expanded;
  final List<PlanStep> steps;
}

class PlannerException implements Exception {
  const PlannerException(this.message);
  final String message;
  @override
  String toString() => message;
}

class PlannerApi {
  const PlannerApi({this.baseUrl = plannerUrl});

  final String baseUrl;

  Future<dynamic> _decode(Future<http.Response> request) async {
    final http.Response response;
    try {
      response = await request.timeout(_timeout);
    } catch (_) {
      throw PlannerException('Cannot reach the service at $baseUrl');
    }
    if (response.statusCode != 200) {
      throw PlannerException('The service returned ${response.statusCode}');
    }
    return jsonDecode(utf8.decode(response.bodyBytes));
  }

  /// Kinds of work the planner can plan, e.g. "Logo Design".
  Future<List<String>> steps() async {
    final body = await _decode(http.get(Uri.parse('$baseUrl/steps')));
    return (body as List).cast<String>();
  }

  Future<PlanResult> plan({
    required List<String> steps,
    required num budget,
    required int deadline,
  }) async {
    final body = await _decode(http.post(
      Uri.parse('$baseUrl/plan'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({
        'steps': steps,
        'budget': budget,
        'deadline': deadline,
      }),
    ));
    return PlanResult.fromMap(body as Map<String, dynamic>);
  }
}
