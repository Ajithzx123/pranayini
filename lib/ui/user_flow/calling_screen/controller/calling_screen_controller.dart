import 'dart:developer';

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:talk_in/ui/user_flow/calling_screen/api/calling_history_api.dart';
import 'package:talk_in/ui/user_flow/calling_screen/model/calling_history_response_model.dart';
import 'package:talk_in/utils/constant.dart';

class CallingScreenController extends GetxController {
  bool isLoading = false;
  bool isPaginationLoading = false;
  bool isBackProfile = false;
  CallingHistoryModel? callingHistoryResponseModel;
  List<CallHistory> callingHistory = [];
  ScrollController scrollController = ScrollController();

  @override
  void onInit() {
    init();
    super.onInit();
  }

  init() async {
    scrollController.addListener(onTopListenersPagination);

    CallingHistoryApi.startPagination = 0;
    await getCallingHistory();
  }

  /// get user call history
  getCallingHistory() async {
    isLoading = true;
    update([Constant.idCallingHistory]);

    callingHistoryResponseModel = await CallingHistoryApi.callApi(endDate: "All", startDate: "All");
    callingHistory.addAll(callingHistoryResponseModel?.data ?? []);

    log(" ::::: $callingHistory");
    log("callingHistory.addAll11111 :: ${callingHistory.length}");

    isLoading = false;
    update([Constant.idCallingHistory]);
  }

  onRefresh() async {
    CallingHistoryApi.startPagination = 0;
    callingHistory.clear();
    await getCallingHistory();
  }

  Future<void> onTopListenersPagination() async {
    if (scrollController.position.pixels == scrollController.position.maxScrollExtent) {
      isPaginationLoading = true;
      update([Constant.idPaginationListener]);

      callingHistoryResponseModel = await CallingHistoryApi.callApi(endDate: "All", startDate: "All");
      callingHistory.addAll(callingHistoryResponseModel?.data ?? []);

      log("callingHistory.addAll :: ${callingHistory.length}");

      isPaginationLoading = false;
      update([Constant.idPaginationListener, Constant.idCallingHistory]);
    }
  }

  /// =================== DEMO DATA REMOVE ===================

