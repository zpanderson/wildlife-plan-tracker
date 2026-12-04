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
  }) : name = TextEditingController(text: name),
       street = TextEditingController(text: street),
       city = TextEditingController(text: city),
       state = TextEditingController(text: state),
       zip = TextEditingController(text: zip),
       phone = TextEditingController(text: phone);

  /// A card for the stored [owner], keeping its id.
  factory OwnerDraft.of(PropertyOwner owner) => OwnerDraft(
    id: owner.id,
    name: owner.name,
    street: owner.mailingStreet ?? '',
    city: owner.mailingCity ?? '',
    state: owner.mailingState ?? '',
    zip: owner.mailingZip ?? '',
    phone: owner.phone ?? '',
  );

  /// The stored owner's id; null for a new card.
  final String? id;
  final TextEditingController name;
  final TextEditingController street;
  final TextEditingController city;
  final TextEditingController state;
  final TextEditingController zip;
  final TextEditingController phone;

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
  /// such a card is never dropped: its Name's error blocks Save first.
  OwnerFields? toFields() {
    final address = cleanAddress(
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
  /// card later is one more entry here.
  List<Object?>? inputs() => toFields() == null
      ? null
      : [
          id,
          name.text,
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
    for (final controller in texts) {
      controller.dispose();
    }
  }
}

/// "Owners" on the property form (S03-29 AC8, AC10): a card per owner with
/// "Name", "Street or PO box", "City", "State", "ZIP" and "Phone", "Remove
/// owner", and "Move up" on every card but the first; then "Add owner".
class OwnerCards extends StatelessWidget {
  const OwnerCards({
    super.key,
    required this.owners,
    required this.onAdd,
    required this.onRemove,
    required this.onMoveUp,
    required this.onChanged,
  });

  final List<OwnerDraft> owners;
  final VoidCallback onAdd;
  final ValueChanged<int> onRemove;
  final ValueChanged<int> onMoveUp;

  /// A name changed, so the cards below may now repeat it, or no longer do.
  final VoidCallback onChanged;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Semantics(
          header: true,
          child: Text(
            ownersHeading,
            style: Theme.of(context).textTheme.titleMedium,
          ),
        ),
        const SizedBox(height: 8),
        for (final (index, owner) in owners.indexed)
          _OwnerCard(
            key: ObjectKey(owner),
            owner: owner,
            earlierNames: [
              for (final other in owners.take(index)) other.name.text,
            ],
            canMoveUp: index > 0,
            onRemove: () => onRemove(index),
            onMoveUp: () => onMoveUp(index),
            onNameChanged: onChanged,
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
    required this.earlierNames,
    required this.canMoveUp,
    required this.onRemove,
    required this.onMoveUp,
    required this.onNameChanged,
  });

  final OwnerDraft owner;
  final List<String> earlierNames;
  final bool canMoveUp;
  final VoidCallback onRemove;
  final VoidCallback onMoveUp;
  final VoidCallback onNameChanged;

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

  @override
  Widget build(BuildContext context) {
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
              onChanged: (_) => onNameChanged(),
            ),
            // Suggestions show under the part typed in (D04-5); the notice
            // stays under the State and ZIP row (S04-3 AC7).
            _slot(
              AddressPart.street,
              _text(
                owner.street,
                ownerStreetLabel,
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
  }) => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: TextFormField(
      key: fieldKey,
      controller: controller,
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
