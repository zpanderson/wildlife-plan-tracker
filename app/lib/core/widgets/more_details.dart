import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../app/app_theme.dart';
import '../data/providers.dart';

/// "More details" (S08-2; ux-review.md 3.4, Q289): one expanding row for a
/// form's optional fields. Closed, the fields stay built ([Visibility]
/// with `maintainState`), so the form still checks them; a form opens it
/// when one of them is filled or has an error. [open] and [onToggle] are
/// the form's; [RememberedMoreDetails] keeps them on the phone.
class MoreDetails extends StatelessWidget {
  const MoreDetails({
    super.key,
    required this.open,
    required this.onToggle,
    required this.children,
    this.label = moreDetailsLabel,
    this.toggleKey = const ValueKey('more-details'),
    this.fieldsKey = const ValueKey('more-details-fields'),
  });

  final bool open;
  final VoidCallback onToggle;
  final List<Widget> children;
  final String label;

  /// The keys of the row and of the fields' column, for finding them in
  /// tests.
  final Key toggleKey;
  final Key fieldsKey;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Semantics(
        expanded: open,
        child: ListTile(
          key: toggleKey,
          minTileHeight: 56,
          contentPadding: const EdgeInsets.symmetric(horizontal: 4),
          title: Text(label, style: Theme.of(context).sectionText),
          trailing: Icon(open ? Icons.expand_less : Icons.expand_more),
          onTap: onToggle,
        ),
      ),
      const SizedBox(height: AppSpace.s),
      Visibility(
        visible: open,
        maintainState: true,
        child: Column(
          key: fieldsKey,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: children,
        ),
      ),
    ],
  );
}

/// The fold's word.
const moreDetailsLabel = 'More details';

/// [MoreDetails] that remembers on this phone whether it was left open
/// (S08-2, Q289): [form] names the fold's setting (`moreDetails.<form>`,
/// `MoreDetailsStore`). It opens as it was left. [openAtStart] opens it
/// when it turns true (a field under it holds a value when the form
/// opens, S08-4 L2); the user can still close it. While [forceOpen] (a
/// field under it has an error) it stays open and a tap doesn't close it.
/// Each change of [openRequest] opens it (S11-2: the form filled a field
/// under it), and the user can close it again.
/// A setting that can't be read or written leaves it closed and the tap
/// still works.
class RememberedMoreDetails extends ConsumerStatefulWidget {
  const RememberedMoreDetails({
    super.key,
    required this.form,
    required this.children,
    this.openAtStart = false,
    this.forceOpen = false,
    this.openRequest = 0,
    this.label = moreDetailsLabel,
    this.toggleKey = const ValueKey('more-details'),
    this.fieldsKey = const ValueKey('more-details-fields'),
  });

  final String form;
  final List<Widget> children;
  final bool openAtStart;
  final bool forceOpen;
  final int openRequest;
  final String label;
  final Key toggleKey;
  final Key fieldsKey;

  @override
  ConsumerState<RememberedMoreDetails> createState() =>
      _RememberedMoreDetailsState();
}

class _RememberedMoreDetailsState extends ConsumerState<RememberedMoreDetails> {
  /// Whether it is open: as read from the phone, opened by [openAtStart],
  /// then as tapped.
  bool _open = false;

  /// Whether a tap came before the read answered; the tap wins.
  bool _tapped = false;

  @override
  void initState() {
    super.initState();
    _open = widget.openAtStart;
    unawaited(_read());
  }

  @override
  void didUpdateWidget(RememberedMoreDetails old) {
    super.didUpdateWidget(old);
    if (widget.openAtStart && !old.openAtStart) _open = true;
    if (widget.openRequest != old.openRequest) _open = true;
  }

  Future<void> _read() async {
    bool open;
    try {
      open = await ref.read(moreDetailsStoreProvider).isOpen(widget.form);
    } on Exception {
      return;
    }
    if (!mounted || _tapped || !open || _open) return;
    setState(() => _open = true);
  }

  void _toggle() {
    if (widget.forceOpen) return;
    final open = !_open;
    setState(() {
      _tapped = true;
      _open = open;
    });
    unawaited(_write(open));
  }

  Future<void> _write(bool open) async {
    try {
      await ref.read(moreDetailsStoreProvider).setOpen(widget.form, open);
    } on Exception {
      // Kept for this visit only.
    }
  }

  @override
  Widget build(BuildContext context) => MoreDetails(
    open: _open || widget.forceOpen,
    onToggle: _toggle,
    label: widget.label,
    toggleKey: widget.toggleKey,
    fieldsKey: widget.fieldsKey,
    children: widget.children,
  );
}
