import 'package:flutter/material.dart';

import '../services/planner_api.dart';
import '../theme/app_colors.dart';
import '../theme/app_theme.dart';
import '../utils/format.dart';
import '../widgets/app_top_bar.dart';
import '../widgets/cta_button.dart';

// Only the planner needs exact package totals. Leave the host app unchanged.
String _planPrice(double amount) {
  final cents = (amount * 100).round();
  final fraction = (cents % 100).toString().padLeft(2, '0');
  return '${formatPeso(cents ~/ 100)}.$fraction';
}

/// Project Planner: the service runs A* and returns the cheapest trusted plan.
class ProjectPlannerScreen extends StatefulWidget {
  const ProjectPlannerScreen({super.key});

  @override
  State<ProjectPlannerScreen> createState() => _ProjectPlannerScreenState();
}

class _ProjectPlannerScreenState extends State<ProjectPlannerScreen> {
  static const int _maxSteps = 6;
  static const _api = PlannerApi();

  final _formKey = GlobalKey<FormState>();
  final _budget = TextEditingController(text: '20000');
  final _deadline = TextEditingController(text: '7');

  /// Steps in the order they will be done.
  final List<String> _steps = [];
  List<String> _options = [];
  PlanResult? _result;
  String? _error;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _loadOptions();
  }

  @override
  void dispose() {
    _budget.dispose();
    _deadline.dispose();
    super.dispose();
  }

  Future<void> _loadOptions() async {
    setState(() => _error = null);
    try {
      final options = await _api.steps();
      if (mounted) setState(() => _options = options);
    } on PlannerException catch (e) {
      if (mounted) setState(() => _error = e.message);
    }
  }

  Future<void> _plan() async {
    if (!_formKey.currentState!.validate()) return;
    if (_steps.isEmpty) {
      setState(() => _error = 'Add at least one step.');
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
      _result = null;
    });
    try {
      final result = await _api.plan(
        steps: List.of(_steps),
        budget: num.parse(_budget.text.trim()),
        deadline: int.parse(_deadline.text.trim()),
      );
      if (mounted) setState(() => _result = result);
    } on PlannerException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            const AppTopBar(title: 'Project planner'),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(24, 4, 24, 24),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'List the work in order. We look for the cheapest plan '
                        'that fits your budget and deadline. Sample Fiverr packages '
                        'need at least 5 reviews and a weighted rating of 4.5 or higher.',
                        style: AppText.small12,
                      ),
                      const SizedBox(height: 12),
                      ..._stepList(),
                      const SizedBox(height: 12),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: _numberField(
                              'Budget (PHP)',
                              _budget,
                              (v) {
                                final n = num.tryParse(v);
                                return n != null && n.isFinite && n > 0
                                    ? null
                                    : 'Enter an amount';
                              },
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: _numberField(
                              'Deadline (days)',
                              _deadline,
                              (v) {
                                final n = int.tryParse(v) ?? 0;
                                return n >= 1 && n <= 60 ? null : '1 – 60 days';
                              },
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      CtaButton(
                        label: _busy ? 'Planning…' : 'Plan project',
                        icon: Icons.route_rounded,
                        onPressed: _busy ? null : _plan,
                      ),
                      if (_error != null) ...[
                        const SizedBox(height: 12),
                        Text(
                          _error!,
                          style: AppText.small12
                              .copyWith(color: AppColors.danger),
                        ),
                        if (_options.isEmpty)
                          TextButton(
                            onPressed: _loadOptions,
                            child: const Text('Try again'),
                          ),
                      ],
                      if (_result != null) ..._results(_result!),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  List<Widget> _stepList() {
    return [
      for (var i = 0; i < _steps.length; i++)
        ListTile(
          contentPadding: EdgeInsets.zero,
          dense: true,
          leading: CircleAvatar(
            radius: 14,
            backgroundColor: AppColors.peach100,
            child: Text('${i + 1}', style: AppText.small12Medium),
          ),
          title: Text(_steps[i], style: AppText.body14),
          trailing: IconButton(
            icon: const Icon(Icons.close_rounded, size: 18),
            tooltip: 'Remove step',
            onPressed: _busy
                ? null
                : () => setState(() {
                      _steps.removeAt(i);
                      _result = null;
                      _error = null;
                    }),
          ),
        ),
      if (_steps.length < _maxSteps)
        PopupMenuButton<String>(
          enabled: !_busy && _options.isNotEmpty,
          onSelected: (v) => setState(() {
            _steps.add(v);
            _result = null;
            _error = null;
          }),
          itemBuilder: (_) => [
            for (final o in _options) PopupMenuItem(value: o, child: Text(o)),
          ],
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppColors.border),
            ),
            child: Row(
              children: [
                const Icon(Icons.add_rounded,
                    size: 18, color: AppColors.wine700),
                const SizedBox(width: 8),
                Text('Add step', style: AppText.label14),
              ],
            ),
          ),
        ),
    ];
  }

  Widget _numberField(
    String label,
    TextEditingController controller,
    String? Function(String) check,
  ) {
    return TextFormField(
      controller: controller,
      enabled: !_busy,
      keyboardType: TextInputType.numberWithOptions(decimal: controller == _budget),
      onChanged: (_) {
        if (_result != null || (_error != null && _options.isNotEmpty)) {
          setState(() {
            _result = null;
            _error = null;
          });
        }
      },
      style: AppText.body14,
      validator: (v) => check((v ?? '').trim()),
      decoration: InputDecoration(
        labelText: label,
        filled: true,
        fillColor: AppColors.surface,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(16)),
      ),
    );
  }

  List<Widget> _results(PlanResult r) {
    return [
      const SizedBox(height: 20),
      if (!r.found)
        _panel([
          Text('No plan found', style: AppText.title16),
          const SizedBox(height: 4),
          Text(
            'Try a bigger budget or a longer deadline. (${r.reason ?? ''})',
            style: AppText.small12,
          ),
        ])
      else ...[
        Text(
          '${_planPrice(r.totalPrice)} · ${r.totalDays} days in total',
          style: AppText.heading20.copyWith(color: AppColors.wine700),
        ),
        const SizedBox(height: 10),
        for (final s in r.steps) ...[
          _panel([
            Text(s.step, style: AppText.label14),
            Text(s.title, style: AppText.small12),
            const SizedBox(height: 6),
            Text(
              '${s.tier} · ${_planPrice(s.price)} · ${s.days} days · '
              'weighted rating ${s.trust.toStringAsFixed(2)} (${s.reviewCount} reviews)',
              style: AppText.small12Medium,
            ),
          ]),
          const SizedBox(height: 10),
        ],
        Text(
          'These are sample listings from the Fiverr dataset, not CommiLink '
          'freelancers. A* explored ${r.expanded} partial plans.',
          style: AppText.caption11,
        ),
      ],
    ];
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
}
