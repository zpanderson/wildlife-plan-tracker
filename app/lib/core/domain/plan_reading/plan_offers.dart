/// What a read plan would change in the property and the draft (S14-4;
/// plan-reading design 6.1; D94, D96): each value beside what is there now,
/// and what becomes of the ones the person ticks. Nothing here is saved.
///
/// What someone entered is never changed unless they tick it. So a value
/// starts ticked only where nothing is entered yet, and a list with
/// something in it is added to only by a tick.
library;

import '../activity.dart';
import '../formatting.dart';
import '../high_fence.dart';
import '../plan_input.dart';
import '../practice_unit.dart';
import '../property_details_input.dart';
import '../property_input.dart';
import '../text_input.dart';
import 'plan_form.dart';
import 'plan_reading.dart';

/// An owner of the property. [id] is null for one the plan adds.
final class HeldOwner {
  const HeldOwner({
    this.id,
    required this.name,
    this.street,
    this.city,
    this.state,
    this.zip,
    this.phone,
  });

  final String? id;
  final String name;
  final String? street;
  final String? city;
  final String? state;
  final String? zip;
  final String? phone;

  String? _part(PlanField field) => switch (field) {
    PlanField.ownerMailingStreet => street,
    PlanField.ownerMailingCity => city,
    PlanField.ownerMailingState => state,
    PlanField.ownerMailingZip => zip,
    PlanField.ownerPhone => phone,
    _ => null,
  };

  HeldOwner _with(PlanField field, String value) => HeldOwner(
    id: id,
    name: name,
    street: field == PlanField.ownerMailingStreet ? value : street,
    city: field == PlanField.ownerMailingCity ? value : city,
    state: field == PlanField.ownerMailingState ? value : state,
    zip: field == PlanField.ownerMailingZip ? value : zip,
    phone: field == PlanField.ownerPhone ? value : phone,
  );
}

/// A practice of the draft.
final class HeldPractice {
  const HeldPractice({
    required this.id,
    required this.activity,
    required this.unit,
    this.catalogKey,
    this.targetAmount,
  });

  final String id;
  final Activity activity;
  final String? catalogKey;
  final double? targetAmount;
  final PracticeUnit unit;
}

/// What the property and the draft hold.
final class PlanHeld {
  const PlanHeld({
    required this.propertyName,
    this.county,
    this.countyFips,
    this.additionalCounties = const [],
    this.totalAcres,
    this.wildlifeAcres,
    this.ecoregion,
    this.ecoregionKey,
    this.locationDescription,
    this.legalDescription,
    this.highFence,
    this.highFenceNote,
    this.accountNumbers = const [],
    this.owners = const [],
    this.startYear,
    this.endYear,
    this.targetSpecies = const [],
    this.preparer,
    this.preparedByOwner = false,
    this.activities = const [],
    this.practices = const [],
  });

  final String propertyName;

  /// "Llano County", or text that names no county for sure.
  final String? county;
  final String? countyFips;

  /// FIPS codes.
  final List<String> additionalCounties;
  final double? totalAcres;
  final double? wildlifeAcres;
  final String? ecoregion;
  final String? ecoregionKey;
  final String? locationDescription;
  final String? legalDescription;
  final HighFence? highFence;
  final String? highFenceNote;
  final List<String> accountNumbers;
  final List<HeldOwner> owners;

  final int? startYear;

  /// Null with a [startYear] is an ongoing plan.
  final int? endYear;
  final List<String> targetSpecies;
  final String? preparer;
  final bool preparedByOwner;
  final List<Activity> activities;
  final List<HeldPractice> practices;

