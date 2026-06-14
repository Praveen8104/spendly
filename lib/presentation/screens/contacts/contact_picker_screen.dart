import 'package:flutter/material.dart';
import 'package:flutter_contacts/flutter_contacts.dart';

import '../../../core/theme/app_colors.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/glass_card.dart';

/// A contact the user chose to split with / add as a friend.
class ContactPick {
  final String name;
  final String? phone;

  /// Whether the user asked to keep them in their Friends list.
  final bool save;

  const ContactPick({required this.name, this.phone, required this.save});
}

/// In-app, searchable device-contact picker. Pops a `List<ContactPick>`.
///
/// In [multiSelect] mode the user ticks several contacts and confirms with the
/// bottom button (one tap each toggles); otherwise tapping a contact returns it
/// immediately. Only the chosen contacts are ever used — nothing is bulk-imported.
class ContactPickerScreen extends StatefulWidget {
  final bool showSaveToggle;
  final bool initialSave;
  final bool multiSelect;

  const ContactPickerScreen({
    super.key,
    this.showSaveToggle = true,
    this.initialSave = false,
    this.multiSelect = false,
  });

  @override
  State<ContactPickerScreen> createState() => _ContactPickerScreenState();
}

enum _PermState { loading, granted, denied }

class _ContactPickerScreenState extends State<ContactPickerScreen> {
  _PermState _state = _PermState.loading;
  List<Contact> _contacts = const [];
  String _query = '';
  bool _save = false;
  bool _busy = false; // resolving phone number(s)
  final Map<String, Contact> _selected = {}; // multi-select set, by contact id

  @override
  void initState() {
    super.initState();
    _save = widget.initialSave;
    _load();
  }

  Future<void> _load() async {
    setState(() => _state = _PermState.loading);
    final status =
        await FlutterContacts.permissions.request(PermissionType.read);
    final granted = status == PermissionStatus.granted ||
        status == PermissionStatus.limited;
    if (!mounted) return;
    if (!granted) {
      setState(() => _state = _PermState.denied);
      return;
    }
    final contacts = await FlutterContacts.getAll();
    contacts.sort((a, b) => (a.displayName ?? '')
        .toLowerCase()
        .compareTo((b.displayName ?? '').toLowerCase()));
    if (!mounted) return;
    setState(() {
      _contacts = contacts;
      _state = _PermState.granted;
    });
  }

  /// Resolves a contact's first phone number (lazy — names are fetched up front).
  Future<String?> _phoneOf(Contact c) async {
    final id = c.id;
    if (id == null) return null;
    final full =
        await FlutterContacts.get(id, properties: {ContactProperty.phone});
    if (full != null && full.phones.isNotEmpty) {
      return full.phones.first.number.trim();
    }
    return null;
  }

  ContactPick _toPick(Contact c, String? phone) => ContactPick(
        name: (c.displayName ?? '').trim().isEmpty
            ? 'Contact'
            : (c.displayName ?? '').trim(),
        phone: (phone == null || phone.isEmpty) ? null : phone,
        save: _save,
      );

