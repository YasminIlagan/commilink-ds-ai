// Demo build for the DS + AI submission (APK / Release).
// Opens a small launcher with the two features from our videos, without
// Supabase sign-in:
//   Market Insights  (Data Science)  works offline from the bundled insights.json
//   Project Planner  (A* search)     needs the planner service (api/main.py)
//
//   flutter run -t lib/commilink_demo.dart
//   flutter build apk --release -t lib/commilink_demo.dart
import 'package:flutter/material.dart';

import 'screens/market_insights_screen.dart';
import 'screens/project_planner_screen.dart';
import 'theme/app_colors.dart';
import 'theme/app_theme.dart';

void main() => runApp(const CommiLinkDemoApp());

class CommiLinkDemoApp extends StatelessWidget {
  const CommiLinkDemoApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'CommiLink DS + AI demo',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      home: const _DemoHome(),
    );
  }
}

class _DemoHome extends StatelessWidget {
  const _DemoHome();

  void _open(BuildContext context, Widget screen) {
    Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => screen));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                'CommiLink',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 32,
                  fontWeight: FontWeight.w700,
                  color: AppColors.wine700,
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                'DS + AI demo build',
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 32),
              FilledButton(
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.wine700,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                ),
                onPressed: () => _open(context, const MarketInsightsScreen()),
                child: const Text('Market Insights (Data Science)'),
              ),
              const SizedBox(height: 12),
              FilledButton(
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.wine700,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                ),
                onPressed: () => _open(context, const ProjectPlannerScreen()),
                child: const Text('Project Planner (A* search)'),
              ),
              const SizedBox(height: 24),
              const Text(
                'Market Insights works offline. Project Planner needs the '
                'planner service from the repo (see README).',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 12),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
