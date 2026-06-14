import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/utils/formatters.dart';
import '../../../domain/entities/friend.dart';
import '../../../domain/value_objects/money.dart';
import '../../state/spendly_cubit.dart';
import '../../state/spendly_state.dart';
import '../../widgets/app_sheet.dart';
import '../../widgets/app_toast.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/glass_card.dart';
import '../contacts/contact_picker_screen.dart';
import 'settle_up_screen.dart';

/// How the Friends list is ordered.
enum FriendSort {
  smart('Smart'),
  nameAsc('Name (A–Z)'),
  amountDesc('Amount (high–low)');

  const FriendSort(this.label);
  final String label;
}

class SplitHubScreen extends StatefulWidget {
  const SplitHubScreen({super.key});

  @override
  State<SplitHubScreen> createState() => _SplitHubScreenState();
}

class _SplitHubScreenState extends State<SplitHubScreen> {
  FriendSort _sort = FriendSort.smart;

  /// Smart order: friends with an outstanding balance first, highest amount
  /// first; everyone settled falls below, sorted alphabetically.
  List<Friend> _sortedFriends(SpendlyState state) {
    final list = [...state.savedFriends];
    int byName(Friend a, Friend b) =>
        a.name.toLowerCase().compareTo(b.name.toLowerCase());
    switch (_sort) {
      case FriendSort.nameAsc:
        list.sort(byName);
      case FriendSort.amountDesc:
        list.sort((a, b) => state
            .netWithFriend(b.id)
            .abs()
            .compareTo(state.netWithFriend(a.id).abs()));
      case FriendSort.smart:
        list.sort((a, b) {
          final oa = state.netWithFriend(a.id).abs();
          final ob = state.netWithFriend(b.id).abs();
          final aHas = oa != 0;
          final bHas = ob != 0;
          if (aHas != bHas) return aHas ? -1 : 1;
          if (aHas && bHas) return ob.compareTo(oa);
          return byName(a, b);
        });
    }
    return list;
  }

  /// One-time split participants (picked from contacts but not saved as
  /// friends). Outstanding balances first, then alphabetical.
  List<Friend> _others(SpendlyState state) {
    final list = state.friends.where((f) => !f.isSaved).toList();
    list.sort((a, b) {
      final oa = state.netWithFriend(a.id).abs();
      final ob = state.netWithFriend(b.id).abs();
      if ((oa != 0) != (ob != 0)) return oa != 0 ? -1 : 1;
      if (oa != 0 && ob != 0) return ob.compareTo(oa);
      return a.name.toLowerCase().compareTo(b.name.toLowerCase());
    });
    return list;
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<SpendlyCubit, SpendlyState>(
      builder: (context, state) {
        final friends = _sortedFriends(state);
        final others = _others(state);
        return ListView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 150),
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('Split Hub',
                    style: TextStyle(
                        color: AppColors.textPrimary,
                        fontSize: 24,
                        fontWeight: FontWeight.bold)),
                IconButton(
                  onPressed: () => _addFriendDialog(context),
                  icon: Icon(Icons.person_add_rounded,
                      color: AppColors.primaryBright),
                ),
              ],
            ),
            const SizedBox(height: 8),
            _SummaryCard(state: state),
            const SizedBox(height: 16),
            Row(
              children: [
                Text('Friends',
                    style: TextStyle(
                        color: AppColors.textPrimary,
                        fontSize: 16,
                        fontWeight: FontWeight.w600)),
                const Spacer(),
                if (friends.isNotEmpty) _SortButton(
                  current: _sort,
                  onChanged: (s) => setState(() => _sort = s),
                ),
              ],
            ),
            const SizedBox(height: 12),
            if (friends.isEmpty)
              GlassCard(
                child: EmptyState(
                  icon: Icons.group_rounded,
                  title: 'No friends yet',
                  message: 'Add a friend to start splitting bills and '
                      'tracking who owes who.',
                  actionLabel: 'Add friend',
                  onAction: () => _addFriendDialog(context),
                ),
              )
            else
              ...friends.map((f) => Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: _FriendTile(friend: f, state: state),
                  )),
            // People you split a bill with but didn't save as friends.
            if (others.isNotEmpty) ...[
              const SizedBox(height: 20),
              Text('Others',
                  style: TextStyle(
                      color: AppColors.textPrimary,
                      fontSize: 16,
                      fontWeight: FontWeight.w600)),
              const SizedBox(height: 2),
              Text('People you split with but haven’t saved',
                  style: TextStyle(color: AppColors.textMuted, fontSize: 12)),
              const SizedBox(height: 12),
              ...others.map((f) => Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: _FriendTile(friend: f, state: state),
                  )),
            ],
          ],
        );
      },
    );
  }

  void _addFriendDialog(BuildContext context) {
    final nameController = TextEditingController();
    final upiController = TextEditingController();
    String? pickedPhone;
    final cubit = context.read<SpendlyCubit>();
    showAppSheet(
      context,
      title: 'Add Friend',
      primaryLabel: 'Add Friend',
      children: [
        _ImportFromContactsButton(
          onPicked: (picks) {
            if (picks.length == 1) {
              // One contact → prefill the form so a UPI can be added too.
              nameController.text = picks.first.name;
              pickedPhone = picks.first.phone;
            } else {
              // Several → add them all as friends at once, close the sheet.
              for (final p in picks) {
                cubit.addParticipantFromContact(
                    name: p.name, phone: p.phone, save: true);
              }
              Navigator.of(context).pop();
              showToast(context, 'Added ${picks.length} friends',
                  type: ToastType.success);
            }
          },
        ),
        const SizedBox(height: 12),
        AppField(controller: nameController, label: 'Name'),
        AppField(
            controller: upiController,
            label: 'UPI ID (optional)',
            textCapitalization: TextCapitalization.none),
      ],
      onPrimary: () {
        final name = nameController.text.trim();
        if (name.isEmpty) return;
        final upi = upiController.text.trim().isEmpty
            ? null
            : upiController.text.trim();
        if (pickedPhone != null) {
          cubit.addParticipantFromContact(
              name: name, phone: pickedPhone, upiId: upi, save: true);
        } else {
          final now = DateTime.now();
          cubit.upsertFriend(Friend(
            id: 'friend_${now.microsecondsSinceEpoch}',
            name: name,
            upiId: upi,
          ));
        }
        Navigator.of(context).pop();
      },
    );
  }
}

