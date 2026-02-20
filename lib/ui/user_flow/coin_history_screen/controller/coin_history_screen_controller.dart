import 'dart:developer';

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:talk_in/ui/user_flow/coin_history_screen/api/coin_history_api.dart';
import 'package:talk_in/ui/user_flow/coin_history_screen/api/purchase_coin_plan_api.dart';
import 'package:talk_in/ui/user_flow/coin_history_screen/model/coin_history_model.dart';
import 'package:talk_in/ui/user_flow/coin_history_screen/model/purchase_cpin_plan_model.dart';
import 'package:talk_in/utils/constant.dart';
import 'package:talk_in/utils/utils.dart';

class CoinHistoryScreenController extends GetxController {
  int tabIndex = 0;
  GetPurchaseCoinPlanModel? purchaseCoinPlanModel;
  List<Datum> purchaseCoinList = [];
  CoinHistoryModel? coinHistoryModel;
  List<CoinHistory> coinHistoryList = [];
  bool isLoading = false;
  bool isPaginationLoading = false;
  ScrollController scrollController = ScrollController();
  ScrollController scrollController1 = ScrollController();
  DateTimeRange? selectedCoinDateRange;
  DateTimeRange? selectedPaymentDateRange;
  @override
  void onInit() {
    init();
    super.onInit();
  }

  init() async {
    log(")))))))))))))))))))))))))))))))))))))))))))");
    scrollController.addListener(onCoinHistoryPagination);
    scrollController1.addListener(onPaymentHistoryPagination);
    CoinHistoryApi.startPagination = 0;
    PurchaseCoinGetPlanApi.startPagination = 0;

    await paymentHistory();
    await coinHistory();
  }

  void changeTab(int index) {
    tabIndex = index;
    update([Constant.idTabChange]);
  }

  /// get payment history
  paymentHistory() async {
    isLoading = true;
    // update([Constant.idCoinHistory, Constant.idPaymentHistory]);
    update([Constant.idTabChange]);

    purchaseCoinPlanModel = await PurchaseCoinGetPlanApi.callApi(endDate: "All", startDate: "All");
    purchaseCoinList.clear();
    purchaseCoinList.addAll((purchaseCoinPlanModel?.data ?? []));

    isLoading = false;
    update([Constant.idTabChange]);

    // update([Constant.idCoinHistory, Constant.idPaymentHistory]);
  }

  /// get coin history
  coinHistory() async {
    isLoading = true;
    // update([Constant.idCoinHistory, Constant.idPaymentHistory]);
    update([Constant.idTabChange]);

    coinHistoryModel = await CoinHistoryApi.callApi(endDate: "All", startDate: "All");
    coinHistoryList.clear();

    coinHistoryList.addAll((coinHistoryModel?.data ?? []));

    isLoading = false;
    update([Constant.idTabChange]);
  }

  /// coin history refresh
  Future<void> onRefresh() async {
    CoinHistoryApi.startPagination = 0;
    final range = selectedCoinDateRange;
    coinHistoryModel = await CoinHistoryApi.callApi(
      startDate: range != null ? Utils.formatDateToApi(range.start) : "All",
      endDate: range != null ? Utils.formatDateToApi(range.end) : "All",
    );
    coinHistoryList.clear();
    coinHistoryList.addAll((coinHistoryModel?.data ?? []));
    update([Constant.idTabChange]);
  }

  /// purchase coin plan history refresh
  Future<void> onPaymentRefresh() async {
    PurchaseCoinGetPlanApi.startPagination = 0;
    final range = selectedPaymentDateRange;
    purchaseCoinPlanModel = await PurchaseCoinGetPlanApi.callApi(
      startDate: range != null ? Utils.formatDateToApi(range.start) : "All",
      endDate: range != null ? Utils.formatDateToApi(range.end) : "All",
    );
    purchaseCoinList.clear();
    purchaseCoinList.addAll((purchaseCoinPlanModel?.data ?? []));
    update([Constant.idTabChange]);
  }

