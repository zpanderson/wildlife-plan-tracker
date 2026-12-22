import 'package:flutter/foundation.dart' show ValueListenable;
import 'package:material_ui/material_ui.dart';

import '../../core/data/database.dart';
import '../../core/data/repositories/property_owner_repository.dart';
import '../../core/domain/property_details_input.dart';
import 'address_suggestions.dart';
import 'property_texts.dart';

/// One owner card's text, as the user types it (S03-29 AC8).
final class OwnerDraft {
  OwnerDraft({
    this.id,
    String name = '',
    String street = '',
    String city = '',
    String state = defaultAddressState,
    String zip = '',
    String phone = '',
    bool atProperty = false,
  }) : name = TextEditingController(text: name),
       street = TextEditingController(text: street),
       city = TextEditingController(text: city),
       state = TextEditingController(text: state),
       zip = TextEditingController(text: zip),
       phone = TextEditingController(text: phone),
       atProperty = ValueNotifier(atProperty) {
    suggester.held = atProperty;
  }

  /// A card for the stored [owner], keeping its id. With [property], the
  /// physical address as the form opens (cleaned), the box "Mailing address
  /// is the property's address" opens checked when the owner's saved
  /// mailing address is the same address ([sameAddress], S04-44 AC4), and
  /// the card then shows the property's text (a case change at most).
  factory OwnerDraft.of(PropertyOwner owner, {Address? property}) {
    final mailing = Address(
      street: owner.mailingStreet,
      city: owner.mailingCity,
      state: owner.mailingState,
      zip: owner.mailingZip,
    );
    final atProperty = property != null && sameAddress(mailing, property);
    final shown = atProperty ? property : mailing;
    return OwnerDraft(
      id: owner.id,
      name: owner.name,
      street: shown.street ?? '',
      city: shown.city ?? '',
      state: shown.state ?? '',
      zip: shown.zip ?? '',
      phone: owner.phone ?? '',
      atProperty: atProperty,
    );
  }

  /// The stored owner's id; null for a new card.
  final String? id;
  final TextEditingController name;
  final TextEditingController street;
  final TextEditingController city;
  final TextEditingController state;
  final TextEditingController zip;
  final TextEditingController phone;

  /// Whether "Mailing address is the property's address" is checked
  /// (S04-44), for the form's run only: nothing stores it. While it is,
  /// the mailing address follows the physical address ([follow]), its
  /// fields are read only and its lookup asks nothing.
  final ValueNotifier<bool> atProperty;

  /// Checks or unchecks the box (S04-44 AC2, AC5). Checking copies
  /// [property], the physical address as cleaned, into the mailing
  /// address; unchecking leaves the copied values in the fields, which are
  /// the owner's own from then on.
  void setAtProperty(bool value, Address property) {
    atProperty.value = value;
    suggester.held = value;
    if (value) follow(property);
  }

  /// Sets the mailing address's fields to [property], the physical address
  /// as cleaned, as a pick fills them: not a user edit, so no pause and no
  /// lookup (S04-44's notes). A part [property] lacks is emptied, so a
  /// cleared physical address empties the card (AC6).
  void follow(Address property) {
    void set(TextEditingController controller, String? text) {
      if (controller.text != (text ?? '')) controller.text = text ?? '';
    }

    set(street, property.street);
    set(city, property.city);
    set(state, property.state);
    set(zip, property.zip);
  }

  /// The Name field, checked again when another field of the card changes.
  final nameKey = GlobalKey<FormFieldState<String>>();

  /// The mailing address's suggestions (S04-3): no search box, since an
  /// owner can live anywhere, and no points (design 4.2).
  late final suggester = AddressSuggester(
    street: street,
    city: city,
    state: state,
    zip: zip,
    keepPoints: false,
  );

  /// The owner as saved, cleaned (S03-29 AC2); null for a card with every
  /// field blank, which is dropped (AC10). The prefilled State alone, or an
  /// empty one, counts as blank; another State doesn't (S04-27 AC1), so
  /// such a card is never dropped: its Name's error blocks Save first, and
  /// once a name is typed that State is kept on its own (S04-40, O39).
  OwnerFields? toFields() {
    final address = cleanOwnerAddress(
      street: street.text,
      city: city.text,
      state: state.text,
      zip: zip.text,
    );
    final cleanName = cleanSingleLine(name.text);
    final cleanPhone = cleanSingleLine(phone.text);
    final hasValue = ownerCardHasValue(
      street: street.text,
      city: city.text,
      state: state.text,
      zip: zip.text,
      phone: phone.text,
    );
    if (cleanName == null && !hasValue) return null;
    return OwnerFields(
      id: id,
      name: cleanName ?? '',
      mailingStreet: address.street,
      mailingCity: address.city,
      mailingState: address.state,
      mailingZip: address.zip,
      phone: cleanPhone,
    );
  }

