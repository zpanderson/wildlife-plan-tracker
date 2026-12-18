/// The "Add photos" sheet's texts and the messages around taking, picking
/// and storing photos (S03-15 AC3, AC4, AC7, AC11, AC16, AC17).
library;

import 'photo_labels.dart';
import 'photo_screening.dart';
import 'prepared_photo.dart';

const addPhotosTitle = 'Add photos';
const takePhotoLabel = 'Take photo';
const chooseFromGalleryLabel = 'Choose from gallery';

/// The sheet's text when no more fit, e.g. "An entry can have up to 20
/// photos." (AC3).
String photosFullText(PhotoTarget target, {int limit = maxPhotosPerTarget}) =>
    '${target.aLabel} can have up to $limit photos.';

// AC4: what taking or picking gave.
const cameraDeniedMessage =
    'Camera access is off for Wildlife Plan Tracker. Allow it in Android '
    'Settings, or choose a photo from the gallery.';
const galleryDeniedMessage =
    'Photo access is off for Wildlife Plan Tracker. Allow it in Android '
    'Settings, or take a photo instead.';
const noCameraMessage =
    'This phone has no camera app that Wildlife Plan Tracker can use. '
    'Choose a photo from the gallery instead.';
const photoFailedMessage = "The photo couldn't be added. Try again.";

/// A failed save of two or more prepared photos (S04-34 AC8, v0.4.0
/// observation 46); one keeps [photoFailedMessage].
const photosFailedMessage = "The photos couldn't be added. Try again.";

/// The message when the save of [count] prepared photos fails: plural
/// for two or more (S04-34 AC8).
String photosNotAddedMessage(int count) =>
    count >= 2 ? photosFailedMessage : photoFailedMessage;

/// AC7: a camera photo got no position because location is off or
/// refused.
String locationOffForPhotosMessage(PhotoTarget target) =>
    'Location is off for Wildlife Plan Tracker, so photos you take use '
    '${switch (target) {
      PhotoTarget.entry => "the entry's location",
      PhotoTarget.feature => "the map feature's location",
    }}.';

// AC16: a camera photo's gallery copy wasn't saved.
const galleryRefusedMessage =
    "The photo was added, but it wasn't saved to the phone's gallery "
    'because storage access is off for Wildlife Plan Tracker. Allow it in '
    'Android Settings to keep a copy there.';
const galleryFailedMessage =
    "The photo was added, but it couldn't be saved to the phone's gallery. "
    "It's kept in the app.";

/// AC17: what the delete dialogs say about gallery copies (S03-16 AC8,
/// S03-17 AC3).
String galleryCopiesStayText(int count) => count == 1
    ? "The copy in the phone's gallery stays."
    : "Copies in the phone's gallery stay.";

// AC11: Property details' "Photos on this phone".
const photosOnPhoneTitle = 'Photos on this phone';

/// "34 photos · 182.4 MB".
String photoStorageLine(int count, String size) =>
    '${photoCountLabel(count)} · $size';

const photosOnPhoneText =
    'Not uploaded yet. Until Google Drive sync is set up, photos are kept on '
    "this phone. Photos you take in the app are also saved to the phone's "
    'gallery, in the album "Wildlife Plan Tracker". Uninstalling the app or '
    'clearing its storage deletes everything else, including captions and '
    'which entry each photo belongs to. To keep everything, export a backup '
    'from "Backup and restore".';

/// "2 photos you took aren't in the gallery and are kept only in the
/// app.", "1 photo you took isn't …".
String notInGalleryText(int count) => count == 1
    ? "1 photo you took isn't in the gallery and is kept only in the app."
    : "${photoCountLabel(count)} you took aren't in the gallery and are "
          'kept only in the app.';

// S03-16 and S03-17: the photo section, the form, the viewer and deletes.

const photosSectionTitle = 'Photos';
const addPhotosButton = 'Add photos';

/// S03-17 AC1: a feature with no photos.
const noPhotosYet = 'No photos yet.';

/// S03-16 AC2: Save while photos are still being prepared.
const savingPhotosLabel = 'Saving photos…';

/// S03-17 AC2: "2 photos added", "1 photo added".
String photosAddedMessage(int count) => '${photoCountLabel(count)} added';

// S03-16 AC5: leaving a form with new photos.
const keepEditingLabel = 'Keep editing';
const discardLabel = 'Discard';

/// The discard dialog's gallery sentence when every new item taken with
/// the camera has its gallery copy `saved` (S03-33 AC1).
const photosYouTookStayText =
    "Photos you took are still in the phone's gallery.";

