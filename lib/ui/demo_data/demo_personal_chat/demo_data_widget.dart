import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:talk_in/ui/user_flow/personal_chat_screen/controller/personal_chat_screen_controller.dart';
import 'package:talk_in/utils/app_asset.dart';
import 'package:talk_in/utils/app_color.dart';
import 'package:talk_in/utils/constant.dart';
import 'package:talk_in/utils/enums.dart';
import 'package:talk_in/utils/font_style.dart';
import 'package:talk_in/utils/utils.dart';
import 'package:vibration/vibration.dart';

class DemoPersonalChatBottomView extends StatelessWidget {
  const DemoPersonalChatBottomView({super.key});

  @override
  Widget build(BuildContext context) {
    return GetBuilder<PersonalChatScreenController>(
      builder: (controller) {
        return Container(
          padding: EdgeInsets.symmetric(horizontal: 12, vertical: 10).copyWith(bottom: 18),
          decoration: BoxDecoration(
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.1),
                offset: const Offset(0, 0),
                blurRadius: 6,
              ),
            ],
            color: Colors.white,
          ),
          child: Row(
            children: [
              Expanded(
                child: TextFormField(
                  cursorColor: AppColors.darkPurple,
                  controller: controller.messageController,
                  maxLength: 1000,
                  buildCounter: (
                    BuildContext context, {
                    required int currentLength,
                    required bool isFocused,
                    required int? maxLength,
                  }) {
                    return null; // This hides the counter
                  },
                  style: AppFontStyle.fontStyleW500(fontSize: 15, fontColor: AppColors.darkPurple),
                  decoration: InputDecoration(
                    suffixIcon: SizedBox(
                      width: Get.width * 0.23,
                      child: Center(
                        child: Row(
                          children: [
                            GestureDetector(
                              onTap: () {
                                // Vibration.vibrate(duration: 50, amplitude: 128);
                                Utils.showToast(Get.context!, EnumLocale.txtLongPressToEnableAudioRecording.name.tr);
                              },
                              onLongPressStart: (details) {
                                if (controller.isSendingAudioFile == false) {
                                  Vibration.vibrate(duration: 50, amplitude: 128);
                                  controller.onLongPressStartMic();
                                }
                              },
                              onLongPressEnd: (details) {
                                if (controller.isSendingAudioFile == false) {
                                  Vibration.vibrate(duration: 50, amplitude: 128);
                                  controller.onLongPressEndMic();
                                }
                              },
                              child: Image.asset(
                                AppAsset.microPhoneIcon,
                                height: 24,
                                width: 24,
                                color: AppColors.darkPurple,
                              ).paddingOnly(right: 12, left: 4),
                            ),
                            GestureDetector(
                              onTap: () async {
                                controller.showImagePickerDialog();
                              },
                              child: Image.asset(
                                AppAsset.chatImageIcon,
                                height: 24,
                                width: 24,
                                color: AppColors.darkPurple,
                              ).paddingOnly(right: 16),
                            ),
                          ],
                        ),
                      ),
                    ),
                    hintText: "Type Something...",
                    hintStyle: AppFontStyle.fontStyleW500(fontSize: 15, fontColor: AppColors.darkPurple),
                    filled: true,
                    fillColor: Colors.grey.shade200,
                    contentPadding: EdgeInsets.symmetric(horizontal: 12),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(30),
                      borderSide: BorderSide.none,
                    ),
                  ),
                ).paddingOnly(right: 14),
              ),
              GetBuilder<PersonalChatScreenController>(
                id: Constant.idSendMsg,
                builder: (controller) {
                  return GestureDetector(
                      onTap: () {
                        // controller.sendMessage();
                      },
                      child: Container(
                        padding: EdgeInsets.all(8),
                        decoration: BoxDecoration(shape: BoxShape.circle, color: AppColors.appColor),
                        child: Image.asset(
                          AppAsset.msgSendIcon,
                          height: 26,
                          width: 26,
                        ),
                      ));
                },
              )
            ],
          ),
        );
      },
    );
  }
}
