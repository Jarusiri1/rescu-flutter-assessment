import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../model/deal_model.dart';
import '../../service/flash_countdown_service.dart';

/// Rebuilds [builder] only when this one deal flips to expired.
///
/// It reads a bool, not the clock, so it does not rebuild every second.
class FlashExpiryBuilder extends StatelessWidget {
  final DealModel deal;
  final Widget Function(BuildContext context, bool expired) builder;

  const FlashExpiryBuilder(
      {super.key, required this.deal, required this.builder});

  @override
  Widget build(BuildContext context) {
    final service = Get.find<FlashCountdownService>();
    service.track(deal);
    return Obx(() {
      final expired =
          service.expiredIds.contains(deal.id) || service.isExpired(deal);
      return builder(context, expired);
    });
  }
}