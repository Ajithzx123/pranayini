import 'dart:developer';

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:talk_in/ui/host_flow/host_chat_screen/api/listener_chat_list_api.dart';
import 'package:talk_in/ui/host_flow/host_chat_screen/model/listener_chat_list_model.dart';
import 'package:talk_in/utils/constant.dart';
import 'package:talk_in/utils/database.dart';

class HostChatScreenController extends GetxController {
  ListenerChatListModel? listenerChatListModel;
  bool isLoading = false;
  List<ListenerChatList> listenerChatList = [];
  ScrollController scrollController = ScrollController();
  bool isPaginationLoading = false;

  @override
  void onInit() {
    init();
    super.onInit();
  }

  init() async {
    log("Enter host chat screen Controller");
    scrollController.addListener(onTopListenersPagination);
    ListenerChatListApi.startPagination = 0;

    await getListenerChatList();
  }

  void clearChatList() {
    listenerChatList.clear();
    update([Constant.idChatList]);
  }

  /// listener chat list
  Future<void> getListenerChatList() async {
    isLoading = true;
    update([Constant.idChatList]);

    listenerChatListModel = await ListenerChatListApi.callApi(
      listenerId: Database.fetchListenerProfileModel?.data?.id ?? '',
    );
    listenerChatList.addAll(listenerChatListModel?.chatList ?? []);

    isLoading = false;
    update([Constant.idChatList]);
  }

  /// pagination
  Future<void> onTopListenersPagination() async {
    if (scrollController.position.pixels == scrollController.position.maxScrollExtent) {
      isPaginationLoading = true;
      update([Constant.idPaginationListener]);

      await getListenerChatList();

      isPaginationLoading = false;
      update([Constant.idPaginationListener]);
    }
  }

  /// refresh data
  Future<void> onRefresh() async {
    ListenerChatListApi.startPagination = 0;
    listenerChatList.clear();
    await getListenerChatList();
  }

  /// =================== DEMO DATA REMOVE ===================

