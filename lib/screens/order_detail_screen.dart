import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';

import '../data/app_state.dart';
import '../data/social_state.dart';
import '../theme/app_colors.dart';
import '../theme/app_theme.dart';
import '../utils/format.dart';
import '../widgets/app_top_bar.dart';
import '../widgets/cta_button.dart';
import '../models/service.dart';
import '../widgets/round_icon_button.dart';
import '../widgets/status_badge.dart';
import 'admin_dispute_screen.dart';
import 'chat_screen.dart';

part 'order_detail_sections.dart';
part 'order_detail_sheets.dart';

/// Pages 14 to 21 · One commission, from request to completed
/// (Figma frames 14 Requested ... 21 Completed + review).
class OrderDetailScreen extends StatefulWidget {
  const OrderDetailScreen({super.key, required this.orderId});

  final String orderId;

  @override
  State<OrderDetailScreen> createState() => _OrderDetailScreenState();
}

class _OrderDetailScreenState extends State<OrderDetailScreen> {
  static const List<String> _steps = [
    'Requested',
    'Accepted',
    'Delivered',
    'Completed',
  ];

  static const Color _green = Color(0xFF2F7D5B);

  final _state = AppState.instance;
  final _reviewController = TextEditingController();
  int _stars = 5;
  bool _busy = false;
  List<OrderFile> _files = [];

  @override
  void initState() {
    super.initState();
    _loadFiles();
  }

  Future<void> _loadFiles() async {
    try {
      final files = await SocialState.instance.loadOrderFiles(widget.orderId);
      if (mounted) setState(() => _files = files);
    } on AppException catch (_) {}
  }

  Future<void> _openFile(OrderFile f) async {
    try {
      await SocialState.instance.openFile(f);
    } on AppException catch (e) {
      _toast(e.message);
    }
  }

