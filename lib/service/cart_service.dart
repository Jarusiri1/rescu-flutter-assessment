import 'package:get/get.dart';

import '../model/cart_item_model.dart';
import '../model/deal_model.dart';
import '../util/log_service.dart';
import 'flash_countdown_service.dart';

/// App-wide cart. Lives for the whole session.
///
/// NOTE: the starter cart is purely local — it does not reserve stock on the
/// backend. See the "Reservations" feature task in PROBLEM.md.
class CartService extends GetxService {
  final items = <CartItemModel>[].obs;
  final itemCount = 0.obs;

  Worker? _expiryWorker;

  @override
  void onInit() {
    super.onInit();
    // One worker for the whole app. CartService is permanent, so it must be
    // disposed in onClose (same lesson as RES-103).
    _expiryWorker = ever(Get.find<FlashCountdownService>().expiredIds, (_) {
      _removeExpired();
    });
  }

  @override
  void onClose() {
    _expiryWorker?.dispose();
    super.onClose();
  }

  void add(DealModel deal) {
    // A flash deal that has ended can no longer be added.
    if (Get.find<FlashCountdownService>().isExpired(deal)) {
      LogService.log('cart: deal ${deal.id} flash sale expired');
      return;
    }
    final existing = items.firstWhereOrNull((i) => i.deal.id == deal.id);
    if (existing != null) {
      if (existing.quantity >= deal.quantityLeft) {
        LogService.log('cart: cannot add more of deal ${deal.id}');
        return;
      }
      existing.quantity++;
      items.refresh();
    } else {
      items.add(CartItemModel(deal: deal));
    }
    _recount();
  }

  void decrement(int dealId) {
    final existing = items.firstWhereOrNull((i) => i.deal.id == dealId);
    if (existing == null) return;
    existing.quantity--;
    if (existing.quantity <= 0) {
      items.removeWhere((i) => i.deal.id == dealId);
    } else {
      items.refresh();
    }
    _recount();
  }

  void remove(int dealId) {
    items.removeWhere((i) => i.deal.id == dealId);
    _recount();
  }

  void clear() {
    items.clear();
    _recount();
  }

  num get total => items.fold(0, (sum, i) => sum + i.lineTotal);

  /// Removes every line whose flash sale has ended and tells the user.
  void _removeExpired() {
    final flash = Get.find<FlashCountdownService>();
    final expired = items.where((i) => flash.isExpired(i.deal)).toList();
    if (expired.isEmpty) return;
    items.removeWhere((i) => flash.isExpired(i.deal));
    _recount();
    Get.snackbar(
      'Removed from your bag',
      expired.length == 1
          ? '${expired.first.deal.name} — the flash sale has ended.'
          : '${expired.length} items — their flash sales have ended.',
      snackPosition: SnackPosition.BOTTOM,
    );
  }

  void _recount() {
    itemCount.value = items.fold(0, (sum, i) => sum + i.quantity);
  }
}