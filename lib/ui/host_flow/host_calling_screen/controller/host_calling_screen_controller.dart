import 'dart:developer';

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:talk_in/ui/host_flow/host_calling_screen/api/host_calling_history_api.dart';
import 'package:talk_in/ui/host_flow/host_calling_screen/model/host_calling_history_model.dart';
import 'package:talk_in/utils/constant.dart';
import 'package:talk_in/utils/database.dart';

class HostCallingScreenController extends GetxController {
  bool isLoading = false;
  bool isPaginationLoading = false;
  HostCallingHistoryModel? hostCallingHistoryModel;
  List<HostCallHistory> callingHistory = [];
  ScrollController scrollController = ScrollController();

  @override
  void onInit() {
    init();
    super.onInit();
  }

  init() async {
    scrollController.addListener(onTopListenersPagination);

    HostCallingHistoryApi.startPagination = 0;
    await getCallingHistory();
  }

  /// get listener call history
  getCallingHistory() async {
    isLoading = true;
    update([Constant.idCallingHistory]);

    hostCallingHistoryModel =
        await HostCallingHistoryApi.callApi(endDate: "All", startDate: "All", listenerId: Database.fetchListenerProfileModel?.data?.id ?? '');
    callingHistory.addAll(hostCallingHistoryModel?.data ?? []);

    log("callingHistory.length ::::::  ${callingHistory.length}");

    log(" ::::: $callingHistory");
    log(" ::::: ${hostCallingHistoryModel?.data?.length}");

    isLoading = false;
    update([Constant.idCallingHistory]);
  }

  /// listener call history refresh
  onRefresh() async {
    HostCallingHistoryApi.startPagination = 0;
    callingHistory.clear();
    await getCallingHistory();
  }

  /// pagination
  Future<void> onTopListenersPagination() async {
    if (scrollController.position.pixels == scrollController.position.maxScrollExtent) {
      isPaginationLoading = true;
      update([Constant.idPaginationListener]);

      hostCallingHistoryModel =
          await HostCallingHistoryApi.callApi(endDate: "All", startDate: "All", listenerId: Database.fetchListenerProfileModel?.data?.id ?? '');
      callingHistory.addAll(hostCallingHistoryModel?.data ?? []);

      log("callingHistory.addAll :: ${callingHistory.length}");

      isPaginationLoading = false;
      update([Constant.idPaginationListener, Constant.idCallingHistory]);
    }
  }

  /// =================== DEMO DATA REMOVE ===================

