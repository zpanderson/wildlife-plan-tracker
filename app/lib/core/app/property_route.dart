import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../data/watch_providers.dart';
import 'app_routes.dart';
import 'current_property.dart';

/// The query parameter naming the property of a route that can be opened
/// from outside the app (S03-24 AC4).
const propertyIdParam = 'propertyId';

/// Wraps the screen of a route opened from outside the app (today a
/// notification; later a shared link), which names its property
/// [propertyId] (S03-24 AC4, F10).
///
/// Opening it makes that property the current one, so what the screen
/// shows and saves is for the property the route names, whichever was
/// current before. An unknown or deleted property opens Home for the
/// current property instead, without [child]'s data. The router's guard
/// sends such a route to Home before it opens; this covers a property
/// deleted while the screen is open.
class OpensForProperty extends ConsumerStatefulWidget {
  const OpensForProperty({
    super.key,
    required this.propertyId,
    required this.child,
  });

  final String propertyId;
  final Widget child;

  @override
  ConsumerState<OpensForProperty> createState() => _OpensForPropertyState();
}

class _OpensForPropertyState extends ConsumerState<OpensForProperty> {
  var _madeCurrent = false;
  var _leaving = false;

  /// Whether initState is over, so the state may rebuild.
  var _started = false;

  @override
  void initState() {
    super.initState();
    ref.listenManual<AsyncValue<Object?>>(propertyProvider(widget.propertyId), (
      _,
      next,
    ) {
      if (!next.hasValue) return;
      if (next.value == null) {
        _goHome();
      } else if (!_madeCurrent) {
        _madeCurrent = true;
        selectCurrentProperty(ref, widget.propertyId);
      }
    }, fireImmediately: true);
    _started = true;
  }

  /// Leaves for Home once this frame is built: a listener may not change
  /// the route.
  void _goHome() {
    if (_leaving) return;
    _leaving = true;
    WidgetsBinding.instance
      ..addPostFrameCallback((_) {
        if (mounted) context.go(AppRoutes.home);
      })
      ..ensureVisualUpdate();
    if (_started && mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    if (_leaving) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    return widget.child;
  }
}
