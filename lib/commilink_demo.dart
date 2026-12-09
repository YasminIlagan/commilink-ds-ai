// Opens the Project Planner directly, without Supabase sign-in.
// Start the planner service first (see README), then:
//   flutter run -t lib/commilink_demo.dart
// The app reaches the service at http://10.0.2.2:8000 on the Android emulator.
// Use --dart-define=PLANNER_URL=http://<laptop-ip>:8000 on a real phone.
import 'package:flutter/material.dart';

import 'screens/project_planner_screen.dart';
import 'theme/app_theme.dart';

void main() => runApp(const PlannerDemoApp());

class PlannerDemoApp extends StatelessWidget {
  const PlannerDemoApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'CommiLink Project Planner',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      home: const ProjectPlannerScreen(),
    );
  }
}
