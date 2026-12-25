import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/watch_providers.dart';
import '../domain/map/place_uses.dart';
import 'today.dart';

/// The names of each practice's places on the property with this id, by
/// practice key, for `practiceWhere` (S15-11). Empty until both are read, and
/// when they can't be: the plan's own words then say where.
final practicePlaceNamesProvider = Provider.autoDispose
    .family<Map<String, List<String>>, String>((ref, propertyId) {
      final uses = ref.watch(placeUsesProvider(propertyId)).value;
      final live = ref.watch(livePlacesProvider(propertyId)).value;
      return uses == null || live == null
          ? const {}
          : placeNamesByPractice(uses, live, today: ref.watch(todayProvider));
    });
