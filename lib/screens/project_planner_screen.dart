import 'package:flutter/material.dart';

import '../services/planner_api.dart';
import '../theme/app_colors.dart';
import '../theme/app_theme.dart';
import '../utils/format.dart';
import '../widgets/app_top_bar.dart';
import '../widgets/cta_button.dart';

/// Exact peso amount with centavos, e.g. ₱6,731.44.
String _planPrice(double amount) {
  final cents = (amount * 100).round();
  final fraction = (cents % 100).toString().padLeft(2, '0');
  return '${formatPeso(cents ~/ 100)}.$fraction';
}

String _days(int n) => n == 1 ? '1 day' : '$n days';

/// An icon for each kind of work the planner knows.
IconData _iconFor(String step) {
  final s = step.toLowerCase();
  if (s.contains('logo')) return Icons.brush_rounded;
  if (s.contains('brand')) return Icons.palette_rounded;
  if (s.contains('packaging')) return Icons.inventory_2_rounded;
  if (s.contains('social media')) return Icons.photo_library_rounded;
  if (s.contains('website')) return Icons.language_rounded;
  if (s.contains('chatbot')) return Icons.forum_rounded;
  if (s.contains('trading')) return Icons.show_chart_rounded;
  if (s.contains('ai ')) return Icons.smart_toy_rounded;
  if (s.contains('software')) return Icons.code_rounded;
  if (s.contains('explainer')) return Icons.play_circle_outline_rounded;
  if (s.contains('video')) return Icons.video_library_rounded;
  if (s.contains('resume')) return Icons.description_rounded;
  if (s.contains('article') || s.contains('blog')) return Icons.article_rounded;
  return Icons.work_outline_rounded;
}

const _onBrandSoft = Color(0xB8FFFFFF);
const _glass = Color(0x1FFFFFFF);
const _glassStrong = Color(0x26FFFFFF);