  // Single-select: return one immediately.
  Future<void> _pickOne(Contact c) async {
    if (_busy) return;
    setState(() => _busy = true);
    String? phone;
    try {
      phone = await _phoneOf(c);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
    if (!mounted) return;
    Navigator.of(context).pop([_toPick(c, phone)]);
  }

  void _toggle(Contact c) {
    final id = c.id;
    if (id == null) return;
    setState(() {
      if (_selected.containsKey(id)) {
        _selected.remove(id);
      } else {
        _selected[id] = c;
      }
    });
  }

  // Multi-select: resolve phones for everything ticked, then return the list.
  Future<void> _confirmMulti() async {
    if (_busy || _selected.isEmpty) return;
    setState(() => _busy = true);
    try {
      final picks = <ContactPick>[];
      for (final c in _selected.values) {
        picks.add(_toPick(c, await _phoneOf(c)));
      }
      if (!mounted) return;
      Navigator.of(context).pop(picks);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  List<Contact> get _filtered {
    final q = _query.trim().toLowerCase();
    if (q.isEmpty) return _contacts;
    return _contacts
        .where((c) => (c.displayName ?? '').toLowerCase().contains(q))
        .toList();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
          title: Text(widget.multiSelect ? 'Select Contacts' : 'Pick a Contact')),
      body: switch (_state) {
        _PermState.loading => const Center(child: CircularProgressIndicator()),
        _PermState.denied => _DeniedView(onRetry: _load),
        _PermState.granted => _list(),
      },
      bottomNavigationBar: widget.multiSelect && _selected.isNotEmpty
          ? Container(
              decoration: BoxDecoration(
                color: AppColors.backgroundElevated,
                border: Border(
                    top: BorderSide(color: AppColors.border, width: 1)),
              ),
              child: SafeArea(
                top: false,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
                  child: GestureDetector(
                    onTap: _busy ? null : _confirmMulti,
                    child: Container(
                      height: 52,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        gradient: AppColors.primaryGradient,
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: _busy
                          ? const SizedBox(
                              width: 22,
                              height: 22,
                              child: CircularProgressIndicator(
                                  strokeWidth: 2.4, color: Colors.white))
                          : Text(
                              'Add ${_selected.length} '
                              '${_selected.length == 1 ? "person" : "people"}',
                              style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 16,
                                  fontWeight: FontWeight.w600)),
                    ),
                  ),
                ),
              ),
            )
          : null,
    );
  }

  Widget _list() {
    final filtered = _filtered;
    return Column(
      children: [
        if (widget.showSaveToggle)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
            child: GlassCard(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 2),
              child: SwitchListTile(
                contentPadding: EdgeInsets.zero,
                value: _save,
                activeThumbColor: AppColors.primaryBright,
                title: Text('Save to Friends',
                    style:
                        TextStyle(color: AppColors.textPrimary, fontSize: 14)),
                subtitle: Text(
                    _save
                        ? 'Adds them to your Friends list'
                        : 'Use just once, without keeping them',
                    style: TextStyle(color: AppColors.textMuted, fontSize: 12)),
                onChanged: (v) => setState(() => _save = v),
              ),
            ),
          ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
          child: TextField(
            onChanged: (v) => setState(() => _query = v),
            style: TextStyle(color: AppColors.textPrimary),
            decoration: InputDecoration(
              hintText: 'Search contacts',
              hintStyle: TextStyle(color: AppColors.textMuted),
              prefixIcon:
                  Icon(Icons.search_rounded, color: AppColors.textSecondary),
              filled: true,
              fillColor: AppColors.glassFill,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
                borderSide: BorderSide.none,
              ),
            ),
          ),
        ),
        if (_busy && !widget.multiSelect)
          const LinearProgressIndicator(minHeight: 2),
        Expanded(
          child: filtered.isEmpty
              ? const Center(
                  child: EmptyState(
                    icon: Icons.contacts_rounded,
                    title: 'No contacts found',
                    message: 'Try a different search.',
                  ),
                )
              : ListView.builder(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                  itemCount: filtered.length,
                  itemBuilder: (_, i) {
                    final c = filtered[i];
                    final name = (c.displayName ?? '').trim();
                    final initial =
                        name.isNotEmpty ? name[0].toUpperCase() : '?';
                    final selected = _selected.containsKey(c.id);
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: GlassCard(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 14, vertical: 12),
                        onTap: () =>
                            widget.multiSelect ? _toggle(c) : _pickOne(c),
                        child: Row(
                          children: [
                            CircleAvatar(
                              radius: 20,
                              backgroundColor:
                                  AppColors.primary.withValues(alpha: 0.25),
                              child: Text(initial,
                                  style: TextStyle(
                                      color: AppColors.primaryBright,
                                      fontWeight: FontWeight.bold)),
                            ),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Text(
                                name.isEmpty ? 'Unnamed' : name,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                    color: AppColors.textPrimary,
                                    fontWeight: FontWeight.w500),
                              ),
                            ),
                            if (widget.multiSelect)
                              Icon(
                                  selected
                                      ? Icons.check_circle_rounded
                                      : Icons.radio_button_unchecked_rounded,
                                  color: selected
                                      ? AppColors.primaryBright
                                      : AppColors.textMuted)
                            else
                              Icon(Icons.add_circle_outline_rounded,
                                  color: AppColors.textMuted),
                          ],
                        ),
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }
}

class _DeniedView extends StatelessWidget {
  final VoidCallback onRetry;
  const _DeniedView({required this.onRetry});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.contacts_rounded, color: AppColors.textMuted, size: 48),
            const SizedBox(height: 16),
            Text('Contacts permission needed',
                textAlign: TextAlign.center,
                style: TextStyle(
                    color: AppColors.textPrimary,
                    fontSize: 16,
                    fontWeight: FontWeight.w600)),
            const SizedBox(height: 8),
            Text(
                'Allow access so you can pick people to split with. '
                'If you denied it permanently, enable Contacts for Spendly in '
                'system settings.',
                textAlign: TextAlign.center,
                style: TextStyle(color: AppColors.textMuted, fontSize: 13)),
            const SizedBox(height: 20),
            FilledButton(onPressed: onRetry, child: const Text('Try again')),
          ],
        ),
      ),
    );
  }
}
