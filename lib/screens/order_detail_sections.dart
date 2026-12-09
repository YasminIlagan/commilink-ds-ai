part of 'order_detail_screen.dart';

/// Read-only sections of the commission page: summary card, stepper,
/// request & delivery details, dispute timeline and status notes.
extension _OrderDetailSections on _OrderDetailScreenState {
  Widget _card({required Widget child}) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: AppColors.border),
      ),
      child: child,
    );
  }

  Widget _buildSummary(Order order) {
    final service = order.service;
    final stage = _stage(order.status);

    return _card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              StatusBadge(status: order.status),
              Text(
                formatPeso(order.amount),
                style: AppText.heading20.copyWith(color: AppColors.wine700),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(service.title, style: AppText.title16),
          const SizedBox(height: 12),
          Row(
            children: [
              Container(
                width: 32,
                height: 32,
                alignment: Alignment.center,
                decoration: const BoxDecoration(
                  color: AppColors.wine500,
                  shape: BoxShape.circle,
                ),
                child: Text(
                  _isFreelancer(order)
                      ? initialsOf(order.clientName)
                      : service.initials,
                  style: AppText.caption11.copyWith(
                    color: AppColors.textOnBrand,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _isFreelancer(order) ? 'Client' : 'Freelancer',
                      style: AppText.caption11,
                    ),
                    Text(
                      _isFreelancer(order)
                          ? order.clientName
                          : service.freelancerName,
                      style: AppText.label14,
                    ),
                  ],
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text('Ordered', style: AppText.caption11),
                  Text(
                    '${shortDate(order.createdAt)} · ${service.deliveryDays} days',
                    style: AppText.small12Medium.copyWith(
                      color: AppColors.textPrimary,
                    ),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 14),
          const Divider(color: AppColors.border, height: 1),
          const SizedBox(height: 14),
          Row(
            children: [
              for (var i = 0; i < _OrderDetailScreenState._steps.length; i++) ...[
                Expanded(child: _stepDot(i, stage, order.status)),
              ],
            ],
          ),
        ],
      ),
    );
  }

  Widget _stepDot(int index, int stage, String status) {
    final refunded = status == 'Refunded';
    final done = index <= stage;
    final bad = refunded && index == 2;
    final current = !refunded && index == stage + 1;

    Widget dot;
    if (current) {
      dot = Container(
        width: 22,
        height: 22,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: AppColors.peach100,
          shape: BoxShape.circle,
          border: Border.all(color: AppColors.peach400, width: 2),
        ),
        child: Container(
          width: 6,
          height: 6,
          decoration: const BoxDecoration(
            color: AppColors.wine700,
            shape: BoxShape.circle,
          ),
        ),
      );
    } else {
      final Color color = bad
          ? AppColors.danger
          : (done ? AppColors.wine700 : AppColors.border);
      dot = Container(
        width: 22,
        height: 22,
        decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        child: Icon(
          bad ? Icons.priority_high_rounded : Icons.check_rounded,
          size: 14,
          color: done || bad ? AppColors.textOnBrand : AppColors.surface,
        ),
      );
    }

    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: Container(
                height: 2,
                color: index == 0
                    ? Colors.transparent
                    : (index <= stage ? AppColors.wine700 : AppColors.border),
              ),
            ),
            dot,
            Expanded(
              child: Container(
                height: 2,
                color: index == _OrderDetailScreenState._steps.length - 1
                    ? Colors.transparent
                    : (index < stage ? AppColors.wine700 : AppColors.border),
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        Text(
          _OrderDetailScreenState._steps[index],
          textAlign: TextAlign.center,
          style: AppText.caption11.copyWith(
            fontSize: 10,
            color: (done || current)
                ? AppColors.textPrimary
                : AppColors.textTertiary,
          ),
        ),
      ],
    );
  }

  Widget _buildDetails(Order order) {
    return _card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Request', style: AppText.label14),
          const SizedBox(height: 6),
          Text(
            order.brief,
            style: AppText.body14.copyWith(color: AppColors.textSecondary),
          ),
          if (order.deliveryNote != null) ...[
            const SizedBox(height: 14),
            const Divider(color: AppColors.border, height: 1),
            const SizedBox(height: 14),
            Text('Delivery note', style: AppText.label14),
            const SizedBox(height: 6),
            Text(
              order.deliveryNote!,
              style: AppText.body14.copyWith(color: AppColors.textSecondary),
            ),
          ],
          if (_files.where((f) => f.kind != 'chat').isNotEmpty) ...[
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final f in _files.where((f) => f.kind != 'chat'))
                  ActionChip(
                    avatar: const Icon(Icons.attach_file_rounded,
                        size: 16, color: AppColors.wine700),
                    label: Text(f.label, style: AppText.small12Medium),
                    backgroundColor: AppColors.peach100,
                    side: BorderSide.none,
                    shape: const StadiumBorder(),
                    onPressed: () => _openFile(f),
                  ),
              ],
            ),
          ],
          if (order.disputeResponse != null) ...[
            const SizedBox(height: 14),
            const Divider(color: AppColors.border, height: 1),
            const SizedBox(height: 14),
            Text('Freelancer response', style: AppText.label14),
            const SizedBox(height: 6),
            Text(
              order.disputeResponse!,
              style: AppText.body14.copyWith(color: AppColors.textSecondary),
            ),
          ],
        ],
      ),
    );
  }

  /// 20/21 · "Request & delivery" collapsed row.
  Widget _buildDetailsRow(Order order) {
    final shown = _files.where((f) => f.kind != 'chat').toList();
    final subtitle =
    shown.isEmpty ? 'Tap to view the request' : shown.first.label;

    return Material(
      color: AppColors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(22),
        side: const BorderSide(color: AppColors.border),
      ),
      child: InkWell(
        customBorder: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(22),
        ),
        onTap: () => _openDetailsSheet(order),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              const Icon(
                Icons.attach_file_rounded,
                size: 20,
                color: AppColors.wine700,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Request & delivery', style: AppText.label14),
                    Text(
                      subtitle,
                      style: AppText.small12,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              const Icon(
                Icons.chevron_right_rounded,
                size: 20,
                color: AppColors.textTertiary,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildDisputeTimeline(Order order) {
    final resolved = order.status != 'Disputed';
    final responded = order.disputeResponse != null;
    final asFreelancer = _isFreelancer(order);
    final freelancerFirst = order.service.freelancerName.split(' ').first;

    final String responseTitle;
    final String responseSub;
    if (responded) {
      responseTitle = asFreelancer ? 'You responded' : '$freelancerFirst responded';
      responseSub = order.disputeResponse!;
    } else {
      responseTitle =
      asFreelancer ? 'Waiting for your reply' : 'Waiting for $freelancerFirst';
      responseSub = asFreelancer
          ? 'Reply to the report so CommiLink can review'
          : 'No reply from the freelancer yet';
    }

    final String decisionSub;
    if (!resolved) {
      decisionSub = 'Admin decides: release or refund';
    } else if (order.status == 'Refunded') {
      decisionSub = asFreelancer
          ? 'Decision: refunded to the client'
          : 'Decision: refunded to your wallet';
    } else {
      decisionSub = asFreelancer
          ? 'Decision: released to you'
          : 'Decision: released to the freelancer';
    }

    Widget row(String title, String sub, {required bool done}) {
      return Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 24,
              height: 24,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: done ? AppColors.wine700 : AppColors.peach100,
                shape: BoxShape.circle,
                border: done
                    ? null
                    : Border.all(color: AppColors.peach400, width: 2),
              ),
              child: done
                  ? const Icon(
                Icons.check_rounded,
                size: 14,
                color: AppColors.textOnBrand,
              )
                  : const Icon(
                Icons.circle,
                size: 8,
                color: AppColors.wine700,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: AppText.label14),
                  Text(
                    sub,
                    style: AppText.caption11,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
          ],
        ),
      );
    }

    return _card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Dispute timeline', style: AppText.label14),
          const SizedBox(height: 14),
          row(
            'Report submitted',
            '${shortDate(order.disputedAt!)} · ${order.disputeReason}',
            done: true,
          ),
          row(responseTitle, responseSub, done: responded),
          row(
            resolved ? 'Reviewed by CommiLink' : 'Under review by CommiLink',
            decisionSub,
            done: resolved,
          ),
        ],
      ),
    );
  }

  Widget _buildNote(Order order) {
    IconData icon = Icons.lock_outline_rounded;
    String text;
    Color bg = AppColors.peach100;
    Color fg = AppColors.wine700;

    final forFreelancer = _isFreelancer(order);
    final clientFirst = order.clientName.split(' ').first;

    switch (order.status) {
      case 'Requested' when forFreelancer:
        text = 'New request from ${order.clientName}. ${formatPeso(order.amount)} '
            'is already held by CommiLink. Accept to start working.';
        break;
      case 'In progress' when forFreelancer:
        text = 'CommiLink is holding ${formatPeso(order.amount)}. It is '
            'released to you once $clientFirst confirms the work.';
        break;
      case 'Delivered' when forFreelancer:
        text = 'Waiting for ${order.clientName} to confirm and release '
            'the payment.';
        break;
      case 'Requested':
        text = 'Waiting for ${order.service.freelancerName} to accept. '
            'Your payment is held by CommiLink.';
        break;
      case 'In progress':
        text = 'The freelancer is working on your request. Your payment '
            'stays on hold until you confirm the work.';
        break;
      case 'Delivered':
        text = 'Check the files. Release the payment only when you are '
            'happy, or report a problem.';
        break;
      case 'Disputed':
        icon = Icons.gavel_rounded;
        text = 'Payment on hold. Dispute ${disputeCode(order.disputeNumber)} '
            'is being reviewed by CommiLink \u2014 expect an update within '
            '48 hours.';
        bg = AppColors.dangerBg;
        fg = AppColors.danger;
        break;
      case 'Refunded':
        icon = Icons.replay_rounded;
        text = forFreelancer
            ? '${formatPeso(order.amount)} was refunded to the client.'
            : '${formatPeso(order.amount)} was returned to your wallet.';
        bg = AppColors.dangerBg;
        fg = AppColors.danger;
        break;
      default:
        icon = Icons.check_circle_outline_rounded;
        text = forFreelancer
            ? '${formatPeso(order.amount)} was added to your wallet.'
            : '${formatPeso(order.amount)} was released to '
            '${order.service.freelancerName}. Thanks for using CommiLink!';
        bg = const Color(0xFFDDF0E6);
        fg = _OrderDetailScreenState._green;
    }

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 20, color: fg),
          const SizedBox(width: 10),
          Expanded(
            child: Text(text, style: AppText.small12.copyWith(color: fg)),
          ),
        ],
      ),
    );
  }
}
