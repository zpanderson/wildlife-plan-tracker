import 'dart:async';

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
///
/// With no [propertyId] it does nothing: a route that may come with or
/// without one (the Map tab's) is wrapped either way, so the screen under
/// it keeps its state when the route changes, a map tool included (D43,
/// S05-20 AC9). The same route opened again for another property makes
/// that one current.
class OpensForProperty extends ConsumerStatefulWidget {
  const OpensForProperty({
    super.key,
    required this.propertyId,
    required this.child,
  });

  final String? propertyId;
  final Widget child;

  @override
  ConsumerState<OpensForProperty> createState() => _OpensForPropertyState();
}

class _OpensForPropertyState extends ConsumerState<OpensForProperty> {
  var _madeCurrent = false;
  var _leaving = false;
  ProviderSubscription<AsyncValue<Object?>>? _property;

  /// Whether initState is over, so the state may rebuild.
  var _started = false;

  @override
  void initState() {
    super.initState();
    _follow(widget.propertyId);
    _started = true;
  }

  @override
  void didUpdateWidget(OpensForProperty oldWidget) {
    super.didUpdateWidget(oldWidget);
    final id = widget.propertyId;
    if (id != null && id != oldWidget.propertyId) _follow(id);
  }

  /// Makes property [id] current once it is read, or opens Home when it
  /// doesn't exist.
  void _follow(String? id) {
    _property?.close();
    _property = null;
    if (id == null) return;
    _madeCurrent = false;
    _property = ref.listenManual<AsyncValue<Object?>>(propertyProvider(id), (
      _,
      next,
    ) {
      if (!next.hasValue) return;
      if (next.value == null) {
        _goHome();
      } else if (!_madeCurrent) {
        _madeCurrent = true;
        unawaited(_select(id));
      }
    }, fireImmediately: true);
  }

  /// Makes property [id] current. When a map tool's "Keep editing" keeps
  /// the property that was current (D43, S05-20 AC2), the route is
  /// dropped: this screen closes, back to what was open, or to Home. A
  /// tapped reminder asks before it opens the route, so this is for the
  /// routes opened another way.
  Future<void> _select(String id) async {
    if (await selectCurrentProperty(ref, id) || !mounted) return;
    leaveDroppedRoute(context);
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

/// Closes the screen of a route opened for another property when the
/// change of property was dropped (a map tool's "Keep editing", D43,
/// S05-20 AC2): back to what was open, or Home when nothing is under it.
void leaveDroppedRoute(BuildContext context) {
  final router = GoRouter.of(context);
  if (router.canPop()) {
    router.pop();
  } else {
    router.go(AppRoutes.home);
  }
}
