import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:pull_to_refresh/pull_to_refresh.dart';

import '../../model/deal_model.dart';
import '../../repository/deal_repo.dart';
import '../../util/log_service.dart';

class HomeController extends GetxController {
  final DealRepo dealRepo;

  HomeController({required this.dealRepo});

  final deals = <DealModel>[].obs;
  final flashDeals = <DealModel>[].obs;
  final isLoading = true.obs;
  final todayOnly = false.obs;

  // Flips only when crossing a threshold, so listeners do not rebuild every pixel.
  final isScrolled = false.obs;
  final showScrollToTop = false.obs;

  final scrollController = ScrollController();
  final refreshController = RefreshController();

  int _page = 1;
  int _totalPages = 1;
  bool _isFetchingMore = false;

  // blocks loadMore while a refresh is running.
  bool _isRefreshing = false;

  // bumped on every refresh so that older responses can be discarded.
  int _generation = 0;

  bool get hasMore => _page < _totalPages;

  List<DealModel> get visibleDeals => todayOnly.value
      ? deals.where((d) => d.pickupWindow.isToday).toList()
      : deals.toList();

  @override
  void onInit() {
    super.onInit();
    scrollController.addListener(_onScroll);
    _initialLoad();
  }

  void _onScroll() {
    final offset = scrollController.offset;
    isScrolled.value = offset > 4;
    showScrollToTop.value = offset > 800;
  }

  Future<void> _initialLoad() async {
    isLoading.value = true;
    try {
      await Future.wait([refreshDeals(), _loadFlashDeals()]);
    } catch (e) {
      LogService.error('initial load failed', e);
    }
    isLoading.value = false;
  }

  Future<void> _loadFlashDeals() async {
    flashDeals.assignAll(await dealRepo.fetchFlashDeals());
  }

  Future<void> refreshDeals() async {
    // start a new generation, which invalidates pending requests.
    final generation = ++_generation;
    _isRefreshing = true;
    try {
      final res = await dealRepo.fetchDeals(page: 1);
      // a newer refresh has started, so drop this result.
      if (isClosed || generation != _generation) return;
      // reset the page only after page 1 has actually arrived.
      _page = 1;
      _totalPages = res.totalPages;
      deals.assignAll(res.items);
      refreshController.refreshCompleted();
      // allow loading more again after reaching the last page.
      refreshController.resetNoData();
    } catch (e) {
      // end the header spinner when a refresh fails.
      LogService.error('refresh failed', e);
      if (isClosed || generation != _generation) return;
      refreshController.refreshFailed();
    } finally {
      _isRefreshing = false;
      // clear the footer spinner left by a discarded or blocked loadMore.
      if (refreshController.footerStatus == LoadStatus.loading) {
        refreshController.loadComplete();
      }
    }
  }

  Future<void> loadMore() async {
    // do not load the next page while refreshing.
    if (_isRefreshing || _isFetchingMore) return;
    if (!hasMore) {
      refreshController.loadNoData();
      return;
    }
    _isFetchingMore = true;
    // remember the generation this request belongs to.
    final generation = _generation;
    // do not change _page until the request succeeds.
    final nextPage = _page + 1;
    try {
      final res = await dealRepo.fetchDeals(page: nextPage);
      // a refresh happened meanwhile, so drop this stale page.
      if (isClosed || generation != _generation) return;
      _page = nextPage;
      _totalPages = res.totalPages;
      deals.addAll(res.items);
      refreshController.loadComplete();
    } catch (e) {
      LogService.error('loadMore failed', e);
      if (isClosed || generation != _generation) return;
      // show the failed state; _page needs no rollback.
      refreshController.loadFailed();
    } finally {
      _isFetchingMore = false;
    }
  }

  void scrollToTop() {
    scrollController.animateTo(0,
        duration: const Duration(milliseconds: 400), curve: Curves.easeOut);
  }

  @override
  void onClose() {
    scrollController.dispose();
    refreshController.dispose();
    super.onClose();
  }
}