  PlanHeld _copyWith({
    String? propertyName,
    String? county,
    String? countyFips,
    List<String>? additionalCounties,
    double? totalAcres,
    String? ecoregion,
    String? ecoregionKey,
    String? locationDescription,
    String? legalDescription,
    HighFence? highFence,
    String? highFenceNote,
    List<String>? accountNumbers,
    List<HeldOwner>? owners,
    int? startYear,
    int? endYear,
    List<String>? targetSpecies,
    String? preparer,
    bool? preparedByOwner,
    List<Activity>? activities,
  }) => PlanHeld(
    propertyName: propertyName ?? this.propertyName,
    county: county ?? this.county,
    countyFips: countyFips ?? this.countyFips,
    additionalCounties: additionalCounties ?? this.additionalCounties,
    totalAcres: totalAcres ?? this.totalAcres,
    wildlifeAcres: wildlifeAcres,
    ecoregion: ecoregion ?? this.ecoregion,
    ecoregionKey: ecoregionKey ?? this.ecoregionKey,
    locationDescription: locationDescription ?? this.locationDescription,
    legalDescription: legalDescription ?? this.legalDescription,
    highFence: highFence ?? this.highFence,
    highFenceNote: highFenceNote ?? this.highFenceNote,
    accountNumbers: accountNumbers ?? this.accountNumbers,
    owners: owners ?? this.owners,
    startYear: startYear ?? this.startYear,
    endYear: endYear ?? this.endYear,
    targetSpecies: targetSpecies ?? this.targetSpecies,
    preparer: preparer ?? this.preparer,
    preparedByOwner: preparedByOwner ?? this.preparedByOwner,
    activities: activities ?? this.activities,
    practices: practices,
  );
}

/// What using a value would do.
enum OfferState {
  /// Nothing is entered for it yet.
  fills,

  /// It joins a list that has something in it.
  adds,

  /// Something else is entered: using it replaces that.
  replaces,

  /// It is entered already.
  same,

  /// It can't be used, only read.
  words,
}

/// What is said of a value beside what is entered.
abstract final class OfferNotes {
  static const same = 'You already have this.';
  static const withOwner = 'It goes with the owner above.';
  static const noOwner =
      "The app can't tell whose this is. Add it in Edit property.";
  static const needsOwner = "Tick the owner's name too, or untick this.";
  static const chosenTwice =
      'You chose this practice above. Pick another, or untick it.';
  static const heldTwice =
      'You have this practice more than once, so set its target yourself.';

  static String replaces(String held) =>
      "You have $held. Tick this to use the plan's instead.";
  static String adds(String held) =>
      'You already have $held. Tick this to add it too.';
}

/// A value of the plan beside what is entered.
final class ValueOffer {
  const ValueOffer(this.read, this.state, [this.note]);

  final ReadValue read;
  final OfferState state;

  /// What is entered, as a sentence.
  final String? note;

  bool get canUse => state != OfferState.same && state != OfferState.words;

  bool get startsTicked =>
      state == OfferState.fills && read.certainty == ReadCertainty.exact;
}

/// A practice of the plan beside the draft's.
final class PracticeOffer {
  const PracticeOffer(this.read, {required this.held, required this.alone});

  final ReadPractice read;

  /// The draft's practices it could be.
  final List<HeldPractice> held;

  /// Whether the draft has no practice yet.
  final bool alone;

  /// The draft's copies of [key].
  List<HeldPractice> heldAs(String key) => [
    for (final practice in held)
      if (practice.catalogKey == key) practice,
  ];

  bool isHeld(String key) => heldAs(key).isNotEmpty;

  bool get startsTicked => alone && read.certainty == ReadCertainty.exact;

  /// What using its amount would do once it is [key].
  OfferState amountState(String key) {
    final amount = read.amount;
    if (amount?.value == null) return OfferState.words;
    final copies = heldAs(key);
    if (copies.isEmpty) return OfferState.fills;
    if (copies.length > 1) return OfferState.words;
    final copy = copies.single;
    if (copy.targetAmount == null) return OfferState.adds;
    return copy.targetAmount == amount!.value && copy.unit == amount.unit
        ? OfferState.same
        : OfferState.replaces;
  }

  /// Whether its amount starts ticked, for when it is a new practice.
  bool get amountStartsTicked =>
      held.isEmpty && read.amount?.certainty == ReadCertainty.exact;
}

/// What the person ticked.
final class PlanChoices {
  PlanChoices({
    Set<ReadValue>? values,
    Map<ReadPractice, String>? practices,
    Set<ReadPractice>? amounts,
  }) : values = values ?? Set.identity(),
       practices = practices ?? Map.identity(),
       amounts = amounts ?? Set.identity();

  final Set<ReadValue> values;

  /// The practices to use, each as the catalog practice it is.
  final Map<ReadPractice, String> practices;

  /// The practices whose amount to use.
  final Set<ReadPractice> amounts;
}

/// A practice to add to the draft.
typedef ChosenPractice = ({
  Activity activity,
  String catalogKey,
  ReadAmount? amount,
});

