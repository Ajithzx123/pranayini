import 'dart:developer';

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl_phone_field/country_picker_dialog.dart';
import 'package:intl_phone_field/intl_phone_field.dart';
import 'package:talk_in/custom/app_bar/custom_app_bar.dart';
import 'package:talk_in/custom/app_button/primary_app_button.dart';
import 'package:talk_in/custom/title/custom_title.dart';
import 'package:talk_in/ui/user_flow/main_screen/controller/main_screen_controller.dart';
import 'package:talk_in/ui/user_flow/mobile_number_screen/controller/mobile_number_controller.dart';
import 'package:talk_in/utils/app_asset.dart';
import 'package:talk_in/utils/app_color.dart';
import 'package:talk_in/utils/constant.dart';
import 'package:talk_in/utils/database.dart';
import 'package:talk_in/utils/enums.dart';
import 'package:talk_in/utils/font_style.dart';
import 'package:talk_in/utils/utils.dart';

/// =================== Complete Registration App Bar =================== ///
class MobileNumberAppBarView extends StatelessWidget {
  const MobileNumberAppBarView({super.key});

  @override
  Widget build(BuildContext context) {
    return PreferredSize(
      preferredSize: Size.fromHeight(120),
      child: CustomAppBar(
        title: EnumLocale.txtLogIn.name.tr,
        showLeadingIcon: true,
      ),
    );
  }
}

/// =================== Description =================== ///
class MobileNumberDescriptionView extends StatelessWidget {
  const MobileNumberDescriptionView({super.key});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Text(
        //   EnumLocale.txtLogInWithMobile.name.tr,
        //   // textAlign: TextAlign.center,
        //   style: AppFontStyle.fontStyleW800(
        //     fontSize: 28,
        //     fontColor: AppColors.appColor,
        //   ),
        // ).paddingOnly(bottom: 6),
        Center(
          child: Text(
            "Pranayini",
            style: AppFontStyle.fontStyleKaushanW400(
                fontSize: 62, fontColor: AppColors.black),
          ),
        ).paddingOnly(bottom: Get.height * 0.046, top: Get.height * 0.067),
        Center(
          child: Container(
            color: AppColors.transparent,
            child: Image.asset(
              AppAsset.logInImg,
              width: 280,
              height: 280,
            ),
          ),
        )
        // Text(
        //   EnumLocale.txtMobileLoginDescription.name.tr, // textAlign: TextAlign.center,
        //   style: AppFontStyle.fontStyleW400(
        //     height: 1.9,
        //     fontSize: 12,
        //     fontColor: AppColors.grey,
        //   ),
        // ).paddingOnly(right: 30),
      ],
    );
  }
}

/// =================== Complete Registration OTP =================== ///
class GoogleSiginViewButton extends StatelessWidget {
  const GoogleSiginViewButton({super.key});

  @override
  Widget build(BuildContext context) {
    return GetBuilder<MainScreenController>(
      builder: (controller) {
        return GestureDetector(
          onTap: () async {
            await controller.onGoogleLogin();
          },
          child: Container(
            decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(60),
                color: AppColors.white,
                border: Border.all(color: AppColors.black)),
            child: Row(
              children: [
                Container(
                  padding: EdgeInsets.all(7),
                  decoration: BoxDecoration(
                      shape: BoxShape.circle, color: AppColors.lightGrey),
                  child: Center(
                    child: Image.asset(
                      AppAsset.googleIcon,
                      height: 25,
                    ),
                  ),
                ).paddingAll(6),
                const SizedBox(width: 6),
                Text(
                  EnumLocale.txtGoogleLogin.name.tr,
                  style: AppFontStyle.fontStyleW600(
                      decorationColor: AppColors.black,
                      fontSize: 18,
                      fontColor: AppColors.black),
                ).paddingOnly(left: 2)
              ],
            ),
          ),
        );
      },
    );
    //   CustomTitle(
    // title: EnumLocale.txtEnterMobileNumber.name.tr,
    // method: GetBuilder<MobileNumberController>(
    // builder: (logic) {
    // return Form(
    // key: logic.formKey,
    // child: IntlPhoneField(
    // flagsButtonPadding: const EdgeInsets.all(8),
    // flagsButtonMargin: const EdgeInsets.only(right: 13),
    // dropdownIconPosition: IconPosition.trailing,
    // controller: logic.numberController,
    // obscureText: false,
    // validator: (value) {
    // if (value == null) {
    // return EnumLocale.desEnterMobile.name.tr;
    // }
    // return null;
    // },
    // style: AppFontStyle.fontStyleW600(
    // fontSize: 14,
    // fontColor: AppColors.appColor,
    // ),
    // cursorColor: AppColors.appColor,
    // dropdownTextStyle: AppFontStyle.fontStyleW700(
    // fontSize: 16,
    // fontColor: AppColors.black,
    // ),
    // pickerDialogStyle: PickerDialogStyle(
    // countryCodeStyle: AppFontStyle.fontStyleW700(
    // fontSize: 13,
    // fontColor: AppColors.appColor,
    // ),
    // countryNameStyle: AppFontStyle.fontStyleW700(
    // fontSize: 13,
    // fontColor: AppColors.appColor,
    // ),
    // searchFieldCursorColor: AppColors.appColor,
    // searchFieldInputDecoration: InputDecoration(
    // hintStyle: AppFontStyle.fontStyleW400(
    // fontSize: 14,
    // fontColor: AppColors.grey,
    // ),
    // hintText: EnumLocale.txtSearchCountryCode.name.tr,
    // ),
    // ),
    // dropdownIcon: Icon(
    // Icons.arrow_drop_down_outlined,
    // color: AppColors.black,
    // ),
    // keyboardType: TextInputType.number,
    // showCountryFlag: false,
    // decoration: InputDecoration(
    // counterText: '',
    // hintStyle: AppFontStyle.fontStyleW600(
    // fontSize: 12,
    // fontColor: AppColors.white,
    // ),
    // enabledBorder: OutlineInputBorder(
    // borderRadius: BorderRadius.circular(12),
    // borderSide: BorderSide(color: AppColors.black),
    // ),
    // border: OutlineInputBorder(
    // borderRadius: BorderRadius.circular(12),
    // borderSide: BorderSide(color: AppColors.black),
    // ),
    // focusedBorder: OutlineInputBorder(
    // borderRadius: BorderRadius.circular(12),
    // borderSide: BorderSide(color: AppColors.black),
    // ),
    // filled: true,
    // fillColor: AppColors.white,
    // errorStyle: AppFontStyle.fontStyleW500(
    // fontSize: 8,
    // fontColor: AppColors.red,
    // ),
    // errorBorder: OutlineInputBorder(
    // borderRadius: BorderRadius.circular(12),
    // borderSide: BorderSide(color: AppColors.red),
    // ),
    // focusedErrorBorder: OutlineInputBorder(
    // borderRadius: BorderRadius.circular(12),
    // borderSide: BorderSide(color: AppColors.red),
    // ),
    // counterStyle: AppFontStyle.fontStyleW500(
    // fontSize: 9,
    // fontColor: AppColors.grey,
    // ),
    // ),
    // initialCountryCode: Database.selectedCountryCode,
    // onCountryChanged: (value) {
    // log("message================= ${value.code}");
    // Database.onSetSelectedCountryCode(value.code);
    // Database.getDialCode();
    //
    // log("Database.selectedCountryCode message================= ${Database.selectedCountryCode}");
    // },
    // onChanged: (phone) {
    // logic.dialCode = phone.countryCode; // example: +91
    // logic.numberController.text =
    // phone.number; // only number part
    // }),
    // );
    //     },
    //   ),
    // ).paddingOnly(top: 20);
  }
}

