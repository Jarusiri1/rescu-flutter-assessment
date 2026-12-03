import 'dart:async';

import 'package:get/get.dart';

import '../model/deal_model.dart';

/// One shared ticker for every flash-sale countdown in the app.
///
/// A timer per card would mean 100+ timers. This service owns a single
/// periodic timer, so the cost does not grow with the number of cards.
class FlashCountdownService extends GetxService {
  /// Changes every second. Only tiny countdown texts listen to it.
  final now = DateTime.now().obs;

  /// Deal ids whose countdown has reached zero. An id is added once, so cards
  /// listening to it rebuild once, not every second.
  final expiredIds = <int>{}.obs;

  final Map<int, DateTime> _endsAt = {};
  Timer? _timer;

  @override
  void onInit() {
    super.onInit();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) => _tick());
  }

  @override
  void onClose() {
    _timer?.cancel();
    super.onClose();
  }

  /// Remember a deal's end time. Safe to call on every build; the latest
  /// value wins (a refresh may bring a new end time).
  void track(DealModel deal) {
    final ends = deal.flashSaleEndsAt;
    if (ends == null) return;
    _endsAt[deal.id] = ends;
    if (!ends.isAfter(DateTime.now())) _markExpired(deal.id);
  }

  /// Computed from the clock, so a deal that already ended when it was loaded
  /// is expired immediately, without waiting for the next tick.
  bool isExpired(DealModel deal) {
    final ends = deal.flashSaleEndsAt;
    if (ends == null) return false;
    return !ends.isAfter(DateTime.now());
  }

  void _tick() {
    final current = DateTime.now();
    now.value = current;
    _endsAt.forEach((id, ends) {
      if (!ends.isAfter(current)) _markExpired(id);
    });
  }

  void _markExpired(int id) {
    // RxSet only notifies when something is really added.
    if (!expiredIds.contains(id)) expiredIds.add(id);
  }
}