/// What the ticked values come to.
final class PlanUse {
  const PlanUse({
    required this.after,
    required this.added,
    required this.amounts,
    required this.missingActivities,
    required this.problems,
    required this.isEmpty,
  });

  /// The property and the draft with the ticked values in. Its practices
  /// are still the draft's.
  final PlanHeld after;

  final List<ChosenPractice> added;

  /// New amounts for the draft's own practices, by their ids.
  final Map<String, ReadAmount> amounts;

  /// The activities of [added] that [after] doesn't have. The Activities
  /// step deletes practices under an activity that isn't ticked, so the
  /// person is asked before anything is saved.
  final List<Activity> missingActivities;

  /// Why it can't be saved, by the [ReadValue] or [ReadPractice].
  final Map<Object, String> problems;

  /// Whether nothing was chosen, so there is nothing to save.
  final bool isEmpty;
}

/// A read plan beside what is entered.
final class PlanOffers {
  PlanOffers(this.reading, this.held) {
    final names = _values(PlanField.ownerName);
    for (final name in names) {
      for (final owner in held.owners) {
        if (_same(owner.name, name)) _owner = owner;
      }
    }
    if (names.isEmpty && held.owners.length == 1) _owner = held.owners.single;
    _named = names.isNotEmpty;
    values = [for (final read in reading.values) _offer(read)];
    practices = [
      for (final read in reading.practices)
        PracticeOffer(
          read,
          held: [
            for (final practice in held.practices)
              if (practice.activity == read.activity &&
                  read.choices.contains(practice.catalogKey))
                practice,
          ],
          alone: held.practices.isEmpty,
        ),
    ];
  }

  final PlanReading reading;
  final PlanHeld held;

  late final List<ValueOffer> values;
  late final List<PracticeOffer> practices;

  /// The property's owner the plan's owner is, or null: a new one.
  HeldOwner? _owner;

  /// Whether the plan names its owner.
  late final bool _named;

  /// What starts ticked (D96).
  PlanChoices get start => PlanChoices()
    ..values.addAll([
      for (final offer in values)
        if (offer.startsTicked) offer.read,
    ])
    ..practices.addAll({
      for (final offer in practices)
        if (offer.startsTicked) offer.read: offer.read.catalogKey!,
    })
    ..amounts.addAll([
      for (final offer in practices)
        if (offer.amountStartsTicked) offer.read,
    ]);

  Iterable<String> _values(PlanField field) => [
    for (final read in reading.values)
      if (read.target == field) ?read.value,
  ];

  static bool _same(String a, String b) =>
      collapseSpaces(a).toLowerCase() == collapseSpaces(b).toLowerCase();

