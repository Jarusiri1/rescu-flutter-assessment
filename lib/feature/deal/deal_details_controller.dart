import 'package:get/get.dart';

import '../../model/deal_model.dart';
import '../../repository/deal_repo.dart';
import '../../service/analytics_service.dart';
import '../../service/cart_service.dart';
import '../../util/log_service.dart';

class DealDetailsController extends GetxController {
  final DealRepo dealRepo;
  final CartService cartService;
  final AnalyticsService analytics;

  DealDetailsController({
    required this.dealRepo,
    required this.cartService,
    required this.analytics,
  });

  late final DealModel deal;
  final isLoadingDeal = true.obs;

  final _quantityLeft = RxnInt();
  int? get quantityLeft => _quantityLeft.value;

  // Keep the worker so we can stop it in onClose().
  // cartService outlives this controller, so the listener must be removed here.
  Worker? _cartWorker;

  @override
  void onInit() {
    super.onInit();
    final args = Get.arguments;
    if (args is DealModel) {
      _setDeal(args);
    } else {
      // Deep links carry only the id in the query string, not a DealModel.
      final id = int.tryParse(Get.parameters['id'] ?? '');
      if (id == null) {
        LogService.error('deal route without valid id', Get.parameters);
        return;
      }
      _loadById(id);
    }
  }

  Future<void> _loadById(int id) async {
    try {
      _setDeal(await dealRepo.fetchById(id));
    } catch (e) {
      LogService.error('load deal by id failed', e);
    }
  }

  void _setDeal(DealModel d) {
    deal = d;
    _quantityLeft.value = d.quantityLeft;
    isLoadingDeal.value = false;
    analytics.logEvent('deal_details_view', {
      'deal_id': d.id,
      'source': Get.parameters['source'] ?? 'unknown',
    });
    _cartWorker ??= ever(cartService.itemCount, (_) => _recheckAvailability());
  }

  @override
  void onClose() {
    _cartWorker?.dispose();
    super.onClose();
  }

  Future<void> _recheckAvailability() async {
    LogService.log('re-checking availability for deal ${deal.id}');
    final fresh = await dealRepo.fetchById(deal.id);
    _quantityLeft.value = fresh.quantityLeft;
  }

  void addToCart() {
    cartService.add(deal);
    Get.snackbar(
      'Added to bag',
      '${deal.name} — pick up ${deal.pickupWindow.label}',
      snackPosition: SnackPosition.BOTTOM,
      duration: const Duration(seconds: 2),
    );
  }
}