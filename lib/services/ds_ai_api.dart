// Client for our Python service (api/main.py): /insights, /steps and /plan.
// Plain Dart on purpose (no Flutter imports), so it is easy to test.
import 'dart:convert';

import 'package:http/http.dart' as http;

/// Where the service runs. Default works on the Android emulator.
/// Real phone: flutter run --dart-define=DS_AI_URL=http://YOUR-LAPTOP-IP:8000
/// Web/desktop: flutter run --dart-define=DS_AI_URL=http://localhost:8000
const String dsAiUrl = String.fromEnvironment(
  'DS_AI_URL',
  defaultValue: 'http://10.0.2.2:8000',
);

const Duration _timeout = Duration(seconds: 6);

/// Price and delivery summary of one package tier (basic/standard/premium).
class TierStat {
  const TierStat({
    required this.count,
    required this.p25,
    required this.median,
    required this.p75,
    this.deliveryDays,
  });

  factory TierStat.fromMap(Map<String, dynamic> m) {
    final price = m['price_php'] as Map<String, dynamic>;
    return TierStat(
      count: (m['n'] as num).toInt(),
      p25: (price['p25'] as num).toDouble(),
      median: (price['median'] as num).toDouble(),
      p75: (price['p75'] as num).toDouble(),
      deliveryDays: (m['delivery_days_median'] as num?)?.toDouble(),
    );
  }

  final int count;
  final double p25;
  final double median;
  final double p75;
  final double? deliveryDays;
}

class CategoryInsight {
  const CategoryInsight({
    required this.share,
    required this.listings,
    required this.tiers,
    this.medianTrust,
  });

  factory CategoryInsight.fromMap(Map<String, dynamic> m) {
    final tiers = m['tiers'] as Map<String, dynamic>;
    return CategoryInsight(
      share: (m['share_of_listings'] as num).toDouble(),
      listings: (m['listings'] as num).toInt(),
      medianTrust: (m['median_trust'] as num?)?.toDouble(),
      tiers: {
        for (final e in tiers.entries)
          e.key: TierStat.fromMap(e.value as Map<String, dynamic>),
      },
    );
  }

  /// 0..1 share of all deduplicated listings.
  final double share;
  final int listings;
  final Map<String, TierStat> tiers;

  /// Median rating (out of 5) of the listings in this category, if known.
  final double? medianTrust;
}

class Insights {
  const Insights({
    required this.generated,
    required this.usdToPhp,
    required this.totalListings,
    required this.categories,
  });

  factory Insights.fromMap(Map<String, dynamic> m) {
    final cats = m['categories'] as Map<String, dynamic>;
    return Insights(
      generated: m['generated'] as String,
      usdToPhp: (m['usd_to_php'] as num).toDouble(),
      totalListings: (m['total_listings'] as num).toInt(),
      categories: {
        for (final e in cats.entries)
          e.key: CategoryInsight.fromMap(e.value as Map<String, dynamic>),
      },
    );
  }

  final String generated;
  final double usdToPhp;
  final int totalListings;
  final Map<String, CategoryInsight> categories;
}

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

class DsAiException implements Exception {
  const DsAiException(this.message);
  final String message;
  @override
  String toString() => message;
}

class DsAiApi {
  const DsAiApi({this.baseUrl = dsAiUrl});

  final String baseUrl;

  Future<dynamic> _decode(Future<http.Response> request) async {
    final http.Response response;
    try {
      response = await request.timeout(_timeout);
    } catch (_) {
      throw DsAiException('Cannot reach the service at $baseUrl');
    }
    if (response.statusCode != 200) {
      throw DsAiException('The service returned ${response.statusCode}');
    }
    return jsonDecode(utf8.decode(response.bodyBytes));
  }

  Future<Insights> insights() async {
    final body = await _decode(http.get(Uri.parse('$baseUrl/insights')));
    return Insights.fromMap(body as Map<String, dynamic>);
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
