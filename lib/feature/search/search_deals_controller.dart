import 'package:get/get.dart';

import '../../model/deal_model.dart';
import '../../repository/deal_repo.dart';
import '../../util/log_service.dart';
//import 'package:flutter/foundation.dart';

class SearchDealsController extends GetxController {
  final DealRepo dealRepo;

  SearchDealsController({required this.dealRepo});

  final results = <DealModel>[].obs;
  final isLoading = false.obs;
  final hasSearched = false.obs;

  //Number of the latest search.
  //Old searches can finish late,and we use this number to know if a result is still the newest one.
  int _requestId = 0;

  void onQueryChanged(String query) {
    _search(query);
  }

  Future<void> _search(String query) async {

    //Give this search a new number. Older searches are now "old".
    final id = ++_requestId;

    if (query.trim().isEmpty) {
      results.clear();
      hasSearched.value = false;

      //Old searches will not stop the spinner,so stop it here.
      isLoading.value = false;

      return;
    }
    isLoading.value = true;
    hasSearched.value = true;
    try {
      final found = await dealRepo.search(query);
      if (id != _requestId) {
        //debugPrint('dropped stale response: q=$query');
        return;
      }
      results.assignAll(found);
    } catch (e) {

      //An old search failed. The user does not care,so ignore it.
      if (id != _requestId) return;

      LogService.error('search failed', e);
    }

    //Only the newest search can stop the spinner.
    if (id == _requestId) isLoading.value = false;
  }
}