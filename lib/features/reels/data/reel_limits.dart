/// What the backend accepts for one reel. The defaults are the documented
/// limits; `meta.limits` on `GET /feed/reels` overrides them when the server
/// sends it (docs/BACKEND_REQUESTS.md, "Reels").
class ReelLimits {
  const ReelLimits({
    this.maxBytes = 1024 * 1024 * 1024,
    this.maxDuration = const Duration(seconds: 90),
  });
  final int maxBytes;
  final Duration maxDuration;

  static const maxCaption = 2000;

  /// Larger videos ask before they use mobile data, and pause when the phone
  /// leaves Wi-Fi.
  static const mobileDataBytes = 100 * 1024 * 1024;
  static bool wifiOnly(int size) => size > mobileDataBytes;

  /// Missing or invalid values keep the ones of [fallback].
  factory ReelLimits.fromMeta(
    Object? meta, {
    ReelLimits fallback = const ReelLimits(),
  }) {
    final limits = meta is Map ? meta['limits'] : null;
    if (limits is! Map) return fallback;
    final bytes = limits['max_bytes'];
    final seconds = limits['max_duration_seconds'];
    return ReelLimits(
      maxBytes: bytes is int && bytes > 0 ? bytes : fallback.maxBytes,
      maxDuration: seconds is int && seconds > 0
          ? Duration(seconds: seconds)
          : fallback.maxDuration,
    );
  }

  /// "100 MB" or "1 GB".
  String get sizeLabel {
    const mb = 1024 * 1024;
    final gb = maxBytes / (1024 * mb);
    if (gb < 1) return '${maxBytes ~/ mb} MB';
    return '${gb == gb.roundToDouble() ? gb.round() : gb.toStringAsFixed(1)} GB';
  }
}