  ValueOffer _offer(ReadValue read) {
    final value = read.value;
    if (value == null) return ValueOffer(read, OfferState.words);

    /// A field that holds one value.
    ValueOffer one(String? entered, {bool? same, String? shown}) =>
        entered == null
        ? ValueOffer(read, OfferState.fills)
        : same ?? _same(entered, value)
        ? ValueOffer(read, OfferState.same, OfferNotes.same)
        : ValueOffer(
            read,
            OfferState.replaces,
            OfferNotes.replaces(shown ?? entered),
          );

    /// A list the value joins.
    ValueOffer many(List<String> entered, {bool? same}) => entered.isEmpty
        ? ValueOffer(read, OfferState.fills)
        : same ?? entered.any((e) => _same(e, value))
        ? ValueOffer(read, OfferState.same, OfferNotes.same)
        : ValueOffer(
            read,
            OfferState.adds,
            OfferNotes.adds(joinWithAnd(entered)),
          );

    // Text that names the plan's own county or ecoregion, from before they
    // were picked from a list, is as good as empty: the pick completes it.
    final county = held.countyFips == null && _namesCounty(read.shown)
        ? null
        : held.county;
    final ecoregion =
        held.ecoregionKey == null &&
            held.ecoregion != null &&
            _same(held.ecoregion!, read.shown ?? '')
        ? null
        : held.ecoregion;

    switch (read.target) {
      case PlanField.propertyName:
        return one(held.propertyName);
      case PlanField.propertyCounty:
        return one(county, same: held.countyFips == value);
      case PlanField.propertyAdditionalCounties:
        if (held.additionalCounties.contains(value) ||
            held.countyFips == value) {
          return ValueOffer(read, OfferState.same, OfferNotes.same);
        }
        return held.additionalCounties.isEmpty
            ? ValueOffer(read, OfferState.fills)
            : ValueOffer(
                read,
                OfferState.adds,
                OfferNotes.adds('other counties'),
              );
      case PlanField.propertyTotalAcres:
        final acres = held.totalAcres;
        return one(
          acres == null ? null : acresLabel(acres),
          same: acres == double.parse(value),
        );
      case PlanField.propertyEcoregion:
        return one(ecoregion, same: held.ecoregionKey == value);
      case PlanField.propertyLocationDescription:
        return one(held.locationDescription);
      case PlanField.propertyLegalDescription:
        return one(held.legalDescription);
      case PlanField.propertyHighFence:
        return one(
          held.highFence?.name,
          shown: held.highFence == null ? null : '"${held.highFence!.label}"',
        );
      case PlanField.propertyHighFenceNote:
        return one(held.highFenceNote);
      case PlanField.accountNumber:
        return many(
          held.accountNumbers,
          same: held.accountNumbers.any(
            (n) => _noSpaces(n) == _noSpaces(value),
          ),
        );
      case PlanField.ownerName:
        return many([for (final owner in held.owners) owner.name]);
      case PlanField.ownerMailingStreet ||
          PlanField.ownerMailingCity ||
          PlanField.ownerMailingState ||
          PlanField.ownerMailingZip ||
          PlanField.ownerPhone:
        if (_owner case final owner?) return one(owner._part(read.target));
        if (!_named) {
          return ValueOffer(read, OfferState.words, OfferNotes.noOwner);
        }
        return held.owners.isEmpty
            ? ValueOffer(read, OfferState.fills)
            : ValueOffer(read, OfferState.adds, OfferNotes.withOwner);
      case PlanField.planStartYear:
        return one(held.startYear?.toString());
      case PlanField.planEndYear:
        return one(
          held.endYear?.toString() ??
              (held.startYear == null ? null : 'an ongoing plan'),
        );
      case PlanField.planTargetSpecies:
        return many(held.targetSpecies);
      case PlanField.planPreparer:
        return one(
          held.preparedByOwner
              ? '"I prepared this plan myself"'
              : held.preparer,
        );
      case PlanField.planActivities:
        final activity = Activity.fromName(value);
        return many([
          for (final a in held.activities) a.label,
        ], same: held.activities.contains(activity));
      case PlanField.practiceCatalogKey || PlanField.practiceTargetAmount:
        // Never a value: practices are read as [ReadPractice].
        return ValueOffer(read, OfferState.words);
    }
  }

  bool _namesCounty(String? shown) {
    final entered = held.county;
    return entered != null &&
        shown != null &&
        _same(countyLabel(entered), countyLabel(shown));
  }

  static String _noSpaces(String text) =>
      text.replaceAll(RegExp(r'\s'), '').toLowerCase();

