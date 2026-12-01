/// The map's colours (section 1, "Activity colours"; Q51, O10), as ARGB
/// numbers with no Flutter type, so the screens and the report draw the same
/// scene (D21).
library;

import 'dart:math' as math;

import '../activity.dart';

/// Grey, for a feature with "No activity" (O10, Q100). Not an activity.
const noActivityColor = 0xFF9E9E9E;

/// White, for the property boundary's dashed outline. Not an activity.
const boundaryColor = 0xFFFFFFFF;

/// Black, for the type icons drawn on the coloured discs. It has at least
/// 4.5:1 contrast on every colour of [activityColor] (S03-8 AC5).
const pointIconColor = 0xFF000000;

/// The colour of [activity] from section 1's table, or [noActivityColor]
/// for none (S03-8 AC5).
int activityColor(Activity? activity) => switch (activity) {
  null => noActivityColor,
  Activity.habitatControl => 0xFF76FF03,
  Activity.erosionControl => 0xFFFF9100,
  Activity.predatorControl => 0xFFFF1744,
  Activity.supplementalWater => 0xFF2979FF,
  Activity.supplementalFood => 0xFFFFEA00,
  Activity.supplementalShelter => 0xFFD500F9,
  Activity.census => 0xFF00E5FF,
};

/// [argb] with its alpha replaced by [opacity] (0 to 1), e.g. an area's
/// 30% fill.
int withOpacity(int argb, double opacity) {
  final alpha = (opacity.clamp(0.0, 1.0) * 255).round();
  return (alpha << 24) | (argb & 0x00FFFFFF);
}

/// The WCAG contrast ratio of two opaque ARGB colours, 1 to 21.
double contrastRatio(int a, int b) {
  final la = _relativeLuminance(a);
  final lb = _relativeLuminance(b);
  final lighter = la > lb ? la : lb;
  final darker = la > lb ? lb : la;
  return (lighter + 0.05) / (darker + 0.05);
}

double _relativeLuminance(int argb) {
  double channel(int shift) {
    final c = ((argb >> shift) & 0xFF) / 255;
    return c <= 0.04045
        ? c / 12.92
        : math.pow((c + 0.055) / 1.055, 2.4).toDouble();
  }

  return 0.2126 * channel(16) + 0.7152 * channel(8) + 0.0722 * channel(0);
}