/// Opens the multi-select contact picker and reports the chosen contacts back.
class _ImportFromContactsButton extends StatelessWidget {
  final ValueChanged<List<ContactPick>> onPicked;
  const _ImportFromContactsButton({required this.onPicked});

  @override
  Widget build(BuildContext context) {
    return GlassCard(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      onTap: () async {
        final picks = await Navigator.of(context).push<List<ContactPick>>(
          MaterialPageRoute(
            builder: (_) => const ContactPickerScreen(
                showSaveToggle: false, multiSelect: true),
          ),
        );
        if (picks != null && picks.isNotEmpty) onPicked(picks);
      },
      child: Row(
        children: [
          Icon(Icons.contacts_rounded, color: AppColors.primaryBright),
          const SizedBox(width: 12),
          Expanded(
            child: Text('Import from contacts',
                style: TextStyle(
                    color: AppColors.textPrimary,
                    fontWeight: FontWeight.w500)),
          ),
          Icon(Icons.chevron_right_rounded, color: AppColors.textMuted),
        ],
      ),
    );
  }
}

class _SortButton extends StatelessWidget {
  final FriendSort current;
  final ValueChanged<FriendSort> onChanged;
  const _SortButton({required this.current, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    return PopupMenuButton<FriendSort>(
      icon: Icon(Icons.sort_rounded, color: AppColors.textSecondary),
      color: AppColors.backgroundElevated,
      initialValue: current,
      onSelected: onChanged,
      itemBuilder: (_) => FriendSort.values
          .map((s) => PopupMenuItem(
                value: s,
                child: Text(s.label,
                    style: TextStyle(
                      color: s == current
                          ? AppColors.primaryBright
                          : AppColors.textPrimary,
                    )),
              ))
          .toList(),
    );
  }
}

class _SummaryCard extends StatelessWidget {
  final SpendlyState state;
  const _SummaryCard({required this.state});

  @override
  Widget build(BuildContext context) {
    return GlassCard(
      gradient: AppColors.heroGradient,
      glowColor: AppColors.glow,
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Owed to you',
                    style: TextStyle(color: AppColors.textSecondary, fontSize: 13)),
                Text(Formatters.money(state.owedToYou),
                    style: TextStyle(
                        color: AppColors.income,
                        fontSize: 22,
                        fontWeight: FontWeight.bold)),
              ],
            ),
          ),
          Container(width: 1, height: 40, color: AppColors.glassStroke),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(left: 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('You owe',
                      style:
                          TextStyle(color: AppColors.textSecondary, fontSize: 13)),
                  Text(Formatters.money(state.youOwe),
                      style: TextStyle(
                          color: AppColors.expense,
                          fontSize: 22,
                          fontWeight: FontWeight.bold)),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _FriendTile extends StatelessWidget {
  final Friend friend;
  final SpendlyState state;
  const _FriendTile({required this.friend, required this.state});

  @override
  Widget build(BuildContext context) {
    final net = state.netWithFriend(friend.id);
    final settled = net == 0;
    final theyOwe = net > 0;
    final color = settled
        ? AppColors.textMuted
        : (theyOwe ? AppColors.income : AppColors.expense);
    return GlassCard(
      onTap: () => Navigator.of(context).push(
        MaterialPageRoute(builder: (_) => SettleUpScreen(friendId: friend.id)),
      ),
      child: Row(
        children: [
          CircleAvatar(
            radius: 22,
            backgroundColor: AppColors.primary.withValues(alpha: 0.25),
            child: Icon(Icons.person_rounded, color: AppColors.primaryBright),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(friend.name,
                    style: TextStyle(
                        color: AppColors.textPrimary,
                        fontSize: 15,
                        fontWeight: FontWeight.w600)),
                if (friend.upiId != null)
                  Text(friend.upiId!,
                      style: TextStyle(
                          color: AppColors.textMuted, fontSize: 12)),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                settled
                    ? 'Settled'
                    : Formatters.money(Money(net.abs(), state.currency)),
                style: TextStyle(color: color, fontWeight: FontWeight.w600),
              ),
              if (!settled)
                Text(theyOwe ? 'owes you' : 'you owe',
                    style: TextStyle(color: AppColors.textMuted, fontSize: 11)),
            ],
          ),
          // Promote a one-time participant into the saved Friends list.
          if (!friend.isSaved)
            IconButton(
              tooltip: 'Save to Friends',
              visualDensity: VisualDensity.compact,
              icon: Icon(Icons.person_add_alt_1_rounded,
                  color: AppColors.primaryBright, size: 20),
              onPressed: () => context
                  .read<SpendlyCubit>()
                  .upsertFriend(friend.copyWith(isSaved: true)),
            ),
        ],
      ),
    );
  }
}