  /// What [choices] come to.
  PlanUse use(PlanChoices choices) {
    var after = held;
    var owner = _owner;
    final parts = <ReadValue>[];
    final used = [
      for (final offer in values)
        if (offer.canUse && choices.values.contains(offer.read)) offer.read,
    ];
    for (final read in used) {
      final value = read.value!;
      switch (read.target) {
        case PlanField.propertyName:
          after = after._copyWith(propertyName: value);
        case PlanField.propertyCounty:
          after = after._copyWith(
            countyFips: value,
            county: countyLabel(read.shown!),
          );
        case PlanField.propertyAdditionalCounties:
          after = after._copyWith(
            additionalCounties: [...after.additionalCounties, value],
          );
        case PlanField.propertyTotalAcres:
          after = after._copyWith(totalAcres: double.parse(value));
        case PlanField.propertyEcoregion:
          after = after._copyWith(ecoregionKey: value, ecoregion: read.shown);
        case PlanField.propertyLocationDescription:
          after = after._copyWith(locationDescription: value);
        case PlanField.propertyLegalDescription:
          after = after._copyWith(legalDescription: value);
        case PlanField.propertyHighFence:
          after = after._copyWith(highFence: HighFence.values.byName(value));
        case PlanField.propertyHighFenceNote:
          after = after._copyWith(highFenceNote: value);
        case PlanField.accountNumber:
          after = after._copyWith(
            accountNumbers: [...after.accountNumbers, value],
          );
        case PlanField.ownerName:
          owner = HeldOwner(name: value);
        case PlanField.ownerMailingStreet ||
            PlanField.ownerMailingCity ||
            PlanField.ownerMailingState ||
            PlanField.ownerMailingZip ||
            PlanField.ownerPhone:
          parts.add(read);
        case PlanField.planStartYear:
          after = after._copyWith(startYear: int.parse(value));
        case PlanField.planEndYear:
          after = after._copyWith(endYear: int.parse(value));
        case PlanField.planTargetSpecies:
          after = after._copyWith(
            targetSpecies: [...after.targetSpecies, value],
          );
        case PlanField.planPreparer:
          after = after._copyWith(preparer: value, preparedByOwner: false);
        case PlanField.planActivities:
          after = after._copyWith(
            activities: [...after.activities, Activity.fromName(value)],
          );
        case PlanField.practiceCatalogKey || PlanField.practiceTargetAmount:
          break;
      }
    }
    // The County leaves the additional counties, as on the property form.
    after = after._copyWith(
      additionalCounties: withoutCounty(
        after.additionalCounties,
        after.countyFips,
      ),
    );

    final problems = Map<Object, String>.identity();
    for (final part in parts) {
      if (owner == null) {
        problems[part] = OfferNotes.needsOwner;
      } else {
        owner = owner._with(part.target, part.value!);
      }
    }
    if (owner != null && (owner.id == null || parts.isNotEmpty)) {
      after = after._copyWith(
        owners: [
          for (final other in held.owners) other.id == owner.id ? owner : other,
          if (owner.id == null) owner,
        ],
      );
    }
    _check(used, after, problems);

    final added = <ChosenPractice>[];
    final amounts = <String, ReadAmount>{};
    for (final offer in practices) {
      final read = offer.read;
      final key =
          choices.practices[read] ??
          switch (read.catalogKey) {
            final only? when offer.isHeld(only) => only,
            _ => null,
          };
      if (key == null) continue;
      final amount = choices.amounts.contains(read) ? read.amount : null;
      final copies = offer.heldAs(key);
      if (copies.isNotEmpty) {
        if (amount?.value != null && copies.length == 1) {
          amounts[copies.single.id] = amount!;
        }
      } else if (added.any(
        (p) => p.activity == read.activity && p.catalogKey == key,
      )) {
        problems[read] = OfferNotes.chosenTwice;
      } else {
        added.add((
          activity: read.activity,
          catalogKey: key,
          amount: amount?.value == null ? null : amount,
        ));
      }
    }
    return PlanUse(
      after: after,
      added: added,
      amounts: amounts,
      missingActivities: [
        for (final activity in Activity.values)
          if (!after.activities.contains(activity) &&
              added.any((p) => p.activity == activity))
            activity,
      ],
      problems: problems,
      isEmpty: used.isEmpty && added.isEmpty && amounts.isEmpty,
    );
  }

  /// The Property step's own rules for fields that depend on each other.
  /// Each value alone was already checked when it was read.
  static void _check(
    List<ReadValue> used,
    PlanHeld after,
    Map<Object, String> problems,
  ) {
    ReadValue? last(List<PlanField> fields) => [
      for (final read in used)
        if (fields.contains(read.target)) read,
    ].lastOrNull;
    void check(ReadValue? read, String? problem) {
      if (read != null && problem != null) problems[read] = problem;
    }

    final acres = last([PlanField.propertyTotalAcres]);
    final wildlife = after.wildlifeAcres;
    if (acres != null && wildlife != null) {
      final problem = wildlifeAcresError(
        totalAcres: acres.value!,
        wildlifeAcres: formatNumber(wildlife),
      );
      check(
        acres,
        problem == null
            ? null
            : 'You have ${acresLabel(wildlife)} for '
                  'wildlife. $problem.',
      );
    }
    if (after.endYear case final end?) {
      check(
        last([PlanField.planStartYear, PlanField.planEndYear]),
        planEndYearError('$end', startYear: after.startYear),
      );
    }
    check(
      last([PlanField.planTargetSpecies]),
      targetSpeciesError(after.targetSpecies.join(',')),
    );
  }
}
