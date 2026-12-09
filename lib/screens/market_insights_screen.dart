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
  static const List<String> _categories = [
    'Design',
    'Programming',
    'Video',
    'Writing',
  ];

  late Future<LoadedInsights> _future = loadInsights();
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
        if (loaded.isSavedCopy) ...[
          _panel([
            Text(
              'Service offline. Showing the copy saved in the app.',
              style: AppText.small12,
            ),
            TextButton(
              onPressed: () => setState(() {
                _future = loadInsights();
              }),
              child: const Text('Try again'),
            ),
          ]),
          const SizedBox(height: 12),
        ],
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final c in _categories)
              ChoiceChip(
                label: Text(c),
                selected: c == _category,
                onSelected: (_) => setState(() => _category = c),
              ),
          ],
        ),
        const SizedBox(height: 16),
        if (category != null) ..._tiers(category),
        const SizedBox(height: 16),
        _panel([
          Text('Share of listings', style: AppText.title16),
          const SizedBox(height: 4),
          Text(
            '"Other" is work outside the four categories.',
            style: AppText.caption11,
          ),
          const SizedBox(height: 10),
          for (final name in [..._categories, 'Other'])
            _shareRow(name, data.categories[name]?.share ?? 0),
        ]),
        const SizedBox(height: 16),
        Text(
          'Source: Fiverr Gigs dataset (Ahad690, CC BY 4.0), '
          '${data.totalListings} deduplicated records. USD 1 = PHP '
          '${data.usdToPhp} (BSP). Updated ${data.generated}. '
          'Advertised prices, not Philippine market rates.',
          style: AppText.caption11,
        ),
      ],
    );
  }

  List<Widget> _tiers(CategoryInsight category) {
    var top = 1.0;
    for (final t in category.tiers.values) {
      if (t.p75 > top) top = t.p75;
    }

    return [
      Text(
        '${category.listings} records · price is the middle half (25th to 75th percentile)',
        style: AppText.small12,
      ),
      const SizedBox(height: 10),
      for (final entry in category.tiers.entries) ...[
        _panel([
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(_capital(entry.key), style: AppText.label14),
              if (entry.value.deliveryDays != null)
                Text(
                  'median ${entry.value.deliveryDays!.round()} days',
                  style: AppText.small12,
                ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            '${formatPeso(entry.value.p25)} – ${formatPeso(entry.value.p75)}',
            style: AppText.heading20.copyWith(color: AppColors.wine700),
          ),
          Text(
            'median ${formatPeso(entry.value.median)} · n = ${entry.value.count}',
            style: AppText.small12,
          ),
          const SizedBox(height: 8),
          _rangeBar(entry.value, top),
        ]),
        const SizedBox(height: 10),
      ],
    ];
  }

  /// A bar from the 25th to the 75th percentile, on the same scale per category.
  Widget _rangeBar(TierStat t, double top) {
    return LayoutBuilder(
      builder: (context, box) {
        final width = box.maxWidth;
        return SizedBox(
          height: 10,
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
                left: (width * (t.median / top) - 1).clamp(0.0, width - 2).toDouble(),
                width: 2,
                top: 0,
                bottom: 0,
                child: Container(color: AppColors.peach400),
              ),
            ],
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
}
