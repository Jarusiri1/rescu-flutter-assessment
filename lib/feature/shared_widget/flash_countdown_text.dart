import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../service/flash_countdown_service.dart';

/// Live "mm:ss" (or "hh:mm:ss" above one hour) text.
///
/// The Obx wraps only this Text, so the per-second rebuild never touches the
/// card or the list around it.
class FlashCountdownText extends StatelessWidget {
  final DateTime endsAt;
  final TextStyle? style;

  const FlashCountdownText({super.key, required this.endsAt, this.style});

  @override
  Widget build(BuildContext context) {
    final service = Get.find<FlashCountdownService>();
    return Obx(() {
      final remaining = endsAt.difference(service.now.value);
      return Text(format(remaining), style: style);
    });
  }

  static String format(Duration remaining) {
    if (remaining.isNegative) return '00:00';
    final h = remaining.inHours;
    final m = (remaining.inMinutes % 60).toString().padLeft(2, '0');
    final s = (remaining.inSeconds % 60).toString().padLeft(2, '0');
    return h > 0 ? '$h:$m:$s' : '$m:$s';
  }
}