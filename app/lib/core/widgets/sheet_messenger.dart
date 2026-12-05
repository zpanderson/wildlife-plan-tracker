import 'package:material_ui/material_ui.dart';

/// A sheet's own messenger (S04-34 AC7): a message shown with [show] while
/// the sheet stays open, such as a failed write from it ("The feature
/// couldn't be deleted."), shows over the sheet's bottom, where it can be
/// read, rather than waiting under the sheet until it closes. It goes with
/// the sheet.
///
/// Wrap the sheet's content in it. The content keeps its own size, and
/// taps reach it through the message's area. Messages after a success
/// still go where the sheet's caller says (the Map tab's messenger, S04-32
/// AC1); [ScaffoldMessenger.of] under it still finds the one outside.
class SheetMessenger extends StatefulWidget {
  const SheetMessenger({super.key, required this.child});

  final Widget child;

  /// The [SheetMessenger] around [context], if any.
  static SheetMessengerState? maybeOf(BuildContext context) =>
      context.findAncestorStateOfType<SheetMessengerState>();

  @override
  State<SheetMessenger> createState() => SheetMessengerState();
}

class SheetMessengerState extends State<SheetMessenger> {
  final _messenger = GlobalKey<ScaffoldMessengerState>();

  /// Shows [message] over the sheet, replacing the one showing. False when
  /// the sheet has gone, so the caller can show it elsewhere.
  bool show(String message) {
    final messenger = _messenger.currentState;
    if (!mounted || messenger == null) return false;
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
    return true;
  }

  @override
  Widget build(BuildContext context) => Stack(
    children: [
      widget.child,
      // A Scaffold the size of the content, only for the messages: it
      // takes no taps, so the sheet under it works as before, and it is
      // transparent but for the message.
      Positioned.fill(
        child: IgnorePointer(
          child: ScaffoldMessenger(
            key: _messenger,
            child: const Scaffold(
              backgroundColor: Colors.transparent,
              body: SizedBox.shrink(),
            ),
          ),
        ),
      ),
    ],
  );
}