/// Project Planner: the planner service runs A* and returns the cheapest
/// trusted plan that fits the client's budget and deadline.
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

  /// Tasks in the order they will be done.
  final List<String> _steps = [];
  List<String> _options = [];
  PlanResult? _result;
  String? _error;
  bool _busy = false;

  // The budget and deadline the current result was planned with.
  double _plannedBudget = 0;
  int _plannedDeadline = 0;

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

  void _clearResult() {
    if (_result != null || (_error != null && _options.isNotEmpty)) {
      setState(() {
        _result = null;
        _error = null;
      });
    }
  }

  Future<void> _plan() async {
    FocusScope.of(context).unfocus();
    if (!_formKey.currentState!.validate()) return;
    if (_steps.isEmpty) {
      setState(() => _error = 'Add at least one task.');
      return;
    }
    final budget = num.parse(_budget.text.trim());
    final deadline = int.parse(_deadline.text.trim());
    setState(() {
      _busy = true;
      _error = null;
      _result = null;
    });
    try {
      final result = await _api.plan(
        steps: List.of(_steps),
        budget: budget,
        deadline: deadline,
      );
      if (mounted) {
        setState(() {
          _result = result;
          _plannedBudget = budget.toDouble();
          _plannedDeadline = deadline;
        });
      }
    } on PlannerException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _pickTask() async {
    final available = _options.where((o) => !_steps.contains(o)).toList();
    final picked = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: AppColors.surface,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (context) => _TaskPicker(options: available),
    );
    if (picked != null && mounted) {
      setState(() {
        _steps.add(picked);
        _result = null;
        _error = null;
      });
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
                padding: const EdgeInsets.fromLTRB(20, 4, 20, 32),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const _IntroCard(),
                      const SizedBox(height: 24),
                      _SectionLabel(
                        title: 'Your tasks',
                        trailing: '${_steps.length} of $_maxSteps · done in order',
                      ),
                      const SizedBox(height: 10),
                      _taskList(),
                      const SizedBox(height: 24),
                      const _SectionLabel(title: 'Budget and deadline'),
                      const SizedBox(height: 10),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: _numberField(
                              label: 'Budget',
                              controller: _budget,
                              icon: Icons.payments_rounded,
                              prefix: '₱ ',
                              decimal: true,
                              check: (v) {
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
                              label: 'Deadline',
                              controller: _deadline,
                              icon: Icons.calendar_month_rounded,
                              suffix: ' days',
                              decimal: false,
                              check: (v) {
                                final n = int.tryParse(v) ?? 0;
                                return n >= 1 && n <= 60 ? null : '1 to 60 days';
                              },
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 20),
                      CtaButton(
                        label: _busy ? 'Planning…' : 'Plan project',
                        icon: Icons.route_rounded,
                        onPressed: _busy ? null : _plan,
                      ),
                      if (_error != null) ...[
                        const SizedBox(height: 14),
                        _ErrorNote(
                          message: _error!,
                          onRetry: _options.isEmpty ? _loadOptions : null,
                        ),
                      ],
                      AnimatedSwitcher(
                        duration: const Duration(milliseconds: 350),
                        switchInCurve: Curves.easeOutCubic,
                        transitionBuilder: (child, animation) => FadeTransition(
                          opacity: animation,
                          child: SlideTransition(
                            position: Tween<Offset>(
                              begin: const Offset(0, 0.04),
                              end: Offset.zero,
                            ).animate(animation),
                            child: child,
                          ),
                        ),
                        child: _result == null
                            ? const SizedBox.shrink()
                            : Padding(
                                key: ValueKey(_result),
                                padding: const EdgeInsets.only(top: 28),
                                child: _result!.found
                                    ? _PlanView(
                                        result: _result!,
                                        budget: _plannedBudget,
                                        deadline: _plannedDeadline,
                                      )
                                    : _NoPlanCard(
                                        budget: _plannedBudget,
                                        deadline: _plannedDeadline,
                                        reason: _result!.reason,
                                      ),
                              ),
                      ),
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

  Widget _taskList() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(16, 8, 8, 8),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        children: [
          if (_steps.isEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(0, 12, 8, 4),
              child: Text(
                'No tasks yet. Add the work you need, in the order it should happen.',
                style: AppText.small12,
              ),
            ),
          for (var i = 0; i < _steps.length; i++)
            _TaskRow(
              index: i,
              name: _steps[i],
              isLast: i == _steps.length - 1,
              onRemove: _busy
                  ? null
                  : () => setState(() {
                        _steps.removeAt(i);
                        _result = null;
                        _error = null;
                      }),
            ),
          if (_steps.length < _maxSteps)
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton.icon(
                onPressed: !_busy && _options.isNotEmpty ? _pickTask : null,
                style: TextButton.styleFrom(
                  foregroundColor: AppColors.wine700,
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
                  textStyle: AppText.label14,
                ),
                icon: const Icon(Icons.add_rounded, size: 20),
                label: const Text('Add task'),
              ),
            ),
        ],
      ),
    );
  }

  Widget _numberField({
    required String label,
    required TextEditingController controller,
    required IconData icon,
    required bool decimal,
    required String? Function(String) check,
    String? prefix,
    String? suffix,
  }) {
    return TextFormField(
      controller: controller,
      enabled: !_busy,
      keyboardType: TextInputType.numberWithOptions(decimal: decimal),
      onChanged: (_) => _clearResult(),
      style: AppText.title16,
      validator: (v) => check((v ?? '').trim()),
      decoration: InputDecoration(
        labelText: label,
        labelStyle: AppText.small12Medium,
        prefixIcon: Icon(icon, size: 20, color: AppColors.wine500),
        prefixText: prefix,
        prefixStyle: AppText.title16,
        suffixText: suffix,
        suffixStyle: AppText.small12Medium,
        filled: true,
        fillColor: AppColors.surface,
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 16),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: const BorderSide(color: AppColors.border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: const BorderSide(color: AppColors.wine500, width: 1.5),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: const BorderSide(color: AppColors.danger),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: const BorderSide(color: AppColors.danger, width: 1.5),
        ),
        disabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: const BorderSide(color: AppColors.border),
        ),
      ),
    );
  }
}

