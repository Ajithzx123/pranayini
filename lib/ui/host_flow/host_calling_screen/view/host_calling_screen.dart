import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:talk_in/custom/bottom_sheet/talk_now_button_bottom_sheet.dart';
import 'package:talk_in/custom/dialog/exit_app_dialog.dart';
import 'package:talk_in/routes/app_routes.dart';
import 'package:talk_in/ui/demo_data/demo_personal_chat/demo_personal_chat_screen.dart';
import 'package:talk_in/ui/host_flow/host_calling_screen/controller/host_calling_screen_controller.dart';
import 'package:talk_in/ui/host_flow/host_calling_screen/widget/host_calling_screen_widget.dart';
import 'package:talk_in/ui/user_flow/calling_screen/shimmer/calling_history_shimmer.dart';
import 'package:talk_in/utils/app_asset.dart';
import 'package:talk_in/utils/app_color.dart';
import 'package:talk_in/utils/constant.dart';
import 'package:talk_in/utils/database.dart';

class HostCallingScreen extends StatelessWidget {
  const HostCallingScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        Get.dialog(
          barrierColor: AppColors.black.withValues(alpha: 0.8),
          Dialog(
            backgroundColor: AppColors.transparent,
            shadowColor: Colors.transparent,
            surfaceTintColor: Colors.transparent,
            elevation: 0,
            child: const ExitAppDialog(),
          ),
        );
        if (didPop) {
          return;
        }
      },
      child: Scaffold(
        backgroundColor: AppColors.white,
        appBar: AppBar(
          automaticallyImplyLeading: false,
          flexibleSpace: const HostCallingScreenAppBar(),
        ),
        body: GetBuilder<HostCallingScreenController>(
          id: Constant.idCallingHistory,
          builder: (controller) {
            return controller.isLoading
                ? CallingHistoryShimmer().paddingSymmetric(horizontal: 14, vertical: 12)
                : controller.callingHistory.isEmpty
                    // ? Center(
                    //     child: Image.asset(
                    //       AppAsset.noHistoryFound,
                    //       height: 300,
                    //     ).paddingAll(90),
                    //   )

                    /// =================== DEMO DATA REMOVE ===================

                    ? ListView.builder(
                        itemCount: controller.demoCallingHistory.length,
                        // padding: const EdgeInsets.only(top: 12),
                        shrinkWrap: true,
                        physics: AlwaysScrollableScrollPhysics(), // Important!
                        itemBuilder: (context, index) {
                          return HostCallingScreenItem(
                            onTalkNowTap: () {
                              Get.bottomSheet(
                                TalkNowButtonBottomSheet(
                                  chatOnTap: () {
                                    // Get.toNamed(
                                    //   AppRoutes.personalChatScreen,
                                    //   arguments: [
                                    //     controller.demoCallingHistory[index]['_id'],
                                    //     controller.demoCallingHistory[index]['name'],
                                    //     controller.demoCallingHistory[index]['statusLabel'],
                                    //     controller.demoCallingHistory[index]['image'],
                                    //     controller.demoCallingHistory[index]['ratePrivateAudioCall'],
                                    //     controller.demoCallingHistory[index]['ratePrivateVideoCall'],
                                    //     controller.demoCallingHistory[index]['isFake'],
                                    //     controller.demoCallingHistory[index]['video'],
                                    //     controller.demoCallingHistory[index]['isAvailableForPrivateVideoCall'],
                                    //     controller.demoCallingHistory[index]['isAvailableForPrivateAudioCall'],
                                    //   ],
                                    // );
                                    Get.to(DemoPersonalChatScreen())?.then(
                                      (value) {
                                        Get.back();
                                      },
                                    );
                                  },
                                  availableForPrivateAudioCall: controller.demoCallingHistory[index]['isAvailableForPrivateAudioCall'] ?? false,
                                  availableForPrivateVideoCall: controller.demoCallingHistory[index]['isAvailableForPrivateVideoCall'] ?? false,
                                  fakeVideo: controller.demoCallingHistory[index]['video'] ?? [],
                                  fakeAudio: controller.demoCallingHistory[index]['audio'] ?? "",
                                  isFake: controller.demoCallingHistory[index]['isFake'] ?? false,
                                  videoCallRatePrivate: controller.demoCallingHistory[index]['ratePrivateVideoCall'].toString() ?? '',
                                  audioCallRatePrivate: controller.demoCallingHistory[index]['ratePrivateAudioCall'].toString() ?? '',
                                  callerId: Database.fetchLoginUserProfileModel?.user?.isListener == false
                                      ? Database.fetchLoginUserProfileModel?.user?.id ?? ''
                                      : Database.fetchLoginUserProfileModel?.user?.listenerId ?? '',
                                  receiverId: controller.demoCallingHistory[index]['_id'] ?? '',
                                  receiverName: controller.demoCallingHistory[index]['name'] ?? '',
                                  receiverImage: controller.demoCallingHistory[index]['profilePic'] ?? '',
                                  callerName: Database.fetchLoginUserProfileModel?.user?.fullName ?? '',
                                  callerImage: Database.fetchLoginUserProfileModel?.user?.profilePic ?? '',
                                  // callType: "video",
                                  callerRole: Database.fetchLoginUserProfileModel?.user?.isListener == false ? 'user' : 'listener',
                                  receiverRole: Database.fetchLoginUserProfileModel?.user?.isListener == false ? 'listener' : 'user',
                                ),
                                isScrollControlled: true,
                                backgroundColor: Colors.transparent,
                              );
                            },
                            controller: controller,
                            time: controller.demoCallingHistory[index]['date'],
                            callStatusText: controller.demoCallingHistory[index]['callStatusText'],
                            coin: controller.demoCallingHistory[index]['coin'] ?? 0,
                            name: controller.demoCallingHistory[index]['name'],
                            image: controller.demoCallingHistory[index]['profilePic'],
                            index: index,
                          ).paddingOnly(bottom: 12, top: index == 0 ? 12 : 0);
                        },
                      )
                    : RefreshIndicator(
                        onRefresh: () async => controller.onRefresh(),
                        child: SingleChildScrollView(
                          physics: AlwaysScrollableScrollPhysics(),
                          controller: controller.scrollController,
                          child: Column(
                            children: [
                              controller.isLoading
                                  ? CallingHistoryShimmer().paddingSymmetric(horizontal: 14, vertical: 10)
                                  : ListView.builder(
                                      shrinkWrap: true,
                                      itemCount: controller.callingHistory.length,
                                      // padding: const EdgeInsets.only(top: 12),
                                      physics: const NeverScrollableScrollPhysics(),
                                      itemBuilder: (context, index) {
                                        return HostCallingScreenItem(
                                          controller: controller,
                                          time: controller.callingHistory[index].date.toString(),
                                          callStatusText: controller.callingHistory[index].callStatusText.toString(),
                                          coin: controller.callingHistory[index].coin ?? 0,
                                          name: controller.callingHistory[index].fullName.toString(),
                                          image: controller.callingHistory[index].profilePic.toString(),
                                          index: index,
                                        ).paddingOnly(bottom: 12, top: index == 0 ? 12 : 0);
                                      },
                                    ),
                              GetBuilder<HostCallingScreenController>(
                                id: Constant.idPaginationListener,
                                builder: (controller) => Visibility(
                                  visible: controller.isPaginationLoading,
                                  child: CircularProgressIndicator(color: AppColors.primary),
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
          },
        ),
      ),
    );
  }
}