  List<Map<String, dynamic>> demoCallingHistory = [
    {
      "_id": "687e38543960b6e6ac69a7f4",
      "name": "Olivia Thompson",
      "age": 25,
      "talkTopics": ["Family issues", "Workplace Stress"],
      "language": ["English", "French"],
      "profilePic": "storage/1753102419584.png",
      "uniqueId": "33500887",
      "ratePrivateVideoCall": 20,
      "ratePrivateAudioCall": 10,
      "rateRandomVideoCall": 40,
      "rateRandomAudioCall": 20,
      "video": ["storage/1753102419544.mp4", "storage/1753102419788.mp4"],
      "audio": "storage/1753102419984.mp3",
      "rating": 5,
      "callCount": 20,
      "experience": "5",
      "isAvailableForPrivateAudioCall": false,
      "isAvailableForPrivateVideoCall": false,
      "isAvailableForRandomAudioCall": false,
      "isAvailableForRandomVideoCall": false,
      "isAvailableForChat": false,
      "isFake": true,
      "isOnline": false,
      "statusLabel": "Offline",
      "callStatusText": "Outgoing Call",
      "date": "8/20/2025, 2:05:12 PM",
      "coin": 80
    },
    {
      "_id": "687e38ef3960b6e6ac69a7f9",
      "name": "Yasmin El-Farouk",
      "age": 30,
      "talkTopics": ["Mental Health"],
      "language": ["Arabic", "English"],
      "profilePic": "storage/1753102574459.png",
      "uniqueId": "36715452",
      "ratePrivateVideoCall": 20,
      "ratePrivateAudioCall": 10,
      "rateRandomVideoCall": 40,
      "rateRandomAudioCall": 20,
      "video": ["storage/1753102574456.mp4", "storage/1753102574690.mp4"],
      "audio": "storage/1753102574939.mp3",
      "rating": 5,
      "callCount": 42,
      "experience": "2",
      "isAvailableForPrivateAudioCall": false,
      "isAvailableForPrivateVideoCall": false,
      "isAvailableForRandomAudioCall": false,
      "isAvailableForRandomVideoCall": false,
      "isAvailableForChat": false,
      "isFake": true,
      "isOnline": false,
      "statusLabel": "Available",
      "callStatusText": "Missed Call",
      "date": "8/20/2025, 1:55:40 PM",
      "coin": 10
    },
    {
      "_id": "687e39903960b6e6ac69a7fe",
      "name": "Emily Watson",
      "age": 36,
      "talkTopics": ["Loneliness"],
      "language": ["English"],
      "profilePic": "storage/1755922625288.png",
      "uniqueId": "03694626",
      "ratePrivateVideoCall": 20,
      "ratePrivateAudioCall": 10,
      "rateRandomVideoCall": 40,
      "rateRandomAudioCall": 20,
      "video": ["storage/1753102735625.mp4", "storage/1753102735918.mp4"],
      "audio": "storage/1753102736207.mp3",
      "rating": 5,
      "callCount": 45,
      "experience": "5",
      "isAvailableForPrivateAudioCall": false,
      "isAvailableForPrivateVideoCall": false,
      "isAvailableForRandomAudioCall": false,
      "isAvailableForRandomVideoCall": false,
      "isAvailableForChat": false,
      "isFake": true,
      "isOnline": false,
      "statusLabel": "Offline",
      "callStatusText": "Outgoing Call",
      "date": "8/20/2025, 1:40:05 PM",
      "coin": 0
    },
    {
      "_id": "687e36f53960b6e6ac69a7ea",
      "name": "Chloe Dubois",
      "age": 20,
      "talkTopics": ["Workplace Stress"],
      "language": ["French", "Bengali"],
      "profilePic": "storage/1753103037738.png",
      "uniqueId": "04534430",
      "ratePrivateVideoCall": 20,
      "ratePrivateAudioCall": 10,
      "rateRandomVideoCall": 40,
      "rateRandomAudioCall": 20,
      "video": ["storage/1753102067818.mp4", "storage/1753102068453.mp4"],
      "audio": "storage/1753102069055.mp3",
      "rating": 3,
      "callCount": 21,
      "experience": "3",
      "isAvailableForPrivateAudioCall": false,
      "isAvailableForPrivateVideoCall": false,
      "isAvailableForRandomAudioCall": false,
      "isAvailableForRandomVideoCall": false,
      "isAvailableForChat": false,
      "isFake": true,
      "isOnline": false,
      "statusLabel": "Available",
      "callStatusText": "Missed Call",
      "date": "8/20/2025, 1:25:18 PM",
      "coin": 10
    },
    {
      "_id": "687e37a33960b6e6ac69a7ef",
      "name": "Hana Kim",
      "age": 30,
      "talkTopics": ["Health Issues"],
      "language": ["Korean", "English"],
      "profilePic": "storage/1753103064740.png",
      "uniqueId": "88398594",
      "ratePrivateVideoCall": 20,
      "ratePrivateAudioCall": 10,
      "rateRandomVideoCall": 40,
      "rateRandomAudioCall": 20,
      "video": ["storage/1753102241453.mp4", "storage/1753102242109.mp4"],
      "audio": "storage/1753102242371.mp3",
      "rating": 3,
      "callCount": 7,
      "experience": "2",
      "isAvailableForPrivateAudioCall": false,
      "isAvailableForPrivateVideoCall": false,
      "isAvailableForRandomAudioCall": false,
      "isAvailableForRandomVideoCall": false,
      "isAvailableForChat": false,
      "isFake": true,
      "isOnline": false,
      "statusLabel": "Offline",
      "callStatusText": "Outgoing Call",
      "date": "8/20/2025, 1:10:42 PM",
      "coin": 0
    },
    {
      "_id": "687e35743960b6e6ac69a7e0",
      "name": "Aanya Sharma",
      "age": 25,
      "talkTopics": ["Loneliness", "Workplace Stress"],
      "language": ["English", "Hindi"],
      "profilePic": "storage/1753102955995.jpeg",
      "uniqueId": "26942685",
      "ratePrivateVideoCall": 20,
      "ratePrivateAudioCall": 10,
      "rateRandomVideoCall": 40,
      "rateRandomAudioCall": 20,
      "video": ["storage/1753101683428.mp4"],
      "audio": "storage/1753432587927.mp3",
      "rating": 2,
      "callCount": 41,
      "experience": "2",
      "isAvailableForPrivateAudioCall": false,
      "isAvailableForPrivateVideoCall": false,
      "isAvailableForRandomAudioCall": false,
      "isAvailableForRandomVideoCall": false,
      "isAvailableForChat": false,
      "isFake": true,
      "isOnline": false,
      "statusLabel": "On Call",
      "callStatusText": "Incoming Call",
      "date": "8/20/2025, 12:55:01 PM",
      "coin": 40
    },
    {
      "_id": "687e3c193960b6e6ac69a853",
      "name": "Isabella Rossi",
      "age": 25,
      "talkTopics": ["Health Issues"],
      "language": ["English"],
      "profilePic": "storage/1753103384284.png",
      "uniqueId": "52302826",
      "ratePrivateVideoCall": 20,
      "ratePrivateAudioCall": 10,
      "rateRandomVideoCall": 40,
      "rateRandomAudioCall": 20,
      "video": ["storage/1753103384299.mp4", "storage/1753103384602.mp4"],
      "audio": "storage/1753103384819.mp3",
      "rating": 2,
      "callCount": 17,
      "experience": "2",
      "isAvailableForPrivateAudioCall": false,
      "isAvailableForPrivateVideoCall": false,
      "isAvailableForRandomAudioCall": false,
      "isAvailableForRandomVideoCall": false,
      "isAvailableForChat": false,
      "isFake": true,
      "isOnline": false,
      "statusLabel": "Available",
      "callStatusText": "Outgoing Call",
      "date": "8/20/2025, 12:40:44 PM",
      "coin": 50
    },
    {
      "_id": "687e365f3960b6e6ac69a7e5",
      "name": "Sofia Martinez",
      "age": 23,
      "talkTopics": ["Financial Problems"],
      "language": ["Spanish; Castilian"],
      "profilePic": "storage/1753102928754.jpeg",
      "uniqueId": "79784967",
      "ratePrivateVideoCall": 20,
      "ratePrivateAudioCall": 10,
      "rateRandomVideoCall": 40,
      "rateRandomAudioCall": 20,
      "video": ["storage/1753101918176.mp4"],
      "audio": "storage/1753101918320.mp3",
      "rating": 1,
      "callCount": 16,
      "experience": "4",
      "isAvailableForPrivateAudioCall": false,
      "isAvailableForPrivateVideoCall": false,
      "isAvailableForRandomAudioCall": false,
      "isAvailableForRandomVideoCall": false,
      "isAvailableForChat": false,
      "isFake": true,
      "isOnline": false,
      "statusLabel": "Available",
      "callStatusText": "Incoming Call",
      "date": "8/20/2025, 12:25:29 PM",
      "coin": 24
    }
  ];
}