/// Dark wine card at the top that says what the planner does.
class _IntroCard extends StatelessWidget {
  const _IntroCard();

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(28),
      child: Container(
        width: double.infinity,
        color: AppColors.wine900,
        padding: const EdgeInsets.all(22),
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            const Positioned(right: -70, top: -90, child: _Circle(size: 210)),
            const Positioned(right: 40, bottom: -70, child: _Circle(size: 110)),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const _Pill(icon: Icons.auto_awesome_rounded, label: 'A* search'),
                const SizedBox(height: 14),
                Text(
                  'Plan your whole project',
                  style: AppText.heading20.copyWith(color: AppColors.textOnBrand),
                ),
                const SizedBox(height: 6),
                Text(
                  'List the work in order, set your budget and deadline. '
                  'We find the cheapest set of trusted packages that fits both.',
                  style: AppText.small12.copyWith(color: _onBrandSoft),
                ),
                const SizedBox(height: 14),
                const Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    _Pill(icon: Icons.star_rounded, label: 'Rated 4.5 or higher'),
                    _Pill(icon: Icons.verified_rounded, label: '5+ reviews'),
                  ],
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _Circle extends StatelessWidget {
  const _Circle({required this.size});
  final double size;

  @override
  Widget build(BuildContext context) => Container(
        width: size,
        height: size,
        decoration: const BoxDecoration(color: _glass, shape: BoxShape.circle),
      );
}

class _Pill extends StatelessWidget {
  const _Pill({required this.icon, required this.label});
  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: _glassStrong,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: AppColors.peach400),
          const SizedBox(width: 6),
          Text(label, style: AppText.caption11.copyWith(color: AppColors.textOnBrand)),
        ],
      ),
    );
  }
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel({required this.title, this.trailing});
  final String title;
  final String? trailing;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Expanded(child: Text(title, style: AppText.title16)),
        if (trailing != null) Text(trailing!, style: AppText.caption11),
      ],
    );
  }
}

/// One numbered task, joined to the next by a thin line.
class _TaskRow extends StatelessWidget {
  const _TaskRow({
    required this.index,
    required this.name,
    required this.isLast,
    required this.onRemove,
  });

  final int index;
  final String name;
  final bool isLast;
  final VoidCallback? onRemove;

