import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:talk_in/custom/bottom_sheet/talk_now_button_bottom_sheet.dart';
import 'package:talk_in/custom/dialog/exit_app_dialog.dart';
import 'package:talk_in/ui/user_flow/calling_screen/controller/calling_screen_controller.dart';
import 'package:talk_in/ui/user_flow/calling_screen/shimmer/calling_history_shimmer.dart';
import 'package:talk_in/ui/user_flow/calling_screen/widget/calling_screen_widget.dart';
import 'package:talk_in/utils/app_color.dart';
import 'package:talk_in/utils/constant.dart';
import 'package:talk_in/utils/database.dart';

class CallingScreen extends StatelessWidget {
  const CallingScreen({super.key});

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
      },
      child: Scaffold(
        backgroundColor: AppColors.white,
        appBar: AppBar(
          automaticallyImplyLeading: false,
          flexibleSpace: const CallingScreenAppBar(),
        ),
        body: GetBuilder<CallingScreenController>(
          id: Constant.idCallingHistory,
          builder: (controller) {
            if (controller.isLoading) {
              return CallingHistoryShimmer()
                  .paddingSymmetric(horizontal: 14, vertical: 12);
            }

            /// =================== DEMO DATA ===================
            if (controller.callingHistory.isEmpty) {
              return ListView.builder(
                itemCount: controller.demoCallingHistory.length,
                physics: const AlwaysScrollableScrollPhysics(),
                itemBuilder: (context, index) {
                  final item = controller.demoCallingHistory[index];

                  return CallingScreenItem(
                    onTalkNowTap: () {
                      Get.bottomSheet(
                        TalkNowButtonBottomSheet(
                          callerId: Database.fetchLoginUserProfileModel?.user
                                      ?.isListener ==
                                  false
                              ? Database.fetchLoginUserProfileModel?.user?.id ??
                                  ''
                              : Database.fetchLoginUserProfileModel?.user
                                      ?.listenerId ??
                                  '',
                          receiverId: item['_id'] ?? '',
                          receiverName: item['name'] ?? '',
                          receiverImage: item['profilePic'] ?? '',
                          callerName: Database
                                  .fetchLoginUserProfileModel?.user?.fullName ??
                              '',
                          callerImage: Database.fetchLoginUserProfileModel?.user
                                  ?.profilePic ??
                              '',
                          callerRole: Database.fetchLoginUserProfileModel?.user
                                      ?.isListener ==
                                  false
                              ? 'user'
                              : 'listener',
                          receiverRole: Database.fetchLoginUserProfileModel
                                      ?.user?.isListener ==
                                  false
                              ? 'listener'
                              : 'user',
                          audioCallRatePrivate:
                              item['ratePrivateAudioCall']?.toString() ?? '0',
                          videoCallRatePrivate:
                              item['ratePrivateVideoCall']?.toString() ?? '0',
                          availableForPrivateAudioCall:
                              item['isAvailableForPrivateAudioCall'] ?? false,
                          availableForPrivateVideoCall:
                              item['isAvailableForPrivateVideoCall'] ?? false,
                          isFake: item['isFake'] ?? false,
                          fakeVideo: item['video'] ?? [],
                          fakeAudio: item['audio'] ?? '',
                        ),
                        isScrollControlled: true,
                        backgroundColor: Colors.transparent,
                      );
                    },
                    audioCall: true,
                    videoCall: true,
                    controller: controller,
                    time: item['date'],
                    callStatusText: item['callStatusText'],
                    coin: item['coin'] ?? 0,
                    name: item['name'],
                    image: item['profilePic'],
                    index: index,
                  ).paddingOnly(bottom: 12, top: index == 0 ? 12 : 0);
                },
              );
            }

            /// =================== REAL DATA ===================
            return RefreshIndicator(
              onRefresh: () async => controller.onRefresh(),
              child: SingleChildScrollView(
                controller: controller.scrollController,
                physics: const AlwaysScrollableScrollPhysics(),
                child: Column(
                  children: [
                    ListView.builder(
                      itemCount: controller.callingHistory.length,
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemBuilder: (context, index) {
                        final history = controller.callingHistory[index];

                        return CallingScreenItem(
                          audioCall:
                              history.isAvailableForPrivateAudioCall ?? false,
                          videoCall:
                              history.isAvailableForPrivateVideoCall ?? false,
                          controller: controller,
                          time: history.date.toString(),
                          callStatusText: history.callStatusText.toString(),
                          coin: history.coin ?? 0,
                          name: history.name.toString(),
                          image: history.image.toString(),
                          index: index,
                        ).paddingOnly(bottom: 12, top: index == 0 ? 12 : 0);
                      },
                    ),
                    GetBuilder<CallingScreenController>(
                      id: Constant.idPaginationListener,
                      builder: (controller) => Visibility(
                        visible: controller.isPaginationLoading,
                        child: CircularProgressIndicator(
                          color: AppColors.primary,
                        ).paddingAll(16),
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
