import 'package:material_ui/material_ui.dart';

/// [padding] with room below it for Android's navigation bar (S04-43).
///
/// Android 15 and later draw the app edge to edge, behind the navigation
/// bar, and Flutter reports the bar's height as the bottom of
/// `MediaQuery.paddingOf`. A scroll view with padding of its own doesn't
/// add it (a `ListView` with no padding does), and a modal sheet keeps only
/// its top clear, so the last controls of a page or sheet would end under
/// the bar. Give this to the padding of a scroll view, or of a sheet's
/// content, that reaches the bottom of the screen.
///
/// It adds the padding, not the view padding: with the keyboard up, the
/// keyboard covers the bar, the padding's bottom is what it leaves (none)
/// and nothing shows between the form and the keyboard (D04-5). Inside the
/// shell, whose navigation bar already keeps clear of the system's, it adds
/// nothing; and with no inset it adds nothing.
EdgeInsets padAboveSystemBar(BuildContext context, EdgeInsets padding) =>
    padding.copyWith(
      bottom: padding.bottom + MediaQuery.paddingOf(context).bottom,
    );
