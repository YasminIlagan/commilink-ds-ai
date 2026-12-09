part of 'order_detail_screen.dart';

/// Bottom sheet for "Report a problem". Returns (reason, details).
class _ReportSheet extends StatefulWidget {
  const _ReportSheet();

  @override
  State<_ReportSheet> createState() => _ReportSheetState();
}

class _ReportSheetState extends State<_ReportSheet> {
  static const List<String> _reasons = [
    'Not as described',
    'Late delivery',
    'Poor quality',
    'Other',
  ];

  final _controller = TextEditingController();
  String? _reason;
  bool _showError = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _submit() {
    final note = _controller.text.trim();
    if (_reason == null || note.length < 10) {
      setState(() => _showError = true);
      return;
    }
    Navigator.of(context).pop((_reason!, note));
  }

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.of(context).viewInsets.bottom;

    return SafeArea(
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(24, 12, 24, 20 + bottom),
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
            Text('Report a problem', style: AppText.heading20),
            const SizedBox(height: 4),
            Text(
              'Tell us what went wrong. Your payment stays on hold until '
                  'CommiLink resolves it.',
              style: AppText.small12,
            ),
            const SizedBox(height: 16),
            Text('Reason', style: AppText.label14),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final r in _reasons)
                  ChoiceChip(
                    label: Text(
                      r,
                      style: AppText.body14Medium.copyWith(
                        color: r == _reason
                            ? AppColors.textOnBrand
                            : AppColors.textSecondary,
                      ),
                    ),
                    selected: r == _reason,
                    showCheckmark: false,
                    selectedColor: AppColors.wine700,
                    backgroundColor: AppColors.surface,
                    side: r == _reason
                        ? BorderSide.none
                        : const BorderSide(color: AppColors.border),
                    shape: const StadiumBorder(),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 8,
                    ),
                    onSelected: (_) => setState(() {
                      _reason = r;
                      _showError = false;
                    }),
                  ),
              ],
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _controller,
              maxLines: 4,
              onChanged: (_) => setState(() => _showError = false),
              style: AppText.body14,
              cursorColor: AppColors.wine700,
              decoration: InputDecoration(
                hintText: 'Describe the problem (at least 10 characters)',
                hintStyle: AppText.body14.copyWith(
                  color: AppColors.textTertiary,
                ),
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
            if (_showError)
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Text(
                  'Choose a reason and describe the problem.',
                  style: AppText.small12.copyWith(color: AppColors.danger),
                ),
              ),
            const SizedBox(height: 16),
            CtaButton(
              label: 'Submit report',
              icon: Icons.flag_outlined,
              onPressed: _submit,
            ),
          ],
        ),
      ),
    );
  }
}

/// What the freelancer filled in on the Deliver sheet.
class _DeliveryDraft {
  const _DeliveryDraft(this.note, this.files);

  final String note;
  final List<PlatformFile> files;
}

/// 16 · Deliver the work (Figma node 9:890): note, files, 3-day reminder.
class _DeliverSheet extends StatefulWidget {
  const _DeliverSheet({required this.clientFirstName});

  final String clientFirstName;

  @override
  State<_DeliverSheet> createState() => _DeliverSheetState();
}

class _DeliverSheetState extends State<_DeliverSheet> {
  final _controller = TextEditingController();
  final List<PlatformFile> _files = [];
  bool _showError = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _addFile() async {
    try {
      final f = await SocialState.instance.pickFile();
      if (f != null) setState(() => _files.add(f));
    } on AppException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(e.message)));
    }
  }

  void _submit() {
    final note = _controller.text.trim();
    if (note.isEmpty && _files.isEmpty) {
      setState(() => _showError = true);
      return;
    }
    Navigator.of(context).pop(_DeliveryDraft(note, List.of(_files)));
  }

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.of(context).viewInsets.bottom;
    final name = widget.clientFirstName;

    return SafeArea(
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(24, 12, 24, 20 + bottom),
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
            Text('Deliver the work', style: AppText.heading20),
            const SizedBox(height: 4),
            Text(
              'Share a link to the files or leave a message for $name.',
              style: AppText.small12,
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _controller,
              minLines: 3,
              maxLines: 5,
              onChanged: (_) => setState(() => _showError = false),
              style: AppText.body14,
              decoration: InputDecoration(
                hintText: 'e.g. Final build and source code are in the zip.',
                hintStyle:
                AppText.body14.copyWith(color: AppColors.textTertiary),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(18),
                  borderSide: const BorderSide(color: AppColors.wine700),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(18),
                  borderSide: const BorderSide(color: AppColors.wine700),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(18),
                  borderSide:
                  const BorderSide(color: AppColors.wine700, width: 1.5),
                ),
              ),
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final f in _files)
                  InputChip(
                    avatar: const Icon(Icons.attach_file_rounded,
                        size: 16, color: AppColors.wine700),
                    label: Text('${f.name} · ${fileSize(f.size)}',
                        style: AppText.small12Medium),
                    backgroundColor: AppColors.peach100,
                    side: BorderSide.none,
                    shape: const StadiumBorder(),
                    onDeleted: () => setState(() => _files.remove(f)),
                  ),
                ActionChip(
                  avatar: const Icon(Icons.add_rounded,
                      size: 16, color: AppColors.textSecondary),
                  label: Text('Add file', style: AppText.small12Medium),
                  backgroundColor: AppColors.surface,
                  side: const BorderSide(color: AppColors.border),
                  shape: const StadiumBorder(),
                  onPressed: _addFile,
                ),
              ],
            ),
            if (_showError)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(
                  'Add a message or at least one file.',
                  style: AppText.small12.copyWith(color: AppColors.danger),
                ),
              ),
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: AppColors.peach100,
                borderRadius: BorderRadius.circular(18),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(Icons.schedule_rounded,
                      size: 20, color: AppColors.wine700),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      '$name has 3 days to confirm or report a problem. '
                          'Payment is released once $name confirms.',
                      style: AppText.small12.copyWith(color: AppColors.wine700),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: SizedBox(
                    height: 52,
                    child: OutlinedButton(
                      onPressed: () => Navigator.of(context).pop(),
                      style: OutlinedButton.styleFrom(
                        side: const BorderSide(
                            color: AppColors.wine700, width: 1.5),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      child: Text(
                        'Cancel',
                        style:
                        AppText.label14.copyWith(color: AppColors.wine700),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: CtaButton(
                    label: 'Deliver',
                    height: 52,
                    onPressed: _submit,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
