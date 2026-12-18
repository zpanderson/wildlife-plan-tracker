import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../data/photo_intake.dart';
import '../data/photo_providers.dart';
import '../domain/photos/photo_labels.dart';
import '../domain/photos/photo_messages.dart';
import '../domain/photos/photo_screening.dart';
import '../domain/photos/prepared_photo.dart';
import '../platform/photo_source.dart';

export '../data/photo_intake.dart' show PhotoIntakeTarget;

/// What the user chose on the "Add photos" sheet.
enum AddPhotosChoice { camera, gallery }

/// The "Add photos" sheet (S03-15 AC3), shared by entries (S03-16), map
/// features (S03-17) and receipts (S03-18): "Take photo" and "Choose from
/// gallery". Its caller passes how many more fit ([remaining]) and the text
/// for when none do ([fullText]); with none, both rows are disabled and
/// the sheet shows that text.
///
/// Here in `core/widgets/` rather than a `features/photos/` folder, since
/// features never import one another (D10).
class AddPhotosSheet extends StatelessWidget {
  const AddPhotosSheet({
    super.key,
    required this.remaining,
    required this.fullText,
  });

  final int remaining;
  final String fullText;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final full = remaining <= 0;
    void choose(AddPhotosChoice choice) => Navigator.of(context).pop(choice);
    return SafeArea(
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
              child: Semantics(
                header: true,
                child: Text(addPhotosTitle, style: theme.textTheme.titleLarge),
              ),
            ),
            if (full)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                child: Text(fullText, style: theme.textTheme.bodyMedium),
              ),
            ListTile(
              minTileHeight: 56,
              leading: const Icon(Icons.photo_camera),
              title: const Text(takePhotoLabel),
              enabled: !full,
              onTap: full ? null : () => choose(AddPhotosChoice.camera),
            ),
            ListTile(
              minTileHeight: 56,
              leading: const Icon(Icons.photo_library),
              title: const Text(chooseFromGalleryLabel),
              enabled: !full,
              onTap: full ? null : () => choose(AddPhotosChoice.gallery),
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }
}

/// Opens the [AddPhotosSheet] and returns the choice, or null when it was
/// closed.
Future<AddPhotosChoice?> showAddPhotosSheet(
  BuildContext context, {
  required int remaining,
  required String fullText,
}) => showModalBottomSheet<AddPhotosChoice>(
  context: context,
  isScrollControlled: true,
  showDragHandle: true,
  builder: (context) =>
      AddPhotosSheet(remaining: remaining, fullText: fullText),
);

/// The messages shown at most once while a form or sheet is open (S03-15
/// AC7, AC16). A form keeps one for as long as it is open.
class PhotoNotices {
  bool _locationOff = false;
  bool _galleryRefused = false;
  bool _galleryFailed = false;

  /// The once-only messages [result] calls for that haven't been shown,
  /// marking them shown.
  ///
  /// Without [aboutStoredPhotos] the gallery copy messages, which say the
  /// photo was added, are left out and stay unshown: the photos were
  /// stored deleted with their feature (S04-36 AC4, D04-11), or not
  /// stored (S04-39).
  List<String> take(
    PhotoIntakeResult result,
    PhotoTarget target, {
    bool aboutStoredPhotos = true,
  }) {
    final messages = <String>[];
    if (result.locationOff && !_locationOff) {
      _locationOff = true;
      messages.add(locationOffForPhotosMessage(target));
    }
    if (!aboutStoredPhotos) return messages;
    if (result.galleryRefused && !_galleryRefused) {
      _galleryRefused = true;
      messages.add(galleryRefusedMessage);
    }
    if (result.galleryFailed && !_galleryFailed) {
      _galleryFailed = true;
      messages.add(galleryFailedMessage);
    }
    return messages;
  }
}

/// What [addPhotos]'s `onPrepared` did with the prepared photos: the
/// [messages] to show first and, with [storedDeleted], that they were
/// stored deleted with their feature, deleted meanwhile (S04-36), or with
/// [notStored], that none was stored (S04-39), so no message says they
/// were added (S04-36 AC4, D04-11; S04-39 AC1).
final class PreparedOutcome {
  const PreparedOutcome([this.messages = const [], this.storedDeleted = false])
    : notStored = false;

  /// Stored deleted with their feature: nothing is said of them.
  const PreparedOutcome.storedDeleted() : this(const [], true);

  /// None was stored (a failed save, or a refusal): [messages] say so,
  /// and the gallery copy messages are left out (S04-39 AC1).
  const PreparedOutcome.notStored(this.messages)
    : storedDeleted = false,
      notStored = true;

  final List<String> messages;
  final bool storedDeleted;
  final bool notStored;

  /// Whether the photos were stored live, so the gallery copy messages
  /// about them are true.
  bool get aboutStoredPhotos => !storedDeleted && !notStored;
}

