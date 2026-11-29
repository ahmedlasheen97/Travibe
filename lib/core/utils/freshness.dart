/// When data was last fetched successfully, to skip repeat requests made
/// seconds apart (quick tab switches, app resume, duplicate triggers).
class Freshness {
  Freshness({DateTime Function()? clock}) : _clock = clock ?? DateTime.now;

  final DateTime Function() _clock;
  DateTime? _at;

  /// True when the last success is younger than [maxAge].
  bool isFresh(Duration maxAge) {
    final at = _at;
    if (at == null) return false;
    final age = _clock().difference(at);
    return !age.isNegative && age < maxAge;
  }

  void mark() => _at = _clock();
  void reset() => _at = null;
}