  @override
  Widget build(BuildContext context) {
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            width: 32,
            child: Column(
              children: [
                const SizedBox(height: 10),
                Container(
                  width: 28,
                  height: 28,
                  alignment: Alignment.center,
                  decoration: const BoxDecoration(
                    color: AppColors.wine700,
                    shape: BoxShape.circle,
                  ),
                  child: Text(
                    '${index + 1}',
                    style: AppText.small12Medium.copyWith(color: AppColors.textOnBrand),
                  ),
                ),
                Expanded(
                  child: Container(
                    width: 2,
                    color: isLast ? Colors.transparent : AppColors.border,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Row(
                children: [
                  Icon(_iconFor(name), size: 18, color: AppColors.wine500),
                  const SizedBox(width: 8),
                  Expanded(child: Text(name, style: AppText.body14Medium)),
                  IconButton(
                    icon: const Icon(Icons.close_rounded, size: 18),
                    color: AppColors.textTertiary,
                    tooltip: 'Remove task',
                    onPressed: onRemove,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Bottom sheet listing the kinds of work the planner can plan.
class _TaskPicker extends StatelessWidget {
  const _TaskPicker({required this.options});
  final List<String> options;

  @override
  Widget build(BuildContext context) {
    final maxHeight = MediaQuery.of(context).size.height * 0.75;
    return SafeArea(
      child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: maxHeight),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                margin: const EdgeInsets.only(top: 10, bottom: 14),
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: AppColors.border,
                  borderRadius: BorderRadius.circular(999),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 0, 24, 4),
              child: Text('Add a task', style: AppText.heading20),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 0, 24, 12),
              child: Text(
                'Kinds of work with enough trusted sellers to plan with.',
                style: AppText.small12,
              ),
            ),
            Flexible(
              child: ListView.builder(
                shrinkWrap: true,
                padding: const EdgeInsets.fromLTRB(12, 0, 12, 16),
                itemCount: options.length,
                itemBuilder: (context, i) => ListTile(
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                  leading: Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: AppColors.peach100,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(_iconFor(options[i]), size: 20, color: AppColors.wine700),
                  ),
                  title: Text(options[i], style: AppText.body14Medium),
                  trailing: const Icon(Icons.add_rounded, color: AppColors.wine500),
                  onTap: () => Navigator.of(context).pop(options[i]),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ErrorNote extends StatelessWidget {
  const _ErrorNote({required this.message, this.onRetry});
  final String message;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(14, 10, 6, 10),
      decoration: BoxDecoration(
        color: AppColors.dangerBg,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          const Icon(Icons.error_outline_rounded, size: 18, color: AppColors.danger),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              message,
              style: AppText.small12Medium.copyWith(color: AppColors.danger),
            ),
          ),
          if (onRetry != null)
            TextButton(onPressed: onRetry, child: const Text('Try again')),
        ],
      ),
    );
  }
}

/// The cheapest plan: a summary card, then one card per task on a timeline.
class _PlanView extends StatelessWidget {
  const _PlanView({
    required this.result,
    required this.budget,
    required this.deadline,
  });

  final PlanResult result;
  final double budget;
  final int deadline;

  @override
  Widget build(BuildContext context) {
    // Tasks run one after another, so each starts the day after the last ends.
    final ranges = <String>[];
    var end = 0;
    for (final s in result.steps) {
      final start = end + 1;
      end += s.days;
      ranges.add(start == end ? 'Day $start' : 'Days $start–$end');
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _SummaryCard(result: result, budget: budget, deadline: deadline),
        const SizedBox(height: 24),
        const _SectionLabel(title: 'Your plan'),
        const SizedBox(height: 10),
        for (var i = 0; i < result.steps.length; i++)
          _PackageCard(
            index: i,
            step: result.steps[i],
            dayRange: ranges[i],
            isLast: i == result.steps.length - 1,
          ),
        const SizedBox(height: 8),
        Text(
          'Sample packages from the Fiverr Gigs dataset, not CommiLink freelancers.',
          style: AppText.caption11,
        ),
      ],
    );
  }
}

class _SummaryCard extends StatelessWidget {
  const _SummaryCard({
    required this.result,
    required this.budget,
    required this.deadline,
  });

  final PlanResult result;
  final double budget;
  final int deadline;

  @override
  Widget build(BuildContext context) {
    final left = (budget - result.totalPrice).clamp(0, double.infinity).toDouble();
    return ClipRRect(
      borderRadius: BorderRadius.circular(28),
      child: Container(
        width: double.infinity,
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [AppColors.ctaTop, AppColors.wine900],
          ),
        ),
        padding: const EdgeInsets.all(22),
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            const Positioned(right: -60, top: -80, child: _Circle(size: 190)),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(Icons.check_circle_rounded, size: 18, color: AppColors.peach400),
                    const SizedBox(width: 8),
                    Text(
                      'Cheapest plan that fits',
                      style: AppText.small12Medium.copyWith(color: _onBrandSoft),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                TweenAnimationBuilder<double>(
                  tween: Tween<double>(begin: 0.0, end: result.totalPrice),
                  duration: const Duration(milliseconds: 700),
                  curve: Curves.easeOutCubic,
                  builder: (context, value, _) => Text(
                    _planPrice(value),
                    style: AppText.display32.copyWith(color: AppColors.textOnBrand),
                  ),
                ),
                Text(
                  '${result.steps.length} task${result.steps.length == 1 ? '' : 's'} · '
                  '${_days(result.totalDays)} in total',
                  style: AppText.small12.copyWith(color: _onBrandSoft),
                ),
                const SizedBox(height: 18),
                _UsageBar(
                  label: 'Budget',
                  value: '${_planPrice(result.totalPrice)} of ${_planPrice(budget)}',
                  fraction: budget > 0 ? result.totalPrice / budget : 0,
                ),
                const SizedBox(height: 12),
                _UsageBar(
                  label: 'Deadline',
                  value: '${_days(result.totalDays)} of ${_days(deadline)}',
                  fraction: deadline > 0 ? result.totalDays / deadline : 0,
                ),
                const SizedBox(height: 16),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    _Pill(icon: Icons.savings_rounded, label: '${_planPrice(left)} left in budget'),
                    _Pill(
                      icon: Icons.account_tree_rounded,
                      label: 'A* explored ${result.expanded} partial plan${result.expanded == 1 ? '' : 's'}',
                    ),
                  ],
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// A thin animated bar: how much of the budget or deadline the plan uses.
class _UsageBar extends StatelessWidget {
  const _UsageBar({required this.label, required this.value, required this.fraction});
  final String label;
  final String value;
  final double fraction;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(label, style: AppText.caption11.copyWith(color: _onBrandSoft)),
            ),
            Text(value, style: AppText.caption11.copyWith(color: AppColors.textOnBrand)),
          ],
        ),
        const SizedBox(height: 6),
        ClipRRect(
          borderRadius: BorderRadius.circular(999),
          child: TweenAnimationBuilder<double>(
            tween: Tween<double>(begin: 0.0, end: fraction.clamp(0.0, 1.0).toDouble()),
            duration: const Duration(milliseconds: 800),
            curve: Curves.easeOutCubic,
            builder: (context, v, _) => LinearProgressIndicator(
              value: v,
              minHeight: 8,
              backgroundColor: _glassStrong,
              color: AppColors.peach400,
            ),
          ),
        ),
      ],
    );
  }
}

