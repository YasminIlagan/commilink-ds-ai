import 'package:flutter/material.dart';

import '../services/ds_ai_api.dart';
import '../services/insights_loader.dart';
import '../theme/app_colors.dart';
import '../theme/app_theme.dart';
import '../utils/format.dart';
import '../widgets/app_top_bar.dart';

/// Analytics from the Data Science pipeline (insights.json).
class MarketInsightsScreen extends StatefulWidget {
  const MarketInsightsScreen({super.key});

  @override
  State<MarketInsightsScreen> createState() => _MarketInsightsScreenState();
}

class _MarketInsightsScreenState extends State<MarketInsightsScreen> {
  static const Map<String, IconData> _categories = {
    'Design': Icons.brush_rounded,
    'Programming': Icons.code_rounded,
    'Video': Icons.movie_rounded,
    'Writing': Icons.article_rounded,
  };

  late final Future<LoadedInsights> _future = loadInsights();
  String _category = 'Design';

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            const AppTopBar(title: 'Market insights'),
            Expanded(
              child: FutureBuilder<LoadedInsights>(
                future: _future,
                builder: (context, snapshot) {
                  if (snapshot.hasError) {
                    return Center(
                      child: Text('Could not load insights.',
                          style: AppText.body14),
                    );
                  }
                  final loaded = snapshot.data;
                  if (loaded == null) {
                    return const Center(child: CircularProgressIndicator());
                  }
                  return _content(loaded);
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _content(LoadedInsights loaded) {
    final data = loaded.data;
    final category = data.categories[_category];

    return ListView(
      padding: const EdgeInsets.fromLTRB(24, 4, 24, 24),
      children: [
        _hero(data),
        const SizedBox(height: 16),
        Row(
          children: [
            for (final entry in _categories.entries) ...[
              Expanded(child: _categoryButton(entry.key, entry.value)),
              if (entry.key != _categories.keys.last) const SizedBox(width: 8),
            ],
          ],
        ),
        const SizedBox(height: 16),
        if (category != null) ..._categoryBody(category),
        const SizedBox(height: 6),
        _panel([
          Text('Share of listings', style: AppText.title16),
          const SizedBox(height: 4),
          Text(
            '"Other" is work outside the four categories.',
            style: AppText.caption11,
          ),
          const SizedBox(height: 10),
          for (final name in [..._categories.keys, 'Other'])
            _shareRow(name, data.categories[name]?.share ?? 0),
        ]),
        const SizedBox(height: 16),
        Text(
          'Source: Fiverr Gigs dataset (Ahad690, CC BY 4.0), '
          '${_thousands(data.totalListings)} deduplicated records. USD 1 = PHP '
          '${data.usdToPhp} (BSP). Updated ${data.generated}. '
          'Advertised prices, not Philippine market rates.',
          style: AppText.caption11,
        ),
      ],
    );
  }

  Widget _hero(Insights data) {
    return Container(
      width: double.infinity,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [AppColors.wine900, AppColors.wine700],
        ),
        borderRadius: BorderRadius.circular(24),
      ),
      child: Stack(
        children: [
          Positioned(
            right: -40,
            top: -40,
            child: Container(
              width: 140,
              height: 140,
              decoration: const BoxDecoration(
                shape: BoxShape.circle,
                color: Color(0x14FFFFFF),
              ),
            ),
          ),
          Positioned(
            right: 40,
            bottom: -70,
            child: Container(
              width: 120,
              height: 120,
              decoration: const BoxDecoration(
                shape: BoxShape.circle,
                color: Color(0x0FFFFFFF),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                    color: const Color(0x26FFFFFF),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.trending_up_rounded,
                          size: 14, color: AppColors.peach400),
                      const SizedBox(width: 6),
                      Text(
                        'Fiverr Gigs · ${_thousands(data.totalListings)} records',
                        style: AppText.caption11.copyWith(color: Colors.white),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                Text(
                  'What freelance work costs',
                  style: AppText.heading24.copyWith(color: Colors.white),
                ),
                const SizedBox(height: 8),
                Text(
                  'Typical advertised prices and delivery times for each '
                  'package tier, so clients and freelancers have a fair '
                  'reference before they book.',
                  style: AppText.small12.copyWith(
                    color: const Color(0xCCFFFFFF),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _categoryButton(String name, IconData icon) {
    final selected = name == _category;
    return InkWell(
      borderRadius: BorderRadius.circular(16),
      onTap: () => setState(() => _category = name),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 4),
        decoration: BoxDecoration(
          color: selected ? AppColors.wine700 : AppColors.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: selected ? AppColors.wine700 : AppColors.border,
          ),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              size: 20,
              color: selected ? Colors.white : AppColors.wine700,
            ),
            const SizedBox(height: 6),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                name,
                style: AppText.small12Medium.copyWith(
                  color: selected ? Colors.white : AppColors.textPrimary,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  List<Widget> _categoryBody(CategoryInsight category) {
    var top = 1.0;
    for (final t in category.tiers.values) {
      if (t.p75 > top) top = t.p75;
    }
    final rating = category.medianTrust;

    return [
      Row(
        children: [
          Expanded(child: _stat('${category.listings}', 'records')),
          const SizedBox(width: 8),
          Expanded(
            child: _stat(
              '${(category.share * 100).toStringAsFixed(1)}%',
              'of the sample',
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: _stat(
              rating == null ? '-' : rating.toStringAsFixed(2),
              'median rating',
            ),
          ),
        ],
      ),
      const SizedBox(height: 18),
      Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Text('Price by package', style: AppText.title16),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              'bar = middle half · line = median',
              textAlign: TextAlign.right,
              style: AppText.caption11,
            ),
          ),
        ],
      ),
      const SizedBox(height: 10),
      for (final entry in category.tiers.entries) ...[
        _tierCard(entry.key, entry.value, top),
        const SizedBox(height: 10),
      ],
    ];
  }

  Widget _stat(String value, String label) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(value, style: AppText.heading20),
          ),
          Text(label, style: AppText.caption11),
        ],
      ),
    );
  }

  Widget _tierCard(String name, TierStat t, double top) {
    Color pillColor = AppColors.peach100;
    Color pillText = AppColors.wine700;
    if (name == 'standard') {
      pillColor = AppColors.peach400;
      pillText = AppColors.wine900;
    } else if (name == 'premium') {
      pillColor = AppColors.wine700;
      pillText = Colors.white;
    }

    return _panel([
      Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: pillColor,
              borderRadius: BorderRadius.circular(999),
            ),
            child: Text(
              _capital(name),
              style: AppText.small12Medium.copyWith(color: pillText),
            ),
          ),
          if (t.deliveryDays != null)
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.schedule_rounded,
                    size: 14, color: AppColors.textSecondary),
                const SizedBox(width: 4),
                Text(
                  'usually ${t.deliveryDays!.round()} days',
                  style: AppText.small12,
                ),
              ],
            ),
        ],
      ),
      const SizedBox(height: 10),
      Text.rich(
        TextSpan(
          children: [
            TextSpan(
              text: formatPeso(t.median),
              style: AppText.heading24.copyWith(color: AppColors.wine700),
            ),
            TextSpan(text: '  median', style: AppText.small12),
          ],
        ),
      ),
      const SizedBox(height: 2),
      Text(
        'Middle half: ${formatPeso(t.p25)} to ${formatPeso(t.p75)} · '
        '${t.count} packages',
        style: AppText.small12,
      ),
      const SizedBox(height: 10),
      _rangeBar(t, top),
    ]);
  }

  /// A bar from the 25th to the 75th percentile, on the same scale per category.
  Widget _rangeBar(TierStat t, double top) {
    return LayoutBuilder(
      builder: (context, box) {
        final width = box.maxWidth;
        return ClipRRect(
          borderRadius: BorderRadius.circular(4),
          child: SizedBox(
            height: 8,
            child: Stack(
              children: [
                Container(color: AppColors.muted),
                Positioned(
                  left: width * (t.p25 / top),
                  width: width * ((t.p75 - t.p25) / top),
                  top: 0,
                  bottom: 0,
                  child: Container(color: AppColors.wine500),
                ),
                Positioned(
                  left: (width * (t.median / top) - 1)
                      .clamp(0.0, width - 2)
                      .toDouble(),
                  width: 2,
                  top: 0,
                  bottom: 0,
                  child: Container(color: AppColors.peach400),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _shareRow(String name, double share) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        children: [
          SizedBox(width: 92, child: Text(name, style: AppText.small12)),
          Expanded(
            child: LinearProgressIndicator(
              value: share,
              minHeight: 8,
              backgroundColor: AppColors.muted,
              color: AppColors.wine500,
            ),
          ),
          const SizedBox(width: 8),
          SizedBox(
            width: 38,
            child: Text(
              '${(share * 100).round()}%',
              textAlign: TextAlign.right,
              style: AppText.small12Medium,
            ),
          ),
        ],
      ),
    );
  }

  Widget _panel(List<Widget> children) => Container(
        width: double.infinity,
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: AppColors.border),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: children,
        ),
      );

  String _capital(String s) => s[0].toUpperCase() + s.substring(1);

  /// 1325 -> "1,325"
  String _thousands(int n) {
    final digits = n.toString();
    final buffer = StringBuffer();
    for (var i = 0; i < digits.length; i++) {
      if (i > 0 && (digits.length - i) % 3 == 0) buffer.write(',');
      buffer.write(digits[i]);
    }
    return buffer.toString();
  }
}