  List<Map<String, dynamic>> demoChatList = [
    {
      "_id": "68a58a1144533f895f860101",
      "userId": "68a5761d44533f895f85f822",
      "nickName": "",
      "fullName": "Emily Johnson",
      "profilePic": "https://images.pexels.com/photos/220453/pexels-photo-220453.jpeg?auto=compress&cs=tinysrgb&w=600",
      "isOnline": false,
      "chatTopicId": "68a58a1144533f895f86a201",
      "senderId": "68a5761d44533f895f85f822",
      "message": "📞 Audio Call",
      "messageType": 4,
      "lastChatMessageTime": "2025-08-20T08:27:24.747Z",
      "unreadCount": 0,
      "time": "Today"
    },
    {
      "_id": "68a58a0b44533f895f860102",
      "userId": "68a5761d44533f895f85f822",
      "nickName": "Mike",
      "fullName": "Michael Chen",
      "profilePic": "https://images.pexels.com/photos/614810/pexels-photo-614810.jpeg?auto=compress&cs=tinysrgb&w=600",
      "isOnline": true,
      "chatTopicId": "68a58a0b44533f895f86a202",
      "senderId": "68a5761d44533f895f85f822",
      "message": "On my way 🚗",
      "messageType": 1,
      "lastChatMessageTime": "2025-08-20T08:20:10.000Z",
      "unreadCount": 2,
      "time": "Today"
    },
    {
      "_id": "68a58a0544533f895f860103",
      "userId": "68a5761d44533f895f85f822",
      "nickName": "Pri",
      "fullName": "Priya Singh",
      "profilePic": "https://images.pexels.com/photos/1130626/pexels-photo-1130626.jpeg?auto=compress&cs=tinysrgb&w=600",
      "isOnline": true,
      "chatTopicId": "68a58a0544533f895f86a203",
      "senderId": "68a5761d44533f895f85f822",
      "message": "📎 Sent a file",
      "messageType": 7,
      "lastChatMessageTime": "2025-08-20T08:12:02.000Z",
      "unreadCount": 1,
      "time": "Today"
    },
    {
      "_id": "68a589fe44533f895f860104",
      "userId": "68a5761d44533f895f85f822",
      "nickName": "Liam",
      "fullName": "Liam Wilson",
      "profilePic": "https://images.pexels.com/photos/2379004/pexels-photo-2379004.jpeg?auto=compress&cs=tinysrgb&w=600",
      "isOnline": false,
      "chatTopicId": "68a589fe44533f895f86a204",
      "senderId": "68a5761d44533f895f85f822",
      "message": "👍",
      "messageType": 1,
      "lastChatMessageTime": "2025-08-20T07:58:45.000Z",
      "unreadCount": 0,
      "time": "Today"
    },
    {
      "_id": "68a589f844533f895f860105",
      "userId": "68a5761d44533f895f85f822",
      "nickName": "Sofia",
      "fullName": "Sofia Martinez",
      "profilePic": "https://images.pexels.com/photos/774909/pexels-photo-774909.jpeg?auto=compress&cs=tinysrgb&w=600",
      "isOnline": true,
      "chatTopicId": "68a589f844533f895f86a205",
      "senderId": "68a5761d44533f895f85f822",
      "message": "🎙️ Voice note (0:23)",
      "messageType": 6,
      "lastChatMessageTime": "2025-08-20T07:40:13.000Z",
      "unreadCount": 3,
      "time": "Today"
    },
    {
      "_id": "68a589f244533f895f860106",
      "userId": "68a5761d44533f895f85f822",
      "nickName": "",
      "fullName": "Arjun Mehta",
      "profilePic": "https://images.pexels.com/photos/91227/pexels-photo-91227.jpeg?auto=compress&cs=tinysrgb&w=600",
      "isOnline": false,
      "chatTopicId": "68a589f244533f895f86a206",
      "senderId": "68a5761d44533f895f85f822",
      "message": "📞 Missed voice call",
      "messageType": 5,
      "lastChatMessageTime": "2025-08-20T07:22:30.000Z",
      "unreadCount": 1,
      "time": "Today"
    },
    {
      "_id": "68a589ec44533f895f860107",
      "userId": "68a5761d44533f895f85f822",
      "nickName": "Liv",
      "fullName": "Olivia Brown",
      "profilePic": "https://images.pexels.com/photos/415829/pexels-photo-415829.jpeg?auto=compress&cs=tinysrgb&w=600",
      "isOnline": true,
      "chatTopicId": "68a589ec44533f895f86a207",
      "senderId": "68a5761d44533f895f85f822",
      "message": "Can we move the meeting to 3?",
      "messageType": 1,
      "lastChatMessageTime": "2025-08-20T07:05:00.000Z",
      "unreadCount": 0,
      "time": "Today"
    },
    {
      "_id": "68a589e644533f895f860108",
      "userId": "68a5761d44533f895f85f822",
      "nickName": "",
      "fullName": "Noah Anderson",
      "profilePic": "https://images.pexels.com/photos/614810/pexels-photo-614810.jpeg?auto=compress&cs=tinysrgb&w=600",
      "isOnline": false,
      "chatTopicId": "68a589e644533f895f86a208",
      "senderId": "68a5761d44533f895f85f822",
      "message": "📸 Photo",
      "messageType": 2,
      "lastChatMessageTime": "2025-08-20T06:59:18.000Z",
      "unreadCount": 4,
      "time": "Today"
    },
    {
      "_id": "68a589df44533f895f860109",
      "userId": "68a5761d44533f895f85f822",
      "nickName": "Ava",
      "fullName": "Ava Patel",
      "profilePic": "https://images.pexels.com/photos/428364/pexels-photo-428364.jpeg?auto=compress&cs=tinysrgb&w=600",
      "isOnline": false,
      "chatTopicId": "68a589df44533f895f86a209",
      "senderId": "68a5761d44533f895f85f822",
      "message": "See you soon!",
      "messageType": 1,
      "lastChatMessageTime": "2025-08-20T06:40:11.000Z",
      "unreadCount": 0,
      "time": "Today"
    },
    {
      "_id": "68a589d944533f895f86010a",
      "userId": "68a5761d44533f895f85f822",
      "nickName": "DK",
      "fullName": "Daniel Kim",
      "profilePic": "https://images.pexels.com/photos/428339/pexels-photo-428339.jpeg?auto=compress&cs=tinysrgb&w=600",
      "isOnline": true,
      "chatTopicId": "68a589d944533f895f86a20a",
      "senderId": "68a5761d44533f895f85f822",
      "message": "Meet link: https://meet.example.com/xyz",
      "messageType": 1,
      "lastChatMessageTime": "2025-08-20T06:15:59.000Z",
      "unreadCount": 2,
      "time": "Today"
    },
    {
      "_id": "68a589d244533f895f86010b",
      "userId": "68a5761d44533f895f85f822",
      "nickName": "Isa",
      "fullName": "Isabella Rossi",
      "profilePic": "https://images.pexels.com/photos/733872/pexels-photo-733872.jpeg?auto=compress&cs=tinysrgb&w=600",
      "isOnline": true,
      "chatTopicId": "68a589d244533f895f86a20b",
      "senderId": "68a5761d44533f895f85f822",
      "message": "🎥 Video Call started",
      "messageType": 4,
      "lastChatMessageTime": "2025-08-20T06:02:20.000Z",
      "unreadCount": 0,
      "time": "Today"
    },
    {
      "_id": "68a589cc44533f895f86010c",
      "userId": "68a5761d44533f895f85f822",
      "nickName": "Lucas",
      "fullName": "Lucas Nguyen",
      "profilePic": "https://images.pexels.com/photos/1043474/pexels-photo-1043474.jpeg?auto=compress&cs=tinysrgb&w=600",
      "isOnline": false,
      "chatTopicId": "68a589cc44533f895f86a20c",
      "senderId": "68a5761d44533f895f85f822",
      "message": "Got the docs—thanks!",
      "messageType": 1,
      "lastChatMessageTime": "2025-08-20T05:50:42.000Z",
      "unreadCount": 5,
      "time": "Today"
    }
  ];
}
