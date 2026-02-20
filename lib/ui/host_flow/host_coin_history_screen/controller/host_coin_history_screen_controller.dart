import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:talk_in/ui/host_flow/host_coin_history_screen/api/host_coin_history_api.dart';
import 'package:talk_in/ui/host_flow/host_coin_history_screen/api/withdrawal_record_api.dart';
import 'package:talk_in/ui/host_flow/host_coin_history_screen/model/coin_history_model.dart';
import 'package:talk_in/ui/host_flow/host_coin_history_screen/model/withdrawal_record_model.dart';
import 'package:talk_in/utils/constant.dart';
import 'package:talk_in/utils/utils.dart';

class HostCoinHistoryScreenController extends GetxController {
  int tabIndex = 0;
  bool isLoading = false;
  HostCoinHistoryModel? coinHistoryModel;
  List<HostCoinHistory> hostCoinHistoryList = [];
  bool isPaginationLoading = false;

  ScrollController scrollController = ScrollController();
  ScrollController scrollController1 = ScrollController();
  WithdrawalRecordModel? withdrawalRecordModel;
  List<Datum> withdrawalRecordList = [];
  List<bool> isExpandedList = [];
  DateTimeRange? selectedCoinDateRange;
  DateTimeRange? selectedWithdrawDateRange;

  @override
  void onInit() {
    init();
    super.onInit();
  }

  init() async {
    scrollController.addListener(onCoinHistoryPagination);
    scrollController1.addListener(onWithdrawalHistoryPagination);

    WithdrawalRecordApi.startPagination = 0;
    HostCoinHistoryApi.startPagination = 0;

    coinHistory();
    withdrawalRecord();
  }

  void changeTab(int index) {
    tabIndex = index;
    update([Constant.idTabChange]);
  }

  /// get coin history
  coinHistory() async {
    isLoading = true;
    update([Constant.idTabChange]);

    coinHistoryModel = await HostCoinHistoryApi.callApi(endDate: "All", startDate: "All");
    hostCoinHistoryList.clear();
    hostCoinHistoryList.addAll((coinHistoryModel?.data ?? []));

    isLoading = false;
    update([Constant.idTabChange]);
  }

  /// get withdrawal record
  withdrawalRecord() async {
    isLoading = true;
    update([Constant.idTabChange]);
    withdrawalRecordModel = await WithdrawalRecordApi.callApi(endDate: "All", startDate: "All");
    withdrawalRecordList.clear();
    withdrawalRecordList.addAll((withdrawalRecordModel?.data ?? []));

    isLoading = false;
    update([Constant.idTabChange]);
  }

  /// WithdrawalRecordApi refresh
  onRefresh() async {
    WithdrawalRecordApi.startPagination = 0;
    final range = selectedWithdrawDateRange;

    withdrawalRecordModel = await WithdrawalRecordApi.callApi(
      startDate: range != null ? Utils.formatDateToApi(range.start) : "All",
      endDate: range != null ? Utils.formatDateToApi(range.end) : "All",
    );
    withdrawalRecordList.clear();
    withdrawalRecordList.addAll((withdrawalRecordModel?.data ?? []));
    update([Constant.idTabChange]);
  }

  /// host coin history refresh
  refreshHostCoinHistory() async {
    HostCoinHistoryApi.startPagination = 0;
    final range = selectedCoinDateRange;
    coinHistoryModel = await HostCoinHistoryApi.callApi(
      startDate: range != null ? Utils.formatDateToApi(range.start) : "All",
      endDate: range != null ? Utils.formatDateToApi(range.end) : "All",
    );
    hostCoinHistoryList.clear();
    hostCoinHistoryList.addAll((coinHistoryModel?.data ?? []));
    update([Constant.idTabChange]);
  }

  /// coin history pagination
  Future<void> onCoinHistoryPagination() async {
    if (scrollController.position.pixels == scrollController.position.maxScrollExtent) {
      isPaginationLoading = true;
      update([Constant.idPaginationListener]);

      final result = await HostCoinHistoryApi.callApi(
        endDate: selectedCoinDateRange != null ? Utils.formatDateToApi(selectedCoinDateRange!.end) : "All",
        startDate: selectedCoinDateRange != null ? Utils.formatDateToApi(selectedCoinDateRange!.start) : "All",
      );

      final newItems = result?.data ?? [];
      if (newItems.isNotEmpty) {
        hostCoinHistoryList.addAll(newItems);
      }

      isPaginationLoading = false;
      update([Constant.idPaginationListener, Constant.idTabChange]);
    }
  }