/// The message for [failure] (S03-15 AC4).
String photoSourceMessage(PhotoSourceFailure failure) => switch (failure) {
  PhotoSourceFailure.cameraDenied => cameraDeniedMessage,
  PhotoSourceFailure.galleryDenied => galleryDeniedMessage,
  PhotoSourceFailure.noCamera => noCameraMessage,
  PhotoSourceFailure.failed => photoFailedMessage,
};

/// Adds photos to [target]: opens the sheet, then the camera or the
/// gallery, stores and reads what comes back (`PhotoIntake`), and shows
/// what the user needs to know in one snackbar. Returns the photos
/// prepared, in order; none when the user backed out or nothing could be
/// added. Nothing is asked of the phone before the user taps a row
/// (S03-15 AC4).
///
/// With [only], that source opens at once, without the sheet (a
/// harvest's "Take photo", S07-11 AC6); when no more photos fit, the
/// sheet's text for that says so instead.
///
/// [notices] keeps the once-only messages to once while the caller's form
/// is open; without it they are once for this sheet.
///
/// [onPicked] is told how many photos came back, and from where, before
/// they are prepared, so the caller can show them with a progress indicator
/// (S03-16 AC2, S03-17 AC2) and count them toward the limit and in its
/// discard dialog (D03-172, D03-173). [onPrepared] gets the prepared
/// photos before the snackbar shows, and returns messages to show first:
/// S03-17 saves them there and says "2 photos added". When it says they
/// were stored deleted (S04-36), or not stored (S04-39), the gallery copy
/// messages about them are left out too (D04-11) and stay unshown in
/// [notices]; the intake's messages and the location notice still show.
/// Both are called even when the caller's widget has gone meanwhile, so
/// they must not use its `ref` or `context`.
///
/// [onMessage] shows the flow's snackbar text, every message of it (a
/// refused camera or gallery, [onPrepared]'s, the intake's and the
/// once-only ones): the feature sheet passes the Map tab's messenger
/// (S04-32 AC1, D04-10). Without it, they show in the messenger nearest
/// [context], as the entry form's do.
Future<List<PreparedPhoto>> addPhotos(
  BuildContext context,
  WidgetRef ref, {
  required PhotoIntakeTarget target,
  AddPhotosChoice? only,
  PhotoNotices? notices,
  void Function(int count, PhotoOrigin origin)? onPicked,
  Future<PreparedOutcome> Function(List<PreparedPhoto> photos)? onPrepared,
  ValueChanged<String>? onMessage,
}) async {
  // Photos still being prepared from an earlier pick count too (D03-172).
  final remaining = target.remaining;
  final fullText = photosFullText(target.kind, limit: target.limit);
  if (only != null && remaining <= 0) {
    _show(onMessage ?? _snackBarIn(ScaffoldMessenger.of(context)), [fullText]);
    return const [];
  }
  final choice =
      only ??
      await showAddPhotosSheet(
        context,
        remaining: remaining,
        fullText: fullText,
      );
  if (choice == null || !context.mounted) return const [];
  final source = ref.read(photoSourceProvider);
  final picked = switch (choice) {
    AddPhotosChoice.camera => await source.takePhoto(),
    AddPhotosChoice.gallery => await source.pickPhotos(remaining),
  };
  if (!context.mounted) {
    for (final photo in picked.photos) {
      await photo.delete();
    }
    return const [];
  }
  // Read before the awaits below, as a messenger is.
  final show = onMessage ?? _snackBarIn(ScaffoldMessenger.of(context));
  if (picked.failure case final failure?) {
    _show(show, [photoSourceMessage(failure)]);
    return const [];
  }
  if (picked.isCanceled) return const [];
  final intake = ref.read(photoIntakeProvider);
  final origin = choice == AddPhotosChoice.camera
      ? PhotoOrigin.camera
      : PhotoOrigin.gallery;
  onPicked?.call(picked.photos.length, origin);
  final result = await intake.prepare(picked.photos, target, origin: origin);
  final first = onPrepared == null
      ? const PreparedOutcome()
      : await onPrepared(result.photos);
  _show(show, [
    ...first.messages,
    ...result.messages,
    ...(notices ?? PhotoNotices()).take(
      result,
      target.kind,
      aboutStoredPhotos: first.aboutStoredPhotos,
    ),
  ]);
  return result.photos;
}

/// Shows a message as a snackbar in [messenger].
ValueChanged<String> _snackBarIn(ScaffoldMessengerState messenger) =>
    (message) => messenger.showSnackBar(SnackBar(content: Text(message)));

/// Shows [messages] as one message, one per line, through [show].
void _show(ValueChanged<String> show, List<String> messages) {
  if (messages.isEmpty) return;
  show(messages.join('\n'));
}
