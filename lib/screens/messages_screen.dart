import 'package:flutter/material.dart';

import '../data/app_state.dart';
import '../data/social_state.dart';
import '../theme/app_colors.dart';
import '../theme/app_theme.dart';
import '../widgets/initials_avatar.dart';
import '../widgets/round_icon_button.dart';
import 'chat_screen.dart';

/// PAGE 22 · Messages. One conversation per commission.
/// Select mode + archive (long-press a chat, or tap the checklist icon).
class MessagesScreen extends StatefulWidget {
  const MessagesScreen({super.key});

  @override
  State<MessagesScreen> createState() => _MessagesScreenState();
}

class _MessagesScreenState extends State<MessagesScreen> {
  final _social = SocialState.instance;
  final _searchController = TextEditingController();
  String _query = '';

  bool _selecting = false;
  bool _showArchived = false;
  final Set<String> _selected = {};

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _toast(String text) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(text)));
  }

  Future<void> _refresh() async {
    try {
      await _social.refresh();
    } on AppException catch (e) {
      _toast(e.message);
    }
  }

  void _openChat(String orderId) {
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => ChatScreen(orderId: orderId)),
    );
  }

  void _toggle(String id) {
    setState(() {
      if (_selected.contains(id)) {
        _selected.remove(id);
      } else {
        _selected.add(id);
      }
    });
  }

  void _exitSelect() {
    setState(() {
      _selecting = false;
      _selected.clear();
    });
  }

  Future<void> _archiveSelected() async {
    if (_selected.isEmpty) {
      _toast('Select a chat first.');
      return;
    }
    final ids = {..._selected};
    final wasArchived = _showArchived;
    try {
      await _social.setArchived(ids, !wasArchived);
      _toast(wasArchived ? 'Moved back to Messages.' : 'Chat archived.');
      _exitSelect();
    } on AppException catch (e) {
      _toast(e.message);
    }
  }

  /// Compose button: pick which commission to message about.
  void _startChat(List<Conversation> all) {
    if (all.isEmpty) {
      _toast('Chats open once you have a commission. Request a service first.');
      return;
    }
    final me = _social.myId;
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (sheet) => SafeArea(
        child: ListView(
          shrinkWrap: true,
          padding: const EdgeInsets.fromLTRB(24, 16, 24, 16),
          children: [
            Text('Message about…', style: AppText.heading20),
            const SizedBox(height: 12),
            for (final c in all)
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: InitialsAvatar(name: c.otherName(me), size: 40),
                title: Text(c.otherName(me), style: AppText.label14),
                subtitle: Text(
                  c.serviceTitle,
                  style: AppText.small12,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                onTap: () {
                  Navigator.of(sheet).pop();
                  _openChat(c.orderId);
                },
              ),
          ],
        ),
      ),
    );
  }

  Widget _tab(String label, bool archivedTab) {
    final selected = _showArchived == archivedTab;
    return ChoiceChip(
      label: Text(
        label,
        style: AppText.small12Medium.copyWith(
          color: selected ? AppColors.textOnBrand : AppColors.textSecondary,
        ),
      ),
      selected: selected,
      showCheckmark: false,
      selectedColor: AppColors.wine700,
      backgroundColor: AppColors.surface,
      side: selected ? BorderSide.none : const BorderSide(color: AppColors.border),
      shape: const StadiumBorder(),
      onSelected: (_) => setState(() {
        _showArchived = archivedTab;
        _selecting = false;
        _selected.clear();
      }),
    );
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      bottom: false,
      child: AnimatedBuilder(
        animation: Listenable.merge([_social.conversations, _social.archivedIds]),
        builder: (context, _) {
          final me = _social.myId;
          final everything = _social.conversations.value;
          final archived = _social.archivedIds.value;
          final active = everything
              .where((c) => !archived.contains(c.orderId))
              .toList();
          final all = everything
              .where((c) => archived.contains(c.orderId) == _showArchived)
              .toList();
          final q = _query.trim().toLowerCase();
          final list = q.isEmpty
              ? all
              : all
              .where((c) =>
          c.otherName(me).toLowerCase().contains(q) ||
              c.serviceTitle.toLowerCase().contains(q) ||
              c.preview.toLowerCase().contains(q))
              .toList();

          return RefreshIndicator(
            color: AppColors.wine700,
            onRefresh: _refresh,
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            _selecting
                                ? '${_selected.length} selected'
                                : (_showArchived ? 'Archived' : 'Messages'),
                            style: AppText.heading24,
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'Chats are linked to each commission',
                            style: AppText.small12,
                          ),
                        ],
                      ),
                    ),
                    if (_selecting) ...[
                      RoundIconButton(
                        icon: _showArchived
                            ? Icons.unarchive_outlined
                            : Icons.archive_outlined,
                        tooltip: _showArchived ? 'Unarchive' : 'Archive',
                        onTap: _archiveSelected,
                      ),
                      const SizedBox(width: 8),
                      RoundIconButton(
                        icon: Icons.close_rounded,
                        tooltip: 'Cancel',
                        onTap: _exitSelect,
                      ),
                    ] else ...[
                      RoundIconButton(
                        icon: Icons.checklist_rounded,
                        tooltip: 'Select',
                        onTap: () => setState(() => _selecting = true),
                      ),
                      const SizedBox(width: 8),
                      RoundIconButton(
                        icon: Icons.add_comment_outlined,
                        tooltip: 'New message',
                        onTap: () => _startChat(active),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 18),
                _SearchField(
                  controller: _searchController,
                  hint: 'Search conversations',
                  onChanged: (v) => setState(() => _query = v),
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  children: [
                    _tab('Messages', false),
                    _tab('Archived (${archived.length})', true),
                  ],
                ),
                const SizedBox(height: 16),
                if (list.isEmpty)
                  _Empty(
                    title: _showArchived
                        ? 'No archived chats'
                        : (all.isEmpty ? 'No chats yet' : 'No matches'),
                    text: _showArchived
                        ? 'Chats you archive show up here.'
                        : (all.isEmpty
                        ? 'When you request or accept a commission, its '
                        'chat shows up here.'
                        : 'Try a different name or keyword.'),
                  )
                else
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 18),
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(24),
                    ),
                    child: Column(
                      children: [
                        for (var i = 0; i < list.length; i++) ...[
                          if (i > 0)
                            const Divider(height: 1, color: AppColors.border),
                          _ConversationRow(
                            conversation: list[i],
                            myId: me,
                            selecting: _selecting,
                            selected: _selected.contains(list[i].orderId),
                            onTap: () => _selecting
                                ? _toggle(list[i].orderId)
                                : _openChat(list[i].orderId),
                            onLongPress: () {
                              setState(() => _selecting = true);
                              _toggle(list[i].orderId);
                            },
                          ),
                        ],
                      ],
                    ),
                  ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _ConversationRow extends StatelessWidget {
  const _ConversationRow({
    required this.conversation,
    required this.myId,
    required this.selecting,
    required this.selected,
    required this.onTap,
    required this.onLongPress,
  });

  final Conversation conversation;
  final String? myId;
  final bool selecting;
  final bool selected;
  final VoidCallback onTap;
  final VoidCallback onLongPress;

  @override
  Widget build(BuildContext context) {
    final c = conversation;
    final unread = c.unreadCount > 0;
    final name = c.otherName(myId);

    return InkWell(
      onTap: onTap,
      onLongPress: onLongPress,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 16),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (selecting) ...[
              Padding(
                padding: const EdgeInsets.only(top: 14, right: 10),
                child: Icon(
                  selected
                      ? Icons.check_circle_rounded
                      : Icons.radio_button_unchecked_rounded,
                  size: 22,
                  color:
                  selected ? AppColors.wine700 : AppColors.textTertiary,
                ),
              ),
            ],
            InitialsAvatar(name: name, size: 50),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          name,
                          style: AppText.title16,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      Text(
                        friendlyTime(c.lastAt),
                        style: unread
                            ? AppText.caption11.copyWith(
                          color: AppColors.wine700,
                          fontWeight: FontWeight.w600,
                        )
                            : AppText.caption11,
                      ),
                    ],
                  ),
                  const SizedBox(height: 2),
                  Text(
                    c.serviceTitle,
                    style: AppText.small12.copyWith(color: AppColors.wine500),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          c.preview,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppText.small12.copyWith(
                            color: unread
                                ? AppColors.textPrimary
                                : AppColors.textSecondary,
                          ),
                        ),
                      ),
                      if (unread) ...[
                        const SizedBox(width: 8),
                        Container(
                          constraints: const BoxConstraints(minWidth: 22),
                          height: 22,
                          padding: const EdgeInsets.symmetric(horizontal: 6),
                          alignment: Alignment.center,
                          decoration: const BoxDecoration(
                            color: AppColors.wine700,
                            borderRadius: BorderRadius.all(Radius.circular(11)),
                          ),
                          child: Text(
                            '${c.unreadCount}',
                            style: AppText.caption11
                                .copyWith(color: AppColors.textOnBrand),
                          ),
                        ),
                      ],
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Rounded white search box used by Messages and Network.
class _SearchField extends StatelessWidget {
  const _SearchField({
    required this.controller,
    required this.hint,
    required this.onChanged,
  });

  final TextEditingController controller;
  final String hint;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 52,
      padding: const EdgeInsets.symmetric(horizontal: 18),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          const Icon(Icons.search_rounded,
              size: 20, color: AppColors.textTertiary),
          const SizedBox(width: 10),
          Expanded(
            child: TextField(
              controller: controller,
              onChanged: onChanged,
              style: AppText.body14,
              decoration: InputDecoration(
                hintText: hint,
                hintStyle:
                AppText.body14.copyWith(color: AppColors.textTertiary),
                border: InputBorder.none,
                isDense: true,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Empty extends StatelessWidget {
  const _Empty({required this.title, required this.text});

  final String title;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 40, horizontal: 24),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(28),
      ),
      child: Column(
        children: [
          const Icon(Icons.chat_bubble_outline_rounded,
              size: 32, color: AppColors.textTertiary),
          const SizedBox(height: 12),
          Text(title, style: AppText.title16),
          const SizedBox(height: 4),
          Text(text, textAlign: TextAlign.center, style: AppText.small12),
        ],
      ),
    );
  }
}