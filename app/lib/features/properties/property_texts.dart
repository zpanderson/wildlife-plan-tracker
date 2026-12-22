/// The texts of the property form and Property details (S01-7, S03-1,
/// S03-29), in one place so screens and tests use the same words.
library;

import '../../core/app/property_labels.dart';

export '../../core/app/property_labels.dart';

// The form.
const addPropertyTitle = 'Add property';
const editPropertyTitle = editPropertyLabel;
const saveLabel = 'Save';

/// A failed Save (S04-34 AC9).
const propertySaveFailedMessage = "The property couldn't be saved.";
const nameLabel = 'Name';
const totalAcresLabel = 'Total acres';
const wildlifeAcresLabel = 'Wildlife acres';

// Additional counties (S03-29 AC8).
const additionalCountiesLabel = 'Additional counties';
const addCountyLabel = 'Add county';
// S09-4 (R3): explanations shortened.
const additionalCountiesHelper = 'Counties besides the one above.';
const countyListFailedMessage = "The county list couldn't be loaded.";

/// The tooltip of an additional county's remove button: "Remove Burnet
/// County".
String removeCountyTooltip(String countyName) => 'Remove $countyName';

// Annual report (S03-1 AC1 to AC3).
const annualReportHeading = 'Annual report';
const reportRequiredLabel = 'Report required';
const dueDateLabel = 'Due date';
const dueMonthLabel = 'Month';
const dueDayLabel = 'Day';
const clearDueDateLabel = 'Clear';
const useSuggestionLabel = 'Use';

// Where the property is (S03-29 AC8).
const whereHeading = 'Where the property is';
const streetAddressLabel = 'Street address';
const cityLabel = 'City';
const stateLabel = 'State';
const zipLabel = 'ZIP';
const locationLabel = 'Location';
const locationHelper =
    'Directions from the nearest town, or a 911 or gate address.';
const legalDescriptionLabel = 'Legal description';
const legalDescriptionHelper = 'As on your deed or appraisal records.';
const highFenceLabel = 'High fence';
const highFenceNoteLabel = 'High fence note';

// Address suggestions (S04-3 AC4, AC7; design 4.1's notice).
const addressLookupNotice =
    'With signal, the address you type is sent to Google to suggest '
    'matches.';
const suggestionsHeading = 'Suggested addresses, from Google';
const hideSuggestionsTooltip = 'Hide suggestions';

// Appraisal account numbers (S01-7, S03-29 AC26).
const accountNumbersHeading = 'Appraisal account numbers';
const accountNumberLabel = 'Account number';
const accountCountyLabel = 'County';
const addAccountNumberLabel = 'Add account number';
const removeAccountNumberTooltip = 'Remove account number';

/// A county on an account row that isn't one of the property's: "Burnet
/// County (not on this property)".
String notOnPropertyLabel(String countyName) =>
    '$countyName (not on this property)';

// Owners (S03-29 AC8, AC10).
const ownersHeading = 'Owners';

/// Property details' cards (S09-3, R1) and their "Add …" links.
const landHeading = 'Land';
const mapHeading = 'Map';
const addOwnersLabel = 'Add owners';

/// The link for a card's unset rows (S09-3, R1): "Add ecoregion", "Add
/// ecoregion and website", "Add 4 more details"; null when none is unset.
String? addMissingLabel(List<String> labels) => switch (labels) {
  [] => null,
  [final one] => 'Add ${one.toLowerCase()}',
  [final a, final b] => 'Add ${a.toLowerCase()} and ${b.toLowerCase()}',
  _ => 'Add ${labels.length} more details',
};
const ownerNameLabel = 'Name';
const ownerStreetLabel = 'Street or PO box';
const phoneLabel = 'Phone';
const removeOwnerLabel = 'Remove owner';
const moveUpLabel = 'Move up';
const addOwnerLabel = 'Add owner';

/// An owner card's box under Name (S04-44). The wording is the owner's
/// call (Q187); this is the recommended text meanwhile.
const mailingIsPropertyAddressLabel =
    "Mailing address is the property's address";

/// Under that box while the property's physical address is empty (S04-44
/// AC1).
const typePropertyAddressFirstHint = "Type the property's address above first.";

// Property details (S03-1 AC4 to AC6, S03-29 AC13, AC27).
const editLabel = 'Edit';
const notSetLabel = 'Not set';
const noneLabel = 'None';
const countyLabelText = 'County';
const ecoregionLabelText = 'Ecoregion';
const physicalAddressLabel = 'Physical address';
const appraisalDistrictHeading = 'Appraisal district';
const districtNameLabel = 'Name';
const districtWebsiteLabel = 'Website';
const districtPhoneLabel = 'Phone';
const districtAddressLabel = 'Address';

/// An owner's unset fields, named in the Owners card's "Add …" link (S09-3,
/// D09-1), where "No mailing address" and "No phone" were.
const mailingAddressLabel = 'Mailing address';
const noOwnersLabel = 'No owners listed. Add them in Edit property.';
const propertyMissingMessage = 'This property no longer exists.';
const propertyLoadFailedMessage = "This property couldn't be loaded.";

// The map point (S03-29 AC19 to AC21; S04-2 AC7). "Place on map", the
// point's source texts, "Not placed" and the unreadable shape's text are
// in `core/app/property_labels.dart`, since the Map tab's empty card
// (S04-4) and the overview's sheets (S04-15, S04-16) show them too.
const useMyLocationLabel = 'Use my current location';
const removeMapPointLabel = 'Remove';
const findingPositionLabel = 'Finding your position…';
const locationFailedMessage = "Couldn't get your location.";
const mapPointSaveFailedMessage = "Couldn't save the point. Try again.";

// "Place on map" (S03-29 AC20).
const placeOnMapTitle = 'Place on map';
const placeOnMapHint = 'Move the map to put the cross on your property';
const cancelLabel = 'Cancel';
