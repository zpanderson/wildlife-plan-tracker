import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../app/app_routes.dart';
import '../app/census_providers.dart';
import '../app/current_property.dart';
import '../app/today.dart';
import '../data/watch_providers.dart';
import '../domain/census/tally.dart';
import 'notice_banner.dart';

/// "Count in progress · North Loop · started 9:42 PM", with "Continue",
/// which opens the tally (S07-9 AC11, AC12; O82; design 6.1, "A count in
/// progress is found again"). It names the count's property when it isn't
/// the current one, and the start's date when it isn't today. With no
/// count in progress on this phone it shows nothing.
///
/// One widget for Home, Entries and a new count's form, as `LogWorkFab` is
/// for the two tabs (D10: neither feature imports the other). Put it in
/// the tab's own [Scaffold], so a message of that tab still shows. It is
/// advice: it blocks nothing, and it isn't a way in to census.
class CountBanner extends ConsumerWidget {
  const CountBanner({super.key, this.padding = EdgeInsets.zero});

  /// Around the banner, when it shows.
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final run = ref.watch(countInProgressProvider).value;
    if (run == null) return const SizedBox.shrink();
    final current = ref.watch(currentPropertyIdProvider);
    final propertyName = run.propertyId == current
        ? null
        : ref.watch(propertyProvider(run.propertyId)).value?.name;
    final text = countBannerText(
      propertyName: propertyName,
      routeName: run.routeName,
      date: run.date,
      today: ref.watch(todayProvider),
      startMinute: run.startMinute,
    );
    final scheme = Theme.of(context).colorScheme;
    final (background, foreground) = noticeColors(scheme, NoticeTone.info);
    return Padding(
      padding: padding,
      child: Semantics(
        container: true,
        child: Material(
          key: const ValueKey('count-banner'),
          color: background,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 8, 8),
            child: Row(
              children: [
                Icon(Icons.timelapse, color: foreground),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    text,
                    key: const ValueKey('count-banner-text'),
                    style: TextStyle(color: foreground),
                  ),
                ),
                const SizedBox(width: 8),
                TextButton(
                  key: const ValueKey('count-banner-continue'),
                  onPressed: () => context.push(AppRoutes.tally(run.entryId)),
                  child: const Text(TallyTexts.bannerContinue),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