  /// The card's text fields, which "Discard changes?" listens to (S04-22).
  List<TextEditingController> get texts => [
    name,
    street,
    city,
    state,
    zip,
    phone,
  ];

  /// The card's raw inputs for "Discard changes?" (D31, S04-22 AC1): its
  /// id and each field as typed; null for a card Save drops ([toFields]),
  /// so a blank card added and left is no change. An input added to the
  /// card later is one more entry here: the box "Mailing address is the
  /// property's address" is (S04-44 AC8). While it is checked, the address
  /// fields hold what Save writes (they follow the physical address).
  List<Object?>? inputs() => toFields() == null
      ? null
      : [
          id,
          name.text,
          atProperty.value,
          street.text,
          city.text,
          state.text,
          zip.text,
          phone.text,
        ];

  /// The Name's error, with [earlier] the names on the cards above.
  String? nameError(String text, List<String> earlier) => ownerNameError(
    text,
    street: street.text,
    city: city.text,
    state: state.text,
    zip: zip.text,
    phone: phone.text,
    earlier: earlier,
  );

  void dispose() {
    suggester.dispose();
    atProperty.dispose();
    for (final controller in texts) {
      controller.dispose();
    }
  }
}

/// "Owners" on the property form (S03-29 AC8, AC10): a card per owner with
/// "Name", the box "Mailing address is the property's address" (S04-44),
/// "Street or PO box", "City", "State", "ZIP" and "Phone", "Remove owner",
/// and "Move up" on every card but the first; then "Add owner".
class OwnerCards extends StatelessWidget {
  const OwnerCards({
    super.key,
    this.showHeading = true,
    required this.owners,
    required this.propertyAddress,
    required this.onAdd,
    required this.onRemove,
    required this.onMoveUp,
    required this.onChanged,
  });

  /// Whether it shows its own heading; not inside a card that has it
  /// (S09-4, the property form's folds).
  final bool showHeading;

  final List<OwnerDraft> owners;

  /// The physical address on the same form, as cleaned ([cleanAddress]):
  /// what a checked box copies, and, while empty, why the box is disabled
  /// (S04-44 AC1, AC2).
  final ValueListenable<Address> propertyAddress;
  final VoidCallback onAdd;
  final ValueChanged<int> onRemove;
  final ValueChanged<int> onMoveUp;

  /// A name changed, so the cards below may now repeat it, or no longer do;
  /// or a card's box was checked or unchecked.
  final VoidCallback onChanged;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (showHeading) ...[
          Semantics(
            header: true,
            child: Text(
              ownersHeading,
              style: Theme.of(context).textTheme.titleMedium,
            ),
          ),
          const SizedBox(height: 8),
        ],
        for (final (index, owner) in owners.indexed)
          _OwnerCard(
            key: ObjectKey(owner),
            owner: owner,
            propertyAddress: propertyAddress,
            earlierNames: [
              for (final other in owners.take(index)) other.name.text,
            ],
            canMoveUp: index > 0,
            onRemove: () => onRemove(index),
            onMoveUp: () => onMoveUp(index),
            onChanged: onChanged,
          ),
        TextButton.icon(
          onPressed: onAdd,
          icon: const Icon(Icons.person_add_alt),
          label: const Text(addOwnerLabel),
        ),
      ],
    );
  }
}

class _OwnerCard extends StatelessWidget {
  const _OwnerCard({
    super.key,
    required this.owner,
    required this.propertyAddress,
    required this.earlierNames,
    required this.canMoveUp,
    required this.onRemove,
    required this.onMoveUp,
    required this.onChanged,
  });

  final OwnerDraft owner;
  final ValueListenable<Address> propertyAddress;
  final List<String> earlierNames;
  final bool canMoveUp;
  final VoidCallback onRemove;
  final VoidCallback onMoveUp;

  /// The name or the box changed.
  final VoidCallback onChanged;

  void _revalidateName(String _) => owner.nameKey.currentState?.validate();

  /// The user changed the mailing address's [part] (S04-3 AC1, D04-5).
  void _addressEdited(AddressPart part) {
    _revalidateName('');
    owner.suggester.userEdited(part);
  }

  /// [field] with the suggestions under it while they are for [part].
  Widget _slot(AddressPart part, Widget field) => AddressSuggestionsSlot(
    suggester: owner.suggester,
    part: part,
    field: field,
    spacing: 12,
    // A pick changes the address, which the Name's check reads.
    onPicked: () => _revalidateName(''),
  );

  /// The box was checked or unchecked (S04-44 AC2, AC5): the Name's check
  /// reads the copied values as typed on the card (AC7).
  void _setAtProperty(bool value) {
    owner.setAtProperty(value, propertyAddress.value);
    _revalidateName('');
    onChanged();
  }