  void _openChat() {
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => ChatScreen(orderId: widget.orderId)),
    );
  }

  Profile? get _me => _state.profile.value;
  bool _isClient(Order o) => _me?.id == o.clientId;
  bool _isFreelancer(Order o) => _me?.id == o.freelancerId;
  bool get _isAdmin => _me?.isAdmin ?? false;

  /// Runs a database action, shows errors, and blocks double taps.
  Future<bool> _run(Future<void> Function() action, String doneText) async {
    if (_busy) return false;
    setState(() => _busy = true);
    try {
      await action();
      _toast(doneText);
      return true;
    } on AppException catch (e) {
      _toast(e.message);
      return false;
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  void dispose() {
    _reviewController.dispose();
    super.dispose();
  }

  int _stage(String status) {
    switch (status) {
      case 'Requested':
        return 0;
      case 'In progress':
        return 1;
      case 'Delivered':
      case 'Disputed':
      case 'Refunded':
        return 2;
      default:
        return 3; // Completed
    }
  }

  String _ratingLabel(int stars) {
    switch (stars) {
      case 1:
        return 'Poor';
      case 2:
        return 'Fair';
      case 3:
        return 'Good';
      case 4:
        return 'Great';
      default:
        return 'Excellent';
    }
  }

  void _toast(String text) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(text)));
  }

  Future<void> _confirmRelease(Order order) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => Dialog(
        backgroundColor: AppColors.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(28),
        ),
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 68,
                height: 68,
                decoration: const BoxDecoration(
                  color: AppColors.peach100,
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.verified_user_outlined,
                  size: 30,
                  color: AppColors.wine700,
                ),
              ),
              const SizedBox(height: 14),
              Text(
                'Release ${formatPeso(order.amount)}?',
                style: AppText.heading20,
              ),
              const SizedBox(height: 8),
              Text(
                'The payment will be released to '
                    '${order.service.freelancerName}. This can\u2019t be undone.',
                textAlign: TextAlign.center,
                style: AppText.body14.copyWith(
                  color: AppColors.textSecondary,
                ),
              ),
              const SizedBox(height: 20),
              CtaButton(
                label: 'Yes, release payment',
                height: 52,
                onPressed: () => Navigator.of(dialogContext).pop(true),
              ),
              const SizedBox(height: 8),
              TextButton(
                onPressed: () => Navigator.of(dialogContext).pop(false),
                child: Text(
                  'Not yet',
                  style: AppText.label14.copyWith(color: AppColors.wine700),
                ),
              ),
            ],
          ),
        ),
      ),
    );

    if (ok == true) {
      await _run(
            () => _state.release(order),
        'Payment released. Please leave a review.',
      );
    }
  }

  Future<void> _openReport(Order order) async {
    final result = await showModalBottomSheet<(String, String)>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (_) => const _ReportSheet(),
    );

    if (result != null) {
      await _run(
            () => _state.dispute(order, result.$1, result.$2),
        'Report sent. Your payment stays on hold.',
      );
    }
  }

  /// 16 · Deliver the work (sheet): note + optional files, then deliver.
  Future<void> _openDeliver(Order order) async {
    final result = await showModalBottomSheet<_DeliveryDraft>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (_) =>
          _DeliverSheet(clientFirstName: order.clientName.split(' ').first),
    );
    if (result == null) return;

    await _run(() async {
      for (final f in result.files) {
        await SocialState.instance.uploadOrderFile(order.id, 'delivery', f);
      }
      await _state.deliver(order, result.note);
    }, 'Marked as delivered. ${order.clientName.split(' ').first} has been notified.');
    _loadFiles();
  }

  /// 20 · Client adds more evidence while the dispute is open.
  Future<void> _addEvidence(Order order) async {
    PlatformFile? picked;
    try {
      picked = await SocialState.instance.pickFile();
    } on AppException catch (e) {
      _toast(e.message);
      return;
    }
    if (picked == null) return;
    final file = picked;

    final ok = await _run(
          () => SocialState.instance.uploadOrderFile(order.id, 'dispute', file),
      'Evidence added to your report.',
    );
    if (ok) _loadFiles();
  }

  /// 20/21 · Collapsed "Request & delivery" row opens the full details.
  void _openDetailsSheet(Order order) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (_) => SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(24, 12, 24, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: AppColors.border,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 18),
              Text('Request & delivery', style: AppText.heading20),
              const SizedBox(height: 14),
              _buildDetails(order),
            ],
          ),
        ),
      ),
    );
  }

  /// Freelancer replies to a dispute (shown to the admin).
  Future<void> _openDisputeReply(Order order) async {
    final controller = TextEditingController(text: order.disputeResponse ?? '');
    final note = await showDialog<String>(
      context: context,
      builder: (d) => AlertDialog(
        backgroundColor: AppColors.surface,
        title: Text('Reply to the report', style: AppText.heading20),
        content: TextField(
          controller: controller,
          maxLines: 5,
          decoration: const InputDecoration(
            hintText: 'Explain what you delivered or what you fixed',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(d).pop(),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.of(d).pop(controller.text.trim()),
            child: const Text('Send reply'),
          ),
        ],
      ),
    );
    controller.dispose();
    if (note == null || note.isEmpty) return;
    await _run(
          () => SocialState.instance.respondToDispute(order.id, note),
      'Reply sent to CommiLink.',
    );
  }

  void _openAdminReview(Order order) {
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => AdminDisputeScreen(orderId: order.id)),
    );
  }

  Future<void> _confirmCancel(Order order) async {
    final asFreelancer = _isFreelancer(order);
    final ok = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: AppColors.surface,
        title: Text(
          asFreelancer ? 'Decline this request?' : 'Cancel this request?',
          style: AppText.heading20,
        ),
        content: Text(
          '${formatPeso(order.amount)} will be returned to the client\u2019s '
              'wallet.',
          style: AppText.body14,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Keep it'),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(asFreelancer ? 'Decline' : 'Cancel request'),
          ),
        ],
      ),
    );
    if (ok == true) {
      await _run(
            () => _state.cancel(order),
        asFreelancer
            ? 'Request declined. Client refunded.'
            : 'Request cancelled. Money returned to your wallet.',
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: ValueListenableBuilder<List<Order>>(
          valueListenable: _state.orders,
          builder: (context, _, __) {
            final order = _state.findOrder(widget.orderId);
            if (order == null) {
              return const Center(child: Text('Order not found'));
            }

            final collapsed = order.status == 'Disputed' ||
                order.status == 'Refunded' ||
                order.status == 'Completed';

            return Column(
              children: [
                AppTopBar(
                  title: 'Commission',
                  trailing:
                  _isAdmin && !_isClient(order) && !_isFreelancer(order)
                      ? null
                      : RoundIconButton(
                    icon: Icons.chat_bubble_outline_rounded,
                    tooltip: 'Message',
                    onTap: _openChat,
                  ),
                ),
                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(24, 4, 24, 24),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _buildSummary(order),
                        const SizedBox(height: 14),
                        collapsed
                            ? _buildDetailsRow(order)
                            : _buildDetails(order),
                        const SizedBox(height: 14),
                        _buildNote(order),
                        if (order.disputedAt != null) ...[
                          const SizedBox(height: 14),
                          _buildDisputeTimeline(order),
                        ],
                        if (order.status == 'Completed' &&
                            (_isClient(order) || order.rating != null)) ...[
                          const SizedBox(height: 14),
                          _buildReview(order),
                        ],
                      ],
                    ),
                  ),
                ),
                _buildBottomBar(order),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _buildReview(Order order) {
    final done = order.rating != null;
    final rating = order.rating ?? _stars;

    return _card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Rate ${order.service.freelancerName}',
            style: AppText.title16,
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              for (var i = 1; i <= 5; i++)
                GestureDetector(
                  onTap: done ? null : () => setState(() => _stars = i),
                  child: Padding(
                    padding: const EdgeInsets.only(right: 6),
                    child: Icon(
                      i <= rating
                          ? Icons.star_rounded
                          : Icons.star_outline_rounded,
                      size: 32,
                      color: AppColors.peach400,
                    ),
                  ),
                ),
              const SizedBox(width: 4),
              Text(
                _ratingLabel(rating),
                style: AppText.label14.copyWith(color: AppColors.wine700),
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (done)
            Text(
              order.review!.isEmpty ? 'Thanks for rating!' : order.review!,
              style: AppText.body14.copyWith(color: AppColors.textSecondary),
            )
          else
            TextField(
              controller: _reviewController,
              maxLines: 3,
              style: AppText.body14,
              cursorColor: AppColors.wine700,
              decoration: InputDecoration(
                hintText: 'Write a short review (optional)',
                hintStyle: AppText.body14.copyWith(
                  color: AppColors.textTertiary,
                ),
                filled: true,
                fillColor: AppColors.surface,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                  borderSide: const BorderSide(color: AppColors.border),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                  borderSide: const BorderSide(color: AppColors.border),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                  borderSide: const BorderSide(color: AppColors.wine700),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildBottomBar(Order order) {
    Widget? content;

    final client = _isClient(order);
    final freelancer = _isFreelancer(order);

    switch (order.status) {
      case 'Requested':
        if (freelancer) {
          content = Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              CtaButton(
                label: 'Accept request',
                icon: Icons.check_rounded,
                onPressed: _busy
                    ? null
                    : () => _run(
                      () => _state.accept(order),
                  'Order accepted. Time to get to work!',
                ),
              ),
              const SizedBox(height: 6),
              TextButton(
                onPressed: _busy ? null : () => _confirmCancel(order),
                child: Text(
                  'Decline & refund client',
                  style: AppText.label14.copyWith(color: AppColors.danger),
                ),
              ),
            ],
          );
        } else if (client) {
          content = _outlineButton(
            'Cancel request',
                () => _confirmCancel(order),
          );
        }
        break;
      case 'In progress':
        if (freelancer) {
          content = CtaButton(
            label: 'Mark as delivered',
            icon: Icons.upload_rounded,
            onPressed: _busy ? null : () => _openDeliver(order),
          );
        }
        break;
      case 'Delivered':
        if (!client) break;
        content = Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            CtaButton(
              label: 'Confirm & release payment',
              icon: Icons.verified_user_outlined,
              onPressed: _busy ? null : () => _confirmRelease(order),
            ),
            const SizedBox(height: 10),
            SizedBox(
              width: double.infinity,
              height: 52,
              child: OutlinedButton.icon(
                onPressed: _busy ? null : () => _openReport(order),
                icon: const Icon(
                  Icons.flag_outlined,
                  size: 18,
                  color: AppColors.danger,
                ),
                label: Text(
                  'Report a problem',
                  style: AppText.label14.copyWith(color: AppColors.danger),
                ),
                style: OutlinedButton.styleFrom(
                  side: const BorderSide(color: AppColors.border),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
            ),
          ],
        );
        break;
      case 'Disputed':
        if (_isAdmin) {
          content = CtaButton(
            label: 'Review dispute ${disputeCode(order.disputeNumber)}',
            icon: Icons.gavel_rounded,
            onPressed: () => _openAdminReview(order),
          );
        } else if (freelancer) {
          content = _outlineButton(
            order.disputeResponse == null
                ? 'Reply to the report'
                : 'Edit your reply',
                () => _openDisputeReply(order),
          );
        } else if (client) {
          final first = order.service.freelancerName.split(' ').first;
          content = Row(
            children: [
              Expanded(
                child: SizedBox(
                  height: 52,
                  child: OutlinedButton(
                    onPressed: _busy ? null : () => _addEvidence(order),
                    style: OutlinedButton.styleFrom(
                      side: const BorderSide(
                          color: AppColors.wine700, width: 1.5),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    child: Text(
                      'Add evidence',
                      style: AppText.label14.copyWith(color: AppColors.wine700),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: CtaButton(
                  label: 'Message $first',
                  height: 52,
                  onPressed: _openChat,
                ),
              ),
            ],
          );
        }
        break;
      case 'Completed':
        if (client && order.rating == null) {
          content = CtaButton(
            label: 'Submit review',
            icon: Icons.send_rounded,
            onPressed: _busy
                ? null
                : () => _run(
                  () => _state.submitReview(
                order,
                _stars,
                _reviewController.text.trim(),
              ),
              'Thanks for your review!',
            ),
          );
        }
        break;
    }

    if (content == null) return const SizedBox.shrink();

    return Container(
      padding: const EdgeInsets.fromLTRB(24, 16, 24, 16),
      decoration: const BoxDecoration(
        color: AppColors.surface,
        border: Border(top: BorderSide(color: AppColors.border)),
      ),
      child: content,
    );
  }

  Widget _outlineButton(String label, VoidCallback onTap) {
    return SizedBox(
      width: double.infinity,
      height: 52,
      child: OutlinedButton(
        onPressed: _busy ? null : onTap,
        style: OutlinedButton.styleFrom(
          side: const BorderSide(color: AppColors.wine700),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
        child: Text(
          label,
          textAlign: TextAlign.center,
          style: AppText.label14.copyWith(color: AppColors.wine700),
        ),
      ),
    );
  }
}