  List<Map<String, dynamic>> demoCallingHistory1 = [
    {
      "_id": "68a6e15a44533f895f8607ba",
      "userId": "68a5761d44533f895f85f822",
      "duration": "00:03:12",
      "date": "8/20/2025, 2:05:12 PM",
      "createdAt": "2025-08-20T08:35:12.000Z",
      "callStatusText": "Outgoing Call",
      "fullName": "Michael Chen",
      "profilePic": "https://images.pexels.com/photos/2379005/pexels-photo-2379005.jpeg?auto=compress&cs=tinysrgb&w=600",
      "isOnline": false,
      "coin": 10
    },
    {
      "_id": "68a587a244533f895f860002",
      "userId": "68a5761d44533f895f85f822",
      "duration": "00:00:35",
      "date": "8/20/2025, 1:57:17 PM",
      "createdAt": "2025-08-20T08:27:17.000Z",
      "callStatusText": "Incoming Call",
      "fullName": "Emily Johnson",
      "profilePic": "https://images.pexels.com/photos/1758144/pexels-photo-1758144.jpeg?auto=compress&cs=tinysrgb&w=600",
      "isOnline": false,
      "coin": 0
    },
    {
      "_id": "68a5879a44533f895f860003",
      "userId": "68a5761d44533f895f85f822",
      "duration": "00:12:04",
      "date": "8/20/2025, 1:10:03 PM",
      "createdAt": "2025-08-20T07:40:03.000Z",
      "callStatusText": "Outgoing Call",
      "fullName": "Priya Singh",
      "profilePic": "https://images.pexels.com/photos/415829/pexels-photo-415829.jpeg?auto=compress&cs=tinysrgb&w=600",
      "isOnline": true,
      "coin": 24
    },
    {
      "_id": "68a5879344533f895f860004",
      "userId": "68a5761d44533f895f85f822",
      "duration": "00:00:00",
      "date": "8/20/2025, 12:45:33 PM",
      "createdAt": "2025-08-20T07:15:33.000Z",
      "callStatusText": "Missed Call",
      "fullName": "Liam Wilson",
      "profilePic": "https://images.pexels.com/photos/614810/pexels-photo-614810.jpeg?auto=compress&cs=tinysrgb&w=600",
      "isOnline": false,
      "coin": 0
    },
    {
      "_id": "68a5878c44533f895f860005",
      "userId": "68a5761d44533f895f85f822",
      "duration": "00:07:11",
      "date": "8/20/2025, 12:02:09 PM",
      "createdAt": "2025-08-20T06:32:09.000Z",
      "callStatusText": "Incoming Call",
      "fullName": "Sofia Martinez",
      "profilePic": "https://images.pexels.com/photos/774909/pexels-photo-774909.jpeg?auto=compress&cs=tinysrgb&w=600",
      "isOnline": true,
      "coin": 15
    },
    {
      "_id": "68a5878444533f895f860006",
      "userId": "68a5761d44533f895f85f822",
      "duration": "00:00:00",
      "date": "8/20/2025, 11:48:45 AM",
      "createdAt": "2025-08-20T06:18:45.000Z",
      "callStatusText": "Declined Call",
      "fullName": "Arjun Mehta",
      "profilePic": "https://images.pexels.com/photos/91227/pexels-photo-91227.jpeg?auto=compress&cs=tinysrgb&w=600",
      "isOnline": false,
      "coin": 3
    },
    {
      "_id": "68a5877d44533f895f860007",
      "userId": "68a5761d44533f895f85f822",
      "duration": "00:04:52",
      "date": "8/20/2025, 10:30:00 AM",
      "createdAt": "2025-08-20T05:00:00.000Z",
      "callStatusText": "Outgoing Call",
      "fullName": "Olivia Brown",
      "profilePic": "https://images.pexels.com/photos/415829/pexels-photo-415829.jpeg?auto=compress&cs=tinysrgb&w=600",
      "isOnline": true,
      "coin": 8
    },
    {
      "_id": "68a5877544533f895f860008",
      "userId": "68a5761d44533f895f85f822",
      "duration": "00:02:01",
      "date": "8/20/2025, 9:55:28 AM",
      "createdAt": "2025-08-20T04:25:28.000Z",
      "callStatusText": "Incoming Call",
      "fullName": "Noah Anderson",
      "profilePic": "https://images.pexels.com/photos/614810/pexels-photo-614810.jpeg?auto=compress&cs=tinysrgb&w=600",
      "isOnline": false,
      "coin": 5
    },
    {
      "_id": "68a5876e44533f895f860009",
      "userId": "68a5761d44533f895f85f822",
      "duration": "00:00:00",
      "date": "8/20/2025, 9:12:11 AM",
      "createdAt": "2025-08-20T03:42:11.000Z",
      "callStatusText": "Missed Call",
      "fullName": "Ava Patel",
      "profilePic": "https://images.pexels.com/photos/415829/pexels-photo-415829.jpeg?auto=compress&cs=tinysrgb&w=600",
      "isOnline": false,
      "coin": 0
    },
    {
      "_id": "68a5876744533f895f86000a",
      "userId": "68a5761d44533f895f85f822",
      "duration": "00:15:20",
      "date": "8/20/2025, 8:03:59 AM",
      "createdAt": "2025-08-20T02:33:59.000Z",
      "callStatusText": "Outgoing Call",
      "fullName": "Daniel Kim",
      "profilePic": "https://images.pexels.com/photos/428339/pexels-photo-428339.jpeg?auto=compress&cs=tinysrgb&w=600",
      "isOnline": true,
      "coin": 30
    },
    {
      "_id": "68a5876044533f895f86000b",
      "userId": "68a5761d44533f895f85f822",
      "duration": "00:00:45",
      "date": "8/20/2025, 7:40:20 AM",
      "createdAt": "2025-08-20T02:10:20.000Z",
      "callStatusText": "Incoming Call",
      "fullName": "Isabella Rossi",
      "profilePic": "https://images.pexels.com/photos/733872/pexels-photo-733872.jpeg?auto=compress&cs=tinysrgb&w=600",
      "isOnline": true,
      "coin": 12
    },
    {
      "_id": "68a5875844533f895f86000c",
      "userId": "68a5761d44533f895f85f822",
      "duration": "00:05:33",
      "date": "8/20/2025, 6:15:42 AM",
      "createdAt": "2025-08-20T00:45:42.000Z",
      "callStatusText": "Incoming Call",
      "fullName": "Lucas Nguyen",
      "profilePic": "https://images.pexels.com/photos/2381069/pexels-photo-2381069.jpeg?auto=compress&cs=tinysrgb&w=600",
      "isOnline": false,
      "coin": 20
    }
  ];

  // {
  //   "_id": "68a6e15a44533f895f8607ba",
  //   "userId": "68a5761d44533f895f85f822",
  //   "duration": "00:03:12",
  //   "date": "8/20/2025, 2:05:12 PM",
  //   "createdAt": "2025-08-20T08:35:12.000Z",
  //   "callStatusText": "Outgoing Call",
  //   "fullName": "Michael Chen",
  //   "profilePic": "https://images.pexels.com/photos/2379005/pexels-photo-2379005.jpeg?auto=compress&cs=tinysrgb&w=600",
  //   "isOnline": false,
  //   "coin": 10
  // },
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
