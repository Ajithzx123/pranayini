import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:talk_in/custom/app_background/app_background.dart';
import 'package:talk_in/ui/user_flow/main_screen/controller/main_screen_controller.dart';
import 'package:talk_in/ui/user_flow/mobile_number_screen/widget/mobile_number_widget.dart';

class MobileNumberScreen extends StatelessWidget {
  const MobileNumberScreen({super.key});

  @override
  Widget build(BuildContext context) {
    if (!Get.isRegistered<MainScreenController>()) {
      Get.put(MainScreenController());
    }
    return Scaffold(
      resizeToAvoidBottomInset: false,
      body: AppBackground(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const MobileNumberDescriptionView(),
            const SizedBox(height: 20),
            const GoogleSiginViewButton(),
            const SizedBox(height: 24),
            const PrivacyPolicySelect(),
            // const MobileNumberButtonView(),
            const Spacer(),
          ],
        ).paddingOnly(left: 18, right: 18, top: 18),
      ),
    );
  }
}