  @override
  Widget build(BuildContext context) {
    // While the box is checked the address follows the physical address,
    // read only (S04-44 AC2).
    final following = owner.atProperty.value;
    return Card.outlined(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 12, 12, 4),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _text(
              owner.name,
              ownerNameLabel,
              fieldKey: owner.nameKey,
              validator: (text) => owner.nameError(text, earlierNames),
              capitalization: TextCapitalization.words,
              onChanged: (_) => onChanged(),
            ),
            _AtPropertyBox(
              checked: owner.atProperty.value,
              propertyAddress: propertyAddress,
              onChanged: _setAtProperty,
            ),
            // Suggestions show under the part typed in (D04-5); the notice
            // stays under the State and ZIP row (S04-3 AC7).
            _slot(
              AddressPart.street,
              _text(
                owner.street,
                ownerStreetLabel,
                readOnly: following,
                validator: streetError,
                capitalization: TextCapitalization.words,
                onChanged: (_) => _addressEdited(AddressPart.street),
              ),
            ),
            _slot(
              AddressPart.city,
              _text(
                owner.city,
                cityLabel,
                readOnly: following,
                validator: cityError,
                capitalization: TextCapitalization.words,
                onChanged: (_) => _addressEdited(AddressPart.city),
              ),
            ),
            _slot(
              AddressPart.stateZip,
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: _text(
                      owner.state,
                      stateLabel,
                      readOnly: following,
                      validator: stateError,
                      capitalization: TextCapitalization.characters,
                      onChanged: (_) => _addressEdited(AddressPart.stateZip),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    flex: 2,
                    child: _text(
                      owner.zip,
                      zipLabel,
                      readOnly: following,
                      validator: zipError,
                      keyboard: TextInputType.number,
                      onChanged: (_) => _addressEdited(AddressPart.stateZip),
                    ),
                  ),
                ],
              ),
            ),
            AddressLookupNotice(suggester: owner.suggester),
            _text(
              owner.phone,
              phoneLabel,
              validator: phoneError,
              keyboard: TextInputType.phone,
              onChanged: _revalidateName,
            ),
            Wrap(
              alignment: WrapAlignment.end,
              children: [
                if (canMoveUp)
                  TextButton.icon(
                    onPressed: onMoveUp,
                    icon: const Icon(Icons.arrow_upward),
                    label: const Text(moveUpLabel),
                  ),
                TextButton.icon(
                  onPressed: onRemove,
                  icon: const Icon(Icons.remove_circle_outline),
                  label: const Text(removeOwnerLabel),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  static Widget _text(
    TextEditingController controller,
    String label, {
    required String? Function(String text) validator,
    GlobalKey<FormFieldState<String>>? fieldKey,
    TextCapitalization capitalization = TextCapitalization.none,
    TextInputType keyboard = TextInputType.text,
    ValueChanged<String>? onChanged,
    bool readOnly = false,
  }) => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: TextFormField(
      key: fieldKey,
      controller: controller,
      readOnly: readOnly,
      autovalidateMode: AutovalidateMode.onUserInteraction,
      decoration: InputDecoration(
        labelText: label,
        border: const OutlineInputBorder(),
        errorMaxLines: 3,
      ),
      validator: (text) => validator(text ?? ''),
      textCapitalization: capitalization,
      keyboardType: keyboard,
      textInputAction: TextInputAction.next,
      onChanged: onChanged,
    ),
  );
}

/// The box "Mailing address is the property's address" under an owner's
/// Name (S04-44 AC1), on a row at least 48 dp tall. While the physical
/// address is empty, "Type the property's address above first." shows
/// under it, and the box is disabled unless it is checked: a checked box
/// stays enabled so it can be unchecked (AC6). A screen reader reads the
/// box, its state and that text together. The text is drawn in
/// `onSurfaceVariant` even while the box is disabled (S04-49 AC1).
class _AtPropertyBox extends StatelessWidget {
  const _AtPropertyBox({
    required this.checked,
    required this.propertyAddress,
    required this.onChanged,
  });

  final bool checked;
  final ValueListenable<Address> propertyAddress;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: ValueListenableBuilder<Address>(
        valueListenable: propertyAddress,
        builder: (context, address, _) {
          final empty = address.isEmpty;
          return CheckboxListTile(
            key: const ValueKey('owner-at-property'),
            value: checked,
            enabled: checked || !empty,
            onChanged: (value) => onChanged(value ?? false),
            controlAffinity: ListTileControlAffinity.leading,
            contentPadding: EdgeInsets.zero,
            minTileHeight: 48,
            title: const Text(mailingIsPropertyAddressLabel),
            // Drawn in the helper-text color, not the disabled one, so the
            // one line that says what to do reads at 4.5:1 or more against
            // the card in both themes (S04-49 AC1, observation 89). Its own
            // style wins over the tile's disabled text style.
            subtitle: empty
                ? Text(
                    typePropertyAddressFirstHint,
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                  )
                : null,
          );
        },
      ),
    );
  }
}
