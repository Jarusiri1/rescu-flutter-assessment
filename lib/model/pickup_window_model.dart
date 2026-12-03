import 'package:intl/intl.dart';

/// A store's pickup window. The API sends instants as ISO-8601 UTC strings.
///
/// Labels and "today" checks use market time (Asia/Bangkok, UTC+7), not the
/// device time zone, so every user sees the same pickup times for a store.
class PickupWindowModel {
  /// Market time (UTC+7) wall clock, stored as a UTC DateTime so that
  /// [DateTime.hour] and [DateTime.day] read the market's local values.
  final DateTime start;
  final DateTime end;

  /// The absolute instants, kept for comparisons with "now".
  final DateTime startInstant;
  final DateTime endInstant;

  static const Duration _marketOffset = Duration(hours: 7);

  const PickupWindowModel({
    required this.start,
    required this.end,
    required this.startInstant,
    required this.endInstant,
  });

  factory PickupWindowModel.fromJson(Map<String, dynamic> json) {
    final startUtc = DateTime.parse(json['start'] as String? ?? '').toUtc();
    final endUtc = DateTime.parse(json['end'] as String? ?? '').toUtc();
    return PickupWindowModel(
      start: startUtc.add(_marketOffset),
      end: endUtc.add(_marketOffset),
      startInstant: startUtc,
      endInstant: endUtc,
    );
  }

  /// Human readable label in market time, e.g. "06:00 – 09:30".
  String get label =>
      '${DateFormat('HH:mm').format(start)} – ${DateFormat('HH:mm').format(end)}';

  /// Whether pickup starts on today's market date.
  bool get isToday {
    final nowMarket = DateTime.now().toUtc().add(_marketOffset);
    return start.year == nowMarket.year &&
        start.month == nowMarket.month &&
        start.day == nowMarket.day;
  }

  /// Whether the store is currently accepting pickups.
  bool get isOpenNow {
    final now = DateTime.now();
    return now.isAfter(startInstant) && now.isBefore(endInstant);
  }

  Duration get untilStart => startInstant.difference(DateTime.now());
}