/// S03-33 AC1: the discard dialog's gallery sentence, from the gallery
/// copies of the form's new items taken with the camera, photos and
/// receipt photos in one list. A copy not known yet (null: still being
/// prepared or saved) counts as not `saved`.
///
/// Every one `saved`: [photosYouTookStayText]. Otherwise only those not
/// `saved` are counted: "2 photos you took aren't saved in the phone's
/// gallery, so Discard deletes them.", "1 photo you took isn't …". Empty
/// with none taken with the camera.
String discardGalleryText(Iterable<GalleryCopyState?> cameraCopies) {
  var any = false;
  var notSaved = 0;
  for (final copy in cameraCopies) {
    any = true;
    if (copy != GalleryCopyState.saved) notSaved++;
  }
  if (!any) return '';
  if (notSaved == 0) return photosYouTookStayText;
  return notSaved == 1
      ? "1 photo you took isn't saved in the phone's gallery, so Discard "
            'deletes it.'
      : "${photoCountLabel(notSaved)} you took aren't saved in the phone's "
            'gallery, so Discard deletes them.';
}

String _photosAndFiles(int photos, int files, {String adjective = ''}) {
  final a = adjective.isEmpty ? '' : '$adjective ';
  final photoPart = photos == 1 ? '1 ${a}photo' : '$photos ${a}photos';
  final filePart = files == 1 ? '1 file' : '$files files';
  if (files <= 0) return photoPart;
  if (photos <= 0) return files == 1 ? '1 ${a}file' : '$files ${a}files';
  return '$photoPart and $filePart';
}

/// S03-16 AC5 and S03-18 AC8: "Discard 3 new photos?", "Discard 3 new
/// photos and 1 file?", "Discard 1 new file?".
String discardNewTitle(int photos, [int files = 0]) =>
    'Discard ${_photosAndFiles(photos, files, adjective: 'new')}?';

/// "They haven't been saved with the entry.", or "It hasn't …" for one.
String discardNewText(int photos, [int files = 0]) => photos + files == 1
    ? "It hasn't been saved with the entry."
    : "They haven't been saved with the entry.";

/// The delete dialog's line for an entry's or a feature's photos and files
/// (S03-16 AC13, S03-17 AC5, S03-18 AC7): "Its 3 photos are deleted with
/// it.", "Its 3 photos and 2 files are deleted with it.", "Its 1 file is
/// deleted with it.", then "Copies in the phone's gallery stay." when any
/// has a copy there, as the criteria write it. Empty with none.
///
/// With [census], what a census entry's delete takes besides ("counts",
/// "harvest details"; S07-7 AC9), named first: "Its counts are deleted with
/// it.", "Its counts and 2 photos are deleted with it.", "Its harvest
/// details, 1 photo and 2 files are deleted with it."
String deletedWithText(
  int photos, {
  int files = 0,
  bool anyInGallery = false,
  String? census,
}) {
  final items = photos + files;
  if (items <= 0 && census == null) return '';
  final String what;
  if (census == null) {
    what = _photosAndFiles(photos, files);
  } else if (items <= 0) {
    what = census;
  } else if (photos > 0 && files > 0) {
    what =
        '$census, ${photos == 1 ? '1 photo' : '$photos photos'} and '
        '${files == 1 ? '1 file' : '$files files'}';
  } else {
    what = '$census and ${_photosAndFiles(photos, files)}';
  }
  final verb = census == null && items == 1 ? 'is' : 'are';
  final line = 'Its $what $verb deleted with it.';
  return anyInGallery ? '$line ${galleryCopiesStayText(2)}' : line;
}

// S03-16 AC6 to AC10: the viewer.
const noCaptionText = 'No caption';
const includeInReportLabel = 'Include in report';
const notUploadedYetText = 'Not uploaded yet';
const editCaptionLabel = 'Edit caption';
const deletePhotoLabel = 'Delete photo';
const captionTitle = 'Caption';
const captionCancel = 'Cancel';
const captionSave = 'Save';
const deletePhotoTitle = 'Delete this photo?';
const deletePhotoCancel = 'Cancel';
const deletePhotoConfirm = 'Delete';
const photoDeletedMessage = 'Photo deleted';
const previewNotAvailableText = 'Preview not available on this phone';
const photoChangeFailedMessage = "The change couldn't be saved.";

/// "It will be removed from this entry.", "It will be removed from Feeder
/// 4." (S03-16 AC8, S03-17 AC3).
String photoRemovedFromText(String target) =>
    'It will be removed from $target.';