  /// coin history pagination
  Future<void> onCoinHistoryPagination() async {
    if (scrollController.position.pixels == scrollController.position.maxScrollExtent) {
      isPaginationLoading = true;
      update([Constant.idPaginationListener]);

      final result = await CoinHistoryApi.callApi(
        endDate: selectedCoinDateRange != null ? Utils.formatDateToApi(selectedCoinDateRange!.end) : "All",
        startDate: selectedCoinDateRange != null ? Utils.formatDateToApi(selectedCoinDateRange!.start) : "All",
      );

      final newItems = result?.data ?? [];

      if (newItems.isNotEmpty) {
        coinHistoryList.addAll(newItems);
      }

      isPaginationLoading = false;
      update([Constant.idPaginationListener, Constant.idTabChange]);
    }
  }

  /// payment history pagination
  Future<void> onPaymentHistoryPagination() async {
    if (scrollController1.position.pixels == scrollController1.position.maxScrollExtent) {
      isPaginationLoading = true;
      update([Constant.idPaginationListener]);

      final result = await PurchaseCoinGetPlanApi.callApi(
        endDate: selectedPaymentDateRange != null ? Utils.formatDateToApi(selectedPaymentDateRange!.end) : "All",
        startDate: selectedPaymentDateRange != null ? Utils.formatDateToApi(selectedPaymentDateRange!.start) : "All",
      );

      final newItems = result?.data ?? [];
      if (newItems.isNotEmpty) {
        purchaseCoinList.addAll(newItems);
      }

      isPaginationLoading = false;
      update([Constant.idPaginationListener, Constant.idTabChange]);
    }
  }

  /// apply date filter
  Future<void> applyDateFilter(DateTime startDate, DateTime endDate) async {
    if (tabIndex == 0) {
      selectedPaymentDateRange = DateTimeRange(start: startDate, end: endDate);
      purchaseCoinList.clear();
      isLoading = true;
      update([Constant.idTabChange]);
      PurchaseCoinGetPlanApi.startPagination = 0;

      purchaseCoinPlanModel = await PurchaseCoinGetPlanApi.callApi(
        startDate: Utils.formatDateToApi(startDate),
        endDate: Utils.formatDateToApi(endDate),
      );
      purchaseCoinList.addAll((purchaseCoinPlanModel?.data ?? []));
    } else {
      selectedCoinDateRange = DateTimeRange(start: startDate, end: endDate);
      coinHistoryList.clear();
      isLoading = true;
      update([Constant.idTabChange]);
      CoinHistoryApi.startPagination = 0;

      coinHistoryModel = await CoinHistoryApi.callApi(
        startDate: Utils.formatDateToApi(startDate),
        endDate: Utils.formatDateToApi(endDate),
      );
      coinHistoryList.addAll((coinHistoryModel?.data ?? []));
    }

    isLoading = false;
    update([Constant.idTabChange]);
  }

  /// clear filter
  void clearDateFilter() async {
    if (tabIndex == 0) {
      /// Clear payment date filter
      isLoading = true;
      selectedPaymentDateRange = null;
      purchaseCoinList.clear();
      update([Constant.idTabChange]);

      PurchaseCoinGetPlanApi.startPagination = 0;

      purchaseCoinPlanModel = await PurchaseCoinGetPlanApi.callApi(
        startDate: "All",
        endDate: "All",
      );
      purchaseCoinList.addAll((purchaseCoinPlanModel?.data ?? []));
    } else {
      /// Clear coin date filter
      isLoading = true;
      selectedCoinDateRange = null;
      coinHistoryList.clear();
      update([Constant.idTabChange]);
      CoinHistoryApi.startPagination = 0;

      coinHistoryModel = await CoinHistoryApi.callApi(
        startDate: "All",
        endDate: "All",
      );
      coinHistoryList.addAll((coinHistoryModel?.data ?? []));
    }

    isLoading = false;
    update([Constant.idTabChange]);
  }