/// =================== Complete Registration Button =================== ///
class MobileNumberButtonView extends StatelessWidget {
  const MobileNumberButtonView({super.key});

  @override
  Widget build(BuildContext context) {
    return GetBuilder<MobileNumberController>(
      builder: (logic) {
        return Center(
          child: PrimaryAppButton(
            height: 50,
            // width: Get.width * 0.75,
            onTap: () {
              if (logic.mainController.selectedValue != 1) {
                Utils.showToast(context,
                    "Please agree to the terms and conditions and Privacy Policy to proceed.");
                return;
              }
              logic.sendOtp(context);
            },

            widget: Image.asset(
              AppAsset.arrowUp,
              height: 15,
              width: 15,
            ),
            text: EnumLocale.txtGetOtp.name.tr,
            textStyle: AppFontStyle.fontStyleW500(
                fontSize: 16, fontColor: AppColors.white),
          ).paddingOnly(bottom: 15, left: 20, right: 20),
        );
      },
    );
  }
}

/// =================== Select Privacy policy =================== ///

class PrivacyPolicySelect extends StatelessWidget {
  const PrivacyPolicySelect({super.key});

  @override
  Widget build(BuildContext context) {
    return GetBuilder<MainScreenController>(
      id: Constant.radioButton,
      builder: (controller) {
        final isSelected = controller.selectedValue == 1;
        return Container(
          color: AppColors.transparent,
          child: Row(
            children: [
              GestureDetector(
                onTap: () {
                  controller.toggleValue(1);
                },
                child: Container(
                  width: 18,
                  height: 18,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(
                      color:
                          isSelected ? AppColors.appColor : AppColors.darkGrey,
                      width: 1,
                    ),
                    color: isSelected ? AppColors.appColor : Colors.transparent,
                  ),
                  child: isSelected
                      ? Container(
                          decoration: BoxDecoration(
                            color: AppColors.appColor,
                            shape: BoxShape.circle,
                          ),
                          child: Container(
                            height: 18,
                            width: 18,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              border: Border.all(color: AppColors.white),
                              color: AppColors.appColor,
                            ),
                          ).paddingAll(0.5),
                        )
                      : null,
                ).paddingOnly(right: 10, left: 5),
              ),
              RichText(
                text: TextSpan(
                  style: AppFontStyle.fontStyleW500(
                    fontSize: 13,
                    fontColor: AppColors.black,
                  ),
                  children: [
                    TextSpan(
                      text: EnumLocale.txtAgreePrivacyPolicy.name.tr,
                    ),
                    TextSpan(
                      text: EnumLocale.txtPrivacyPolicy.name.tr,
                      style: AppFontStyle.fontStyleW500(
                        fontSize: 13,
                        fontColor: AppColors.black,
                        textDecoration: TextDecoration.underline,
                      ),
                      recognizer: TapGestureRecognizer()
                        ..onTap = () {
                          controller.onClickPrivacyPolicy();
                        },
                    ),
                  ],
                ),
              )
            ],
          ).paddingOnly(top: 12, bottom: 6),
        );
      },
    );
  }
}