  /// withdrawal history pagination
  Future<void> onWithdrawalHistoryPagination() async {
    if (scrollController1.position.pixels == scrollController1.position.maxScrollExtent) {
      isPaginationLoading = true;
      update([Constant.idPaginationListener]);

      final result = await WithdrawalRecordApi.callApi(
        endDate: selectedWithdrawDateRange != null ? Utils.formatDateToApi(selectedWithdrawDateRange!.end) : "All",
        startDate: selectedWithdrawDateRange != null ? Utils.formatDateToApi(selectedWithdrawDateRange!.start) : "All",
      );
      final newItems = result?.data ?? [];
      if (newItems.isNotEmpty) {
        withdrawalRecordList.addAll(newItems);
      }

      isPaginationLoading = false;
      update([Constant.idPaginationListener, Constant.idTabChange]);
    }
  }

  /// apply date filter
  Future<void> applyDateFilter(DateTime startDate, DateTime endDate) async {
    if (tabIndex == 1) {
      selectedWithdrawDateRange = DateTimeRange(start: startDate, end: endDate);
      withdrawalRecordList.clear();
      isLoading = true;
      update([Constant.idTabChange]);
      WithdrawalRecordApi.startPagination = 0;

      withdrawalRecordModel = await WithdrawalRecordApi.callApi(
        startDate: Utils.formatDateToApi(startDate),
        endDate: Utils.formatDateToApi(endDate),
      );
      withdrawalRecordList.addAll((withdrawalRecordModel?.data ?? []));
    } else {
      selectedCoinDateRange = DateTimeRange(start: startDate, end: endDate);
      hostCoinHistoryList.clear();
      isLoading = true;
      update([Constant.idTabChange]);
      HostCoinHistoryApi.startPagination = 0;

      coinHistoryModel = await HostCoinHistoryApi.callApi(
        startDate: Utils.formatDateToApi(startDate),
        endDate: Utils.formatDateToApi(endDate),
      );
      hostCoinHistoryList.addAll((coinHistoryModel?.data ?? []));
    }

    isLoading = false;
    update([Constant.idTabChange]);
  }

  /// clear filter
  void clearDateFilter() async {
    isLoading = true;
    if (tabIndex == 1) {
      selectedWithdrawDateRange = null;
      withdrawalRecordList.clear();
      isLoading = true;
      update([Constant.idTabChange]);
      WithdrawalRecordApi.startPagination = 0;

      withdrawalRecordModel = await WithdrawalRecordApi.callApi(
        startDate: "All",
        endDate: "All",
      );
      withdrawalRecordList.addAll((withdrawalRecordModel?.data ?? []));
    } else {
      // Clear coin date filter
      selectedCoinDateRange = null;
      hostCoinHistoryList.clear();
      isLoading = true;
      update([Constant.idTabChange]);
      HostCoinHistoryApi.startPagination = 0;

      coinHistoryModel = await HostCoinHistoryApi.callApi(
        startDate: "All",
        endDate: "All",
      );
      hostCoinHistoryList.addAll((coinHistoryModel?.data ?? []));
    }

    isLoading = false;
    update([Constant.idTabChange]);
  }

  /// Function to initialize the expansion state
  void initializeExpansionState(int itemCount) {
    Future.delayed(Duration.zero, () {
      if (isExpandedList.length != itemCount) {
        isExpandedList = List.generate(itemCount, (index) => false);
        update([Constant.idTabChange]); // Ensure this is called after the current build phase
      }
    });
  }

  /// Toggle the expanded/collapsed state for a particular item
  void toggleExpanded(int index) {
    if (index >= 0 && index < isExpandedList.length) {
      isExpandedList[index] = !isExpandedList[index];
      update([Constant.idTabChange]); // Update the UI after toggling the state
    }
  }

  /// =================== DEMO DATA REMOVE ===================

