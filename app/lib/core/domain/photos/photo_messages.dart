/// The "Add photos" sheet's texts and the messages around taking, picking
/// and storing photos (S03-15 AC3, AC4, AC7, AC11, AC16, AC17).
library;

import 'photo_labels.dart';
import 'photo_screening.dart';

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