/// One chosen package, placed on the project's day-by-day timeline.
class _PackageCard extends StatelessWidget {
  const _PackageCard({
    required this.index,
    required this.step,
    required this.dayRange,
    required this.isLast,
  });

  final int index;
  final PlanStep step;
  final String dayRange;
  final bool isLast;

  @override
  Widget build(BuildContext context) {
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            width: 28,
            child: Column(
              children: [
                const SizedBox(height: 18),
                Container(
                  width: 14,
                  height: 14,
                  decoration: BoxDecoration(
                    color: AppColors.wine700,
                    shape: BoxShape.circle,
                    border: Border.all(color: AppColors.peach100, width: 3),
                  ),
                ),
                Expanded(
                  child: Container(
                    width: 2,
                    color: isLast ? Colors.transparent : AppColors.border,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Container(
              margin: const EdgeInsets.only(bottom: 12),
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: AppColors.border),
                boxShadow: const [
                  BoxShadow(color: Color(0x0F3E0A1F), offset: Offset(0, 4), blurRadius: 12),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 36,
                        height: 36,
                        decoration: BoxDecoration(
                          color: AppColors.peach100,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Icon(_iconFor(step.step), size: 18, color: AppColors.wine700),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(step.step, style: AppText.label14),
                            Text(dayRange, style: AppText.caption11),
                          ],
                        ),
                      ),
                      Text(_planPrice(step.price), style: AppText.title16),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Text(
                    step.title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: AppText.small12.copyWith(color: AppColors.textPrimary),
                  ),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      _TierChip(tier: step.tier),
                      _Meta(icon: Icons.schedule_rounded, text: _days(step.days)),
                      _Meta(icon: Icons.star_rounded, text: step.trust.toStringAsFixed(2)),
                      _Meta(
                        icon: Icons.chat_bubble_outline_rounded,
                        text: '${formatPeso(step.reviewCount).replaceFirst('₱', '')} reviews',
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _TierChip extends StatelessWidget {
  const _TierChip({required this.tier});
  final String tier;

  @override
  Widget build(BuildContext context) {
    final premium = tier == 'premium';
    final standard = tier == 'standard';
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: premium
            ? AppColors.wine700
            : standard
                ? AppColors.peach400
                : AppColors.peach100,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        '${tier[0].toUpperCase()}${tier.substring(1)}',
        style: AppText.caption11.copyWith(
          color: premium ? AppColors.textOnBrand : AppColors.wine900,
        ),
      ),
    );
  }
}

class _Meta extends StatelessWidget {
  const _Meta({required this.icon, required this.text});
  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 14, color: AppColors.textTertiary),
        const SizedBox(width: 4),
        Text(text, style: AppText.small12Medium),
      ],
    );
  }
}

class _NoPlanCard extends StatelessWidget {
  const _NoPlanCard({required this.budget, required this.deadline, this.reason});
  final double budget;
  final int deadline;
  final String? reason;

  @override
  Widget build(BuildContext context) {
    final filtersFailed = (reason ?? '').contains('passes the filters');
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: AppColors.dangerBg,
              borderRadius: BorderRadius.circular(14),
            ),
            child: const Icon(Icons.event_busy_rounded, color: AppColors.danger),
          ),
          const SizedBox(height: 12),
          Text('No plan found', style: AppText.title16),
          const SizedBox(height: 4),
          Text(
            filtersFailed
                ? 'One of the tasks has no trusted package that fits on its own. '
                    'Try a bigger budget or a longer deadline.'
                : 'No combination of trusted packages fits ${_planPrice(budget)} '
                    'and ${_days(deadline)}. Try a longer deadline, a bigger budget '
                    'or fewer tasks.',
            style: AppText.small12,
          ),
        ],
      ),
    );
  }
}