  List<Map<String, dynamic>> demoHostCoinHistory = [
    {
      "_id": "68a709ed44533f895f860aaf",
      "duration": "00:00:06",
      "listenerCoin": 8,
      "payoutStatus": 0,
      "date": "8/21/2025, 5:28:42 PM",
      "type": 3,
      "createdAt": "2025-08-21T11:58:37.684Z",
      "fullName": "David Lena",
      "profilePic": "https://lh3.googleusercontent.com/a/ACg8ocKFa1duAVIJovF8Ttive3f-RQC7dPNG3blD_s-RMSo1EjI25g=s96-c"
    },
    {
      "_id": "98b821fe44533f895f860bbd",
      "duration": "00:00:12",
      "listenerCoin": 15,
      "payoutStatus": 1,
      "date": "8/21/2025, 6:05:10 PM",
      "type": 2,
      "createdAt": "2025-08-21T12:35:40.125Z",
      "fullName": "Sarah Kim",
      "profilePic": "https://randomuser.me/api/portraits/women/44.jpg"
    },
    {
      "_id": "45c210ab77223f895f860cde",
      "duration": "00:00:08",
      "listenerCoin": 10,
      "payoutStatus": 0,
      "date": "8/22/2025, 9:15:22 AM",
      "type": 1,
      "createdAt": "2025-08-22T03:45:22.250Z",
      "fullName": "Michael Chen",
      "profilePic": "https://randomuser.me/api/portraits/men/32.jpg"
    },
    {
      "_id": "72d534ef99213f895f860dde",
      "duration": "00:00:20",
      "listenerCoin": 25,
      "payoutStatus": 1,
      "date": "8/22/2025, 10:45:59 AM",
      "type": 3,
      "createdAt": "2025-08-22T05:15:59.480Z",
      "fullName": "Emily Davis",
      "profilePic": "https://randomuser.me/api/portraits/women/65.jpg"
    },
    {
      "_id": "11f434ae55223f895f860fff",
      "duration": "00:00:15",
      "listenerCoin": 12,
      "payoutStatus": 0,
      "date": "8/22/2025, 11:30:12 AM",
      "type": 2,
      "createdAt": "2025-08-22T06:00:12.900Z",
      "fullName": "John Smith",
      "profilePic": "https://randomuser.me/api/portraits/men/11.jpg"
    },
    {
      "_id": "87a910fe33423f895f860abc",
      "duration": "00:00:09",
      "listenerCoin": 9,
      "payoutStatus": 1,
      "date": "8/22/2025, 1:05:30 PM",
      "type": 1,
      "createdAt": "2025-08-22T07:35:30.200Z",
      "fullName": "Olivia Martinez",
      "profilePic": "https://randomuser.me/api/portraits/women/50.jpg"
    },
    {
      "_id": "99b102de11423f895f860bcd",
      "duration": "00:00:14",
      "listenerCoin": 18,
      "payoutStatus": 0,
      "date": "8/22/2025, 2:12:45 PM",
      "type": 2,
      "createdAt": "2025-08-22T08:42:45.350Z",
      "fullName": "Daniel Johnson",
      "profilePic": "https://randomuser.me/api/portraits/men/23.jpg"
    },
    {
      "_id": "10c233ef55423f895f860cde",
      "duration": "00:00:07",
      "listenerCoin": 7,
      "payoutStatus": 0,
      "date": "8/22/2025, 3:25:11 PM",
      "type": 3,
      "createdAt": "2025-08-22T09:55:11.540Z",
      "fullName": "Sophia Lee",
      "profilePic": "https://randomuser.me/api/portraits/women/14.jpg"
    },
    {
      "_id": "21d344ff66423f895f860def",
      "duration": "00:00:16",
      "listenerCoin": 20,
      "payoutStatus": 1,
      "date": "8/22/2025, 4:40:58 PM",
      "type": 2,
      "createdAt": "2025-08-22T11:10:58.670Z",
      "fullName": "James Wilson",
      "profilePic": "https://randomuser.me/api/portraits/men/41.jpg"
    },
    {
      "_id": "32e455aa77423f895f860eff",
      "duration": "00:00:11",
      "listenerCoin": 13,
      "payoutStatus": 0,
      "date": "8/22/2025, 5:55:22 PM",
      "type": 1,
      "createdAt": "2025-08-22T12:25:22.890Z",
      "fullName": "Ava Thompson",
      "profilePic": "https://randomuser.me/api/portraits/women/29.jpg"
    }
  ];
  List<Map<String, dynamic>> demoHostWithdrawalHistory = [
    {
      "_id": "68a70ba044533f895f860ae6",
      "listenerId": "68a6ddc344533f895f86062b",
      "uniqueId": "HIS-1AE37B",
      "status": 1,
      "coin": 20,
      "amount": 0.2,
      "paymentGateway": "Bank Transfer",
      "paymentDetails": {"Account Number": "ygvhtsgbu"},
      "reason": "",
      "requestDate": "8/21/2025, 5:35:52 PM",
      "acceptOrDeclineDate": "",
      "createdAt": "2025-08-21T12:05:52.831Z",
      "updatedAt": "2025-08-21T12:05:52.831Z"
    },
    {
      "_id": "78b81cd155633f895f8611c2",
      "listenerId": "78b6eea344533f895f8610aa",
      "uniqueId": "HIS-2BD48C",
      "status": 0,
      "coin": 50,
      "amount": 0.5,
      "paymentGateway": "PayPal",
      "paymentDetails": {"Account Number": "user123@paypal.com"},
      "reason": "",
      "requestDate": "8/22/2025, 9:45:10 AM",
      "acceptOrDeclineDate": "",
      "createdAt": "2025-08-22T04:15:10.220Z",
      "updatedAt": "2025-08-22T04:15:10.220Z"
    },
    {
      "_id": "89c92de266733f895f8612d3",
      "listenerId": "89c7ffb344533f895f8611bb",
      "uniqueId": "HIS-3CE59D",
      "status": 2,
      "coin": 100,
      "amount": 1.0,
      "paymentGateway": "UPI",
      "paymentDetails": {"Account Number": "user@upi"},
      "reason": "Invalid UPI ID",
      "requestDate": "8/22/2025, 11:22:37 AM",
      "acceptOrDeclineDate": "8/22/2025, 1:10:00 PM",
      "createdAt": "2025-08-22T05:52:37.440Z",
      "updatedAt": "2025-08-22T07:10:00.000Z"
    },
    {
      "_id": "90d03ef377833f895f8613e4",
      "listenerId": "90d011c344533f895f8612cc",
      "uniqueId": "HIS-4DF6AE",
      "status": 1,
      "coin": 75,
      "amount": 0.75,
      "paymentGateway": "Bank Transfer",
      "paymentDetails": {"Account Number": "1234567890"},
      "reason": "",
      "requestDate": "8/22/2025, 2:05:49 PM",
      "acceptOrDeclineDate": "8/22/2025, 4:00:15 PM",
      "createdAt": "2025-08-22T08:35:49.650Z",
      "updatedAt": "2025-08-22T10:00:15.000Z"
    },
    {
      "_id": "91e14ff488933f895f8614f5",
      "listenerId": "91e122d344533f895f8613dd",
      "uniqueId": "HIS-5EG7BF",
      "status": 0,
      "coin": 30,
      "amount": 0.3,
      "paymentGateway": "Payoneer",
      "paymentDetails": {"Account Number": "payoneer_user_88"},
      "reason": "",
      "requestDate": "8/22/2025, 3:18:28 PM",
      "acceptOrDeclineDate": "",
      "createdAt": "2025-08-22T09:48:28.870Z",
      "updatedAt": "2025-08-22T09:48:28.870Z"
    },
    {
      "_id": "92f2600599933f895f861607",
      "listenerId": "92f244e344533f895f8615ee",
      "uniqueId": "HIS-6FH8CG",
      "status": 1,
      "coin": 120,
      "amount": 1.2,
      "paymentGateway": "Bank Transfer",
      "paymentDetails": {"Account Number": "9988776655"},
      "reason": "",
      "requestDate": "8/22/2025, 5:12:00 PM",
      "acceptOrDeclineDate": "8/22/2025, 7:00:00 PM",
      "createdAt": "2025-08-22T11:42:00.100Z",
      "updatedAt": "2025-08-22T13:00:00.000Z"
    },
    {
      "_id": "93g37116aaa33f895f861718",
      "listenerId": "93g355f344533f895f8616ff",
      "uniqueId": "HIS-7GI9DH",
      "status": 0,
      "coin": 40,
      "amount": 0.4,
      "paymentGateway": "PayPal",
      "paymentDetails": {"Account Number": "demo_user@paypal.com"},
      "reason": "",
      "requestDate": "8/22/2025, 6:25:15 PM",
      "acceptOrDeclineDate": "",
      "createdAt": "2025-08-22T12:55:15.250Z",
      "updatedAt": "2025-08-22T12:55:15.250Z"
    },
    {
      "_id": "94h48227bbb33f895f861829",
      "listenerId": "94h466g344533f895f861810",
      "uniqueId": "HIS-8HJ0EI",
      "status": 2,
      "coin": 200,
      "amount": 2.0,
      "paymentGateway": "UPI",
      "paymentDetails": {"Account Number": "wrongupi@upi"},
      "reason": "UPI not linked to account",
      "requestDate": "8/22/2025, 7:40:35 PM",
      "acceptOrDeclineDate": "8/22/2025, 8:10:00 PM",
      "createdAt": "2025-08-22T14:10:35.330Z",
      "updatedAt": "2025-08-22T14:40:00.000Z"
    },
  ];
}
