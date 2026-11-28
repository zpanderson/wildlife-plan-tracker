/// The kinds of [Frequency]. Persist by [name], never by index.
enum FrequencyKind {
  once,
  times,
  weekly,
  monthly,
  ongoing;

  /// The kind whose [name] is [name].
  ///
  /// Throws a [FormatException] for an unknown name.
  static FrequencyKind fromName(String name) {
    final kind = values.asNameMap()[name];
    if (kind == null) {
      throw FormatException('Unknown frequency kind "$name"', name);
    }
    return kind;
  }
}

/// How often a practice is done in a year (SCH-1): once, a set number of
/// times, weekly, monthly or ongoing.
final class Frequency {
  const Frequency._(this.kind, this.count);

  /// A set number of times a year. Throws a [RangeError] (an
  /// [ArgumentError]) unless [count] is from [minCount] to [maxCount].
  factory Frequency.times(int count) {
    RangeError.checkValueInInterval(count, minCount, maxCount, 'count');
    return Frequency._(FrequencyKind.times, count);
  }

  /// The frequency of [kind]; [count] is required for [FrequencyKind.times]
  /// and must be null otherwise. Throws an [ArgumentError] when it is not.
  factory Frequency.of(FrequencyKind kind, [int? count]) {
    if (kind != FrequencyKind.times && count != null) {
      throw ArgumentError.value(count, 'count', 'only allowed for "times"');
    }
    return switch (kind) {
      FrequencyKind.once => once,
      FrequencyKind.times => Frequency.times(
        count ?? (throw ArgumentError.notNull('count')),
      ),
      FrequencyKind.weekly => weekly,
      FrequencyKind.monthly => monthly,
      FrequencyKind.ongoing => ongoing,
    };
  }

  /// Reads `{"kind": "once"}` or `{"kind": "times", "count": 3}`.
  ///
  /// Throws a [FormatException] for an unknown kind, a missing or invalid
  /// count for "times", or a count on any other kind.
  factory Frequency.fromJson(Map<String, Object?> json) {
    final kind = switch (json['kind']) {
      final String name => FrequencyKind.fromName(name),
      _ => throw FormatException('A frequency needs a "kind" string', json),
    };
    final count = switch (json['count']) {
      null => null,
      final int n => n,
      _ => throw FormatException(
        'A frequency "count" must be an integer',
        json,
      ),
    };
    if (kind == FrequencyKind.times &&
        (count == null || count < minCount || count > maxCount)) {
      throw FormatException(
        'A "times" frequency needs a count from $minCount to $maxCount',
        json,
      );
    }
    if (kind != FrequencyKind.times && count != null) {
      throw FormatException('Only a "times" frequency can have a count', json);
    }
    return Frequency.of(kind, count);
  }

  static const minCount = 2;
  static const maxCount = 99;

  static const once = Frequency._(FrequencyKind.once, null);
  static const weekly = Frequency._(FrequencyKind.weekly, null);
  static const monthly = Frequency._(FrequencyKind.monthly, null);
  static const ongoing = Frequency._(FrequencyKind.ongoing, null);

  final FrequencyKind kind;

  /// Times a year, only for [FrequencyKind.times]; otherwise null.
  final int? count;

  /// "Once", "3 times a year", "Weekly", "Monthly" or "Ongoing".
  String get label => switch (kind) {
    FrequencyKind.once => 'Once',
    FrequencyKind.times => '$count times a year',
    FrequencyKind.weekly => 'Weekly',
    FrequencyKind.monthly => 'Monthly',
    FrequencyKind.ongoing => 'Ongoing',
  };

  Map<String, Object?> toJson() => {
    'kind': kind.name,
    if (kind == FrequencyKind.times) 'count': count,
  };

  @override
  bool operator ==(Object other) =>
      other is Frequency && other.kind == kind && other.count == count;

  @override
  int get hashCode => Object.hash(kind, count);

  @override
  String toString() => kind == FrequencyKind.times
      ? 'Frequency.times($count)'
      : 'Frequency.${kind.name}';
}