  List<Map<String, dynamic>> demoCoinHistory = [
    {
      "_id": "68a5a3b044533f895f85fb01",
      "uniqueId": "HIS-3F9C2A",
      "userCoin": 100,
      "price": 9.99,
      "paymentGateway": "Stripe",
      "date": "8/20/2025, 4:10:30 PM",
      "createdAt": "2025-08-20T10:40:30.000Z"
    },
    {
      "_id": "68a5a3ab44533f895f85fb02",
      "uniqueId": "HIS-0A1B2C",
      "userCoin": 250,
      "price": 19.99,
      "paymentGateway": "Razorpay",
      "date": "8/20/2025, 4:08:12 PM",
      "createdAt": "2025-08-20T10:38:12.000Z"
    },
    {
      "_id": "68a5a3a544533f895f85fb03",
      "uniqueId": "HIS-7D4E89",
      "userCoin": 50,
      "price": 4.99,
      "paymentGateway": "PayPal",
      "date": "8/20/2025, 4:05:45 PM",
      "createdAt": "2025-08-20T10:35:45.000Z"
    },
    {
      "_id": "68a5a39f44533f895f85fb04",
      "uniqueId": "HIS-C1E3F7",
      "userCoin": 500,
      "price": 39.99,
      "paymentGateway": "Stripe",
      "date": "8/20/2025, 4:03:05 PM",
      "createdAt": "2025-08-20T10:33:05.000Z"
    },
    {
      "_id": "68a5a39a44533f895f85fb05",
      "uniqueId": "HIS-AB12EF",
      "userCoin": 150,
      "price": 12.99,
      "paymentGateway": "Google Pay",
      "date": "8/20/2025, 4:01:17 PM",
      "createdAt": "2025-08-20T10:31:17.000Z"
    },
    {
      "_id": "68a5a39444533f895f85fb06",
      "uniqueId": "HIS-91F0CC",
      "userCoin": 75,
      "price": 7.49,
      "paymentGateway": "Apple Pay",
      "date": "8/20/2025, 3:59:59 PM",
      "createdAt": "2025-08-20T10:29:59.000Z"
    },
    {
      "_id": "68a5a38e44533f895f85fb07",
      "uniqueId": "HIS-55D8A0",
      "userCoin": 300,
      "price": 24.99,
      "paymentGateway": "Paytm",
      "date": "8/20/2025, 3:58:22 PM",
      "createdAt": "2025-08-20T10:28:22.000Z"
    },
    {
      "_id": "68a5a38844533f895f85fb08",
      "uniqueId": "HIS-5B7E21",
      "userCoin": 200,
      "price": 16.99,
      "paymentGateway": "Stripe",
      "date": "8/20/2025, 3:55:33 PM",
      "createdAt": "2025-08-20T10:25:33.000Z"
    },
    {
      "_id": "68a5a38244533f895f85fb09",
      "uniqueId": "HIS-0D6B4A",
      "userCoin": 40,
      "price": 3.49,
      "paymentGateway": "Razorpay",
      "date": "8/20/2025, 3:53:10 PM",
      "createdAt": "2025-08-20T10:23:10.000Z"
    },
    {
      "_id": "68a5a37c44533f895f85fb0a",
      "uniqueId": "HIS-6E2F10",
      "userCoin": 1000,
      "price": 74.99,
      "paymentGateway": "PayPal",
      "date": "8/20/2025, 3:50:45 PM",
      "createdAt": "2025-08-20T10:20:45.000Z"
    },
    {
      "_id": "68a5a37644533f895f85fb0b",
      "uniqueId": "HIS-FA73B2",
      "userCoin": 60,
      "price": 5.49,
      "paymentGateway": "Stripe",
      "date": "8/20/2025, 3:48:05 PM",
      "createdAt": "2025-08-20T10:18:05.000Z"
    },
    {
      "_id": "68a5a37044533f895f85fb0c",
      "uniqueId": "HIS-33C9D1",
      "userCoin": 120,
      "price": 10.99,
      "paymentGateway": "Google Pay",
      "date": "8/20/2025, 3:45:30 PM",
      "createdAt": "2025-08-20T10:15:30.000Z"
    }
  ];
}
