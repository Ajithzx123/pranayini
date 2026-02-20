import 'dart:async';
import 'dart:io';
import 'package:audioplayers/audioplayers.dart';
import 'package:dismissible_page/dismissible_page.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:record/record.dart';
import 'package:talk_in/custom/custom_audio_time/custom_format_audio_time.dart';

// ====== keep your existing app imports ======
import 'package:talk_in/utils/app_color.dart';
import 'package:talk_in/utils/app_asset.dart';
import 'package:talk_in/utils/font_style.dart';
import 'package:talk_in/utils/utils.dart';
import 'package:talk_in/custom/custom_profile/custom_profile_image.dart';
import 'package:talk_in/custom/bottom_sheet/talk_now_button_bottom_sheet.dart';
import 'package:talk_in/utils/database.dart';
import 'package:talk_in/utils/enums.dart';
import 'package:vibration/vibration.dart';

// --------------------- Demo Models ---------------------
enum DemoMsgType { text, image, audio, audioCall, videoCall }

enum DemoCallStatus { incoming, outgoing, missed }

class DemoCallMeta {
  final DemoCallStatus status;
  final Duration? duration; // missed ⇒ null
  const DemoCallMeta({required this.status, this.duration});
}

class DemoMessage {
  final DemoMsgType type;
  final String content; // text / local file path (image/audio). For call: label.
  final DateTime time;
  final bool isMe;
  final DemoCallMeta? call; // only for call bubbles
  DemoMessage({
    required this.type,
    required this.content,
    required this.time,
    required this.isMe,
    this.call,
  });
}

// --------------------- Demo Controller (GetX) ---------------------
class DemoPersonalChatController extends GetxController {
  final scrollController = ScrollController();
  final messageController = TextEditingController();

  // Header (dummy)
  final receiverName = 'Emily Johnson';
  final receiverImage = 'https://images.pexels.com/photos/1758144/pexels-photo-1758144.jpeg?auto=compress&cs=tinysrgb&w=600';
  final receiverOnline = true;

  // Call button visibility (dummy)
  final availableForPrivateAudioCall = false;
  final availableForPrivateVideoCall = false;

  // Some demo URLs
  static const _img1 = 'https://images.pexels.com/photos/210186/pexels-photo-210186.jpeg?auto=compress&cs=tinysrgb&w=600';
  static const _img2 = 'https://images.pexels.com/photos/572897/pexels-photo-572897.jpeg?auto=compress&cs=tinysrgb&w=600';
  static const _img3 = 'https://images.pexels.com/photos/414612/pexels-photo-414612.jpeg?auto=compress&cs=tinysrgb&w=600';

  // Demo chat list (latest at index 0 because reverse: true)
  final RxList<DemoMessage> demoOldChatList = <DemoMessage>[
    DemoMessage(
        type: DemoMsgType.text,
        content: "Hi, I'm Ava. What’s on your mind today?",
        time: DateTime.now().subtract(const Duration(minutes: 8)),
        isMe: false),
    DemoMessage(
        type: DemoMsgType.text, content: "Feeling anxious since morning.", time: DateTime.now().subtract(const Duration(minutes: 8)), isMe: true),
    DemoMessage(
        type: DemoMsgType.text,
        content: "Thanks for telling me. Any trigger you noticed?",
        time: DateTime.now().subtract(const Duration(minutes: 7, seconds: 30)),
        isMe: false),
    DemoMessage(type: DemoMsgType.image, content: _img1, time: DateTime.now().subtract(const Duration(minutes: 7)), isMe: false),
    DemoMessage(
        type: DemoMsgType.text,
        content: "Let’s try a short grounding exercise.",
        time: DateTime.now().subtract(const Duration(minutes: 6)),
        isMe: false),
    DemoMessage(
        type: DemoMsgType.audioCall,
        content: "Audio call",
        time: DateTime.now().subtract(const Duration(minutes: 5, seconds: 20)),
        isMe: true,
        call: const DemoCallMeta(status: DemoCallStatus.outgoing, duration: Duration(minutes: 2, seconds: 12))),
    DemoMessage(
        type: DemoMsgType.videoCall,
        content: "Video call",
        time: DateTime.now().subtract(const Duration(minutes: 3, seconds: 10)),
        isMe: false,
        call: const DemoCallMeta(status: DemoCallStatus.missed)),
    DemoMessage(type: DemoMsgType.text, content: "Can we talk now?", time: DateTime.now().subtract(const Duration(minutes: 2)), isMe: true),
    DemoMessage(
        type: DemoMsgType.text,
        content: "Yes, hit the Talk now button.",
        time: DateTime.now().subtract(const Duration(minutes: 1, seconds: 30)),
        isMe: false),
  ].obs;

  final _picker = ImagePicker();

  // ===== Audio recording (demo, local only) =====
  final AudioRecorder recorder = AudioRecorder();
  bool isRecording = false;
  Timer? _timer;
  int recSeconds = 0;

  String hhmm(DateTime dt) => "${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}";

  // Actions
  void sendText() {
    final text = messageController.text.trim();
    if (text.isEmpty) return;
    demoOldChatList.insert(
      0,
      DemoMessage(type: DemoMsgType.text, content: text, time: DateTime.now(), isMe: true),
    );
    messageController.clear();
    update([_Ids.idList]);
  }

  Future<void> sendImage(ImageSource source) async {
    final x = await _picker.pickImage(source: source, imageQuality: 80);
    if (x == null) return;
    demoOldChatList.insert(
      0,
      DemoMessage(type: DemoMsgType.image, content: x.path, time: DateTime.now(), isMe: true),
    );
    update([_Ids.idList]);
  }

  // Record: start on long-press start
  Future<void> onLongPressStartMic() async {
    // mic permission
    final status = await Permission.microphone.request();
    if (!status.isGranted) {
      Utils.showToast(Get.context!, "Microphone permission is required");
      return;
    }

    final dir = await getTemporaryDirectory();
    final path = '${dir.path}/voice_${DateTime.now().millisecondsSinceEpoch}.m4a';

    await recorder.start(
      const RecordConfig(
        encoder: AudioEncoder.aacLc,
        bitRate: 128000,
        sampleRate: 44100,
      ),
      path: path,
    );

    isRecording = true;
    recSeconds = 0;
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      recSeconds++;
      update([_Ids.idRecordHud]);
    });
    update([_Ids.idRecordHud]);
  }

  // Record: stop on long-press end → insert audio bubble
  Future<void> onLongPressEndMic() async {
    if (!isRecording) return;
    final path = await recorder.stop();
    isRecording = false;
    _timer?.cancel();
    update([_Ids.idRecordHud]);

    if (path != null && File(path).existsSync()) {
      demoOldChatList.insert(
        0,
        DemoMessage(type: DemoMsgType.audio, content: path, time: DateTime.now(), isMe: true),
      );
      update([_Ids.idList]);
      // scroll to bottom a bit later
      await Future.delayed(const Duration(milliseconds: 120));
      if (scrollController.hasClients) {
        scrollController.animateTo(
          0, // since reverse: true, 0 is latest
          duration: const Duration(milliseconds: 350),
          curve: Curves.easeOut,
        );
      }
    } else {
      Utils.showToast(Get.context!, "Recording failed.");
    }
  }

  // Quick demo call bubbles
  void addOutgoingAudioCall() {
    demoOldChatList.insert(
      0,
      DemoMessage(
        type: DemoMsgType.audioCall,
        content: "Audio call",
        time: DateTime.now(),
        isMe: true,
        call: const DemoCallMeta(status: DemoCallStatus.outgoing, duration: Duration(minutes: 3, seconds: 40)),
      ),
    );
    update([_Ids.idList]);
  }

  void addMissedVideoIncoming() {
    demoOldChatList.insert(
      0,
      DemoMessage(
        type: DemoMsgType.videoCall,
        content: "Video call",
        time: DateTime.now(),
        isMe: false,
        call: const DemoCallMeta(status: DemoCallStatus.missed),
      ),
    );
    update([_Ids.idList]);
  }

  @override
  void onClose() {
    scrollController.dispose();
    messageController.dispose();
    _timer?.cancel();
    if (isRecording) {
      recorder.stop();
    }
    super.onClose();
  }
}

// --------------------- Screen ---------------------
class DemoPersonalChatScreen extends StatelessWidget {
  const DemoPersonalChatScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final c = Get.put(DemoPersonalChatController());
    Utils.showLog('DemoPersonalChatScreen >>>>>>>>>>>>>>>>>');

    return Scaffold(
      body: Stack(
        alignment: Alignment.center,
        children: [
          // ---- main content ----
          Column(
            children: [
              const _DemoChatAppBar(),
              Expanded(
                child: GetBuilder<DemoPersonalChatController>(
                  id: _Ids.idList,
                  builder: (ctrl) {
                    return ListView.builder(
                      reverse: true,
                      controller: ctrl.scrollController,
                      padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
                      itemCount: ctrl.demoOldChatList.length,
                      itemBuilder: (context, index) {
                        final msg = ctrl.demoOldChatList[index];
                        final isMe = msg.isMe;
                        switch (msg.type) {
                          case DemoMsgType.text:
                            return _TextBubbleWithAvatar(
                              text: msg.content,
                              time: msg.time,
                              isMe: isMe,
                              leftAvatar: !isMe ? ctrl.receiverImage : null,
                              rightAvatar: isMe
                                  ? (Database.fetchLoginUserProfileModel?.user?.isListener == false
                                      ? Database.fetchLoginUserProfileModel?.user?.profilePic.toString()
                                      : Database.fetchListenerProfileModel?.data?.image)
                                  : null,
                            );
                          case DemoMsgType.image:
                            return _ImageBubbleWithAvatar(
                              path: msg.content,
                              time: msg.time,
                              isMe: isMe,
                              leftAvatar: !isMe ? ctrl.receiverImage : null,
                              rightAvatar: isMe
                                  ? (Database.fetchLoginUserProfileModel?.user?.isListener == false
                                      ? Database.fetchLoginUserProfileModel?.user?.profilePic.toString()
                                      : Database.fetchListenerProfileModel?.data?.image)
                                  : null,
                              onTap: () => Get.to(() => FullScreenImageView(imageUrl: msg.content)),
                            );
                          case DemoMsgType.audio:
                            return _AudioBubbleWithAvatar(
                              path: msg.content,
                              time: msg.time,
                              isMe: isMe,
                              leftAvatar: !isMe ? ctrl.receiverImage : null,
                              rightAvatar: isMe
                                  ? (Database.fetchLoginUserProfileModel?.user?.isListener == false
                                      ? Database.fetchLoginUserProfileModel?.user?.profilePic.toString()
                                      : Database.fetchListenerProfileModel?.data?.image)
                                  : null,
                            );
                          case DemoMsgType.audioCall:
                            return Align(
                              alignment: isMe ? Alignment.centerRight : Alignment.centerLeft,
                              child: _CallBubble(
                                isVideo: false,
                                status: msg.call?.status ?? DemoCallStatus.outgoing,
                                duration: msg.call?.duration,
                                time: msg.time,
                                isMe: isMe,
                              ),
                            );
                          case DemoMsgType.videoCall:
                            return Align(
                              alignment: isMe ? Alignment.centerRight : Alignment.centerLeft,
                              child: _CallBubble(
                                isVideo: true,
                                status: msg.call?.status ?? DemoCallStatus.outgoing,
                                duration: msg.call?.duration,
                                time: msg.time,
                                isMe: isMe,
                              ),
                            );
                        }
                      },
                    );
                  },
                ),
              ),
              const _DemoPersonalChatBottomView(),
            ],
          ),

          // ---- Recording Timer HUD (EXACT tamārā design jevu) ----
          Positioned(
            bottom: 80,
            child: GetBuilder<DemoPersonalChatController>(
              id: _Ids.idRecordHud,
              builder: (c) => Visibility(
                visible: c.isRecording, // << demo controller: isRecording
                child: Container(
                  height: 40,
                  width: 110,
                  padding: const EdgeInsets.symmetric(horizontal: 10),
                  decoration: BoxDecoration(
                    color: AppColors.primary.withValues(alpha: 0.3),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Row(
                    children: [
                      Image.asset(
                        AppAsset.microPhoneIcon,
                        color: AppColors.primary,
                        width: 20,
                      ),
                      5.width,
                      Text(
                        // demo controller: recSeconds → mm:ss
                        CustomFormatAudioTime.convert(c.recSeconds),
                        style: AppFontStyle.fontStyleW500(
                          fontColor: AppColors.black,
                          fontSize: 13,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

String _fmtRec(int sec) {
  final m = (sec ~/ 60).toString().padLeft(2, '0');
  final s = (sec % 60).toString().padLeft(2, '0');
  return '$m:$s';
}

// --------------------- UI — Header (same style) ---------------------
class _DemoChatAppBar extends StatelessWidget {
  const _DemoChatAppBar({super.key});

  @override
  Widget build(BuildContext context) {
    final c = Get.find<DemoPersonalChatController>();
    return Container(
      padding: EdgeInsets.only(top: Get.height * 0.035),
      decoration: BoxDecoration(
        color: AppColors.lightPurple1,
        boxShadow: [
          BoxShadow(
            color: AppColors.black.withValues(alpha: 0.2),
            spreadRadius: 0.08,
            offset: const Offset(0, 0),
            blurRadius: 2.0,
          ),
        ],
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          InkWell(
            onTap: () => Get.back(),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 22, horizontal: 22),
              child: Image.asset(AppAsset.backArrowIcon, height: 16, color: AppColors.black),
            ),
          ),
          Expanded(
            child: GestureDetector(
              onTap: () {},
              child: Container(
                color: AppColors.transparent,
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Container(
                      decoration: BoxDecoration(shape: BoxShape.circle, color: AppColors.grey.withValues(alpha: 0.5)),
                      child: Container(
                        height: Get.height * 0.058,
                        width: Get.height * 0.058,
                        decoration: BoxDecoration(border: Border.all(color: AppColors.white, width: 1), shape: BoxShape.circle),
                        child: ClipOval(child: CustomProfileImage(image: c.receiverImage)),
                      ).paddingAll(1),
                    ).paddingOnly(right: 12),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(c.receiverName, style: AppFontStyle.fontStyleW700(fontSize: 16, fontColor: AppColors.black)).paddingOnly(bottom: 2),
                        c.receiverOnline
                            ? Container(
                                padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 3),
                                decoration: BoxDecoration(borderRadius: BorderRadius.circular(20), color: AppColors.green),
                                child: Row(
                                  children: [
                                    Container(
                                      decoration: BoxDecoration(color: AppColors.white.withValues(alpha: 0.5), shape: BoxShape.circle),
                                      child: Container(
                                              height: 7.5, width: 7.5, decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle))
                                          .paddingAll(1.8),
                                    ).paddingOnly(right: 4),
                                    Text(EnumLocale.txtOnline.name.tr, style: AppFontStyle.fontStyleW500(fontSize: 10, fontColor: AppColors.white))
                                  ],
                                ),
                              )
                            : Container(
                                padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 3),
                                decoration: BoxDecoration(borderRadius: BorderRadius.circular(20), color: AppColors.lightGrey1),
                                child: Row(
                                  children: [
                                    Container(
                                      decoration: BoxDecoration(color: AppColors.onBoardingTxt.withValues(alpha: 0.3), shape: BoxShape.circle),
                                      child: Container(
                                              height: 7.5,
                                              width: 7.5,
                                              decoration: BoxDecoration(color: AppColors.onBoardingTxt, shape: BoxShape.circle))
                                          .paddingAll(1.8),
                                    ).paddingOnly(right: 4),
                                    Text("Offline", style: AppFontStyle.fontStyleW500(fontSize: 10, fontColor: AppColors.appTextColor)),
                                  ],
                                ),
                              ),
                      ],
                    )
                  ],
                ),
              ),
            ),
          ),
          if (c.availableForPrivateAudioCall || c.availableForPrivateVideoCall)
            GestureDetector(
              onTap: () {
                Get.bottomSheet(
                  TalkNowButtonBottomSheet(
                    showMessage: false,
                    availableForPrivateAudioCall: c.availableForPrivateAudioCall,
                    availableForPrivateVideoCall: c.availableForPrivateVideoCall,
                    isFake: false,
                    fakeVideo: const [],
                    fakeAudio: "",
                    videoCallRatePrivate: '',
                    audioCallRatePrivate: '',
                    callerId: Database.fetchLoginUserProfileModel?.user?.isListener == false
                        ? Database.fetchLoginUserProfileModel?.user?.id ?? ''
                        : Database.fetchLoginUserProfileModel?.user?.listenerId ?? '',
                    receiverId: '',
                    receiverName: '',
                    receiverImage: '',
                    callerName: Database.fetchLoginUserProfileModel?.user?.fullName ?? '',
                    callerImage: Database.fetchLoginUserProfileModel?.user?.profilePic ?? '',
                    callerRole: Database.fetchLoginUserProfileModel?.user?.isListener == false ? 'user' : 'listener',
                    receiverRole: Database.fetchLoginUserProfileModel?.user?.isListener == false ? 'listener' : 'user',
                  ),
                  isScrollControlled: true,
                  backgroundColor: Colors.transparent,
                );
              },
              child: Center(child: Image.asset(AppAsset.callGradiant, height: 28, width: 28)).paddingOnly(right: 18),
            ),
        ],
      ).paddingOnly(top: 6, bottom: 4),
    );
  }
}

// --------------------- Bottom Bar ---------------------
class _DemoPersonalChatBottomView extends StatelessWidget {
  const _DemoPersonalChatBottomView({super.key});

  @override
  Widget build(BuildContext context) {
    final c = Get.find<DemoPersonalChatController>();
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
              controller: c.messageController,
              maxLength: 1000,
              buildCounter: (context, {required int currentLength, required bool isFocused, int? maxLength}) => null,
              style: AppFontStyle.fontStyleW500(fontSize: 15, fontColor: AppColors.darkPurple),
              decoration: InputDecoration(
                suffixIcon: SizedBox(
                  width: Get.width * 0.23,
                  child: Center(
                    child: Row(
                      children: [
                        GetBuilder<DemoPersonalChatController>(
                          id: _Ids.idRecordHud,
                          builder: (_) {
                            return GestureDetector(
                              onTap: () => Utils.showToast(Get.context!, EnumLocale.txtLongPressToEnableAudioRecording.name.tr),

                              // start recording + vibration
                              onLongPressStart: (_) async {
                                await _buzz(); // vibrate
                                await c.onLongPressStartMic();
                              },

                              // stop recording + vibration
                              onLongPressEnd: (_) async {
                                await _buzz(); // vibrate
                                await c.onLongPressEndMic();
                              },

                              child: Image.asset(
                                AppAsset.microPhoneIcon,
                                height: 24,
                                width: 24,
                                color: AppColors.darkPurple,
                              ).paddingOnly(right: 12, left: 4),
                            );
                          },
                        ),

                        // 👉 OPEN DIALOG (not bottom sheet)
                        GestureDetector(
                          onTap: () {
                            _showImagePickerDialogLikePersonalChat(
                              onGallery: () => c.sendImage(ImageSource.gallery),
                              onCamera: () => c.sendImage(ImageSource.camera),
                            );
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
                contentPadding: const EdgeInsets.symmetric(horizontal: 12),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(30),
                  borderSide: BorderSide.none,
                ),
              ),
            ).paddingOnly(right: 14),
          ),
          GestureDetector(
            onTap: c.sendText,
            child: Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(shape: BoxShape.circle, color: AppColors.appColor),
              child: Image.asset(AppAsset.msgSendIcon, height: 26, width: 26),
            ),
          ),
        ],
      ),
    );
  }
}

/// ✅ SAME LOOK & FEEL as your PersonalChatScreenController.showImagePickerDialog()
void _showImagePickerDialogLikePersonalChat({
  required VoidCallback onGallery,
  required VoidCallback onCamera,
}) {
  Get.defaultDialog(
    backgroundColor: AppColors.white,
    title: EnumLocale.changeYourImage.name.tr,
    titlePadding: const EdgeInsets.only(top: 30),
    titleStyle: AppFontStyle.fontStyleW700(fontSize: 16, fontColor: AppColors.appColor),
    content: Column(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Divider(
            thickness: 1,
            color: Colors.grey.shade100,
          ),
        ),

        // Camera option
        GestureDetector(
          onTap: () {
            Get.back();
            onCamera();
          },
          child: Container(
            height: 60,
            decoration: BoxDecoration(borderRadius: BorderRadius.circular(8)),
            child: Row(
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: Image(
                    color: AppColors.appColor,
                    image: AssetImage(AppAsset.cameraFlipIcon),
                    height: 20,
                  ),
                ),
                Text(
                  EnumLocale.txtTakeAphoto.name.tr,
                  style: AppFontStyle.fontStyleW700(fontSize: 15, fontColor: AppColors.appColor),
                ),
              ],
            ),
          ),
        ),

        // Gallery option
        GestureDetector(
          onTap: () {
            Get.back();
            onGallery();
          },
          child: Container(
            height: 60,
            decoration: BoxDecoration(borderRadius: BorderRadius.circular(8)),
            child: Row(
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: Image(
                    color: AppColors.appColor,
                    image: AssetImage(AppAsset.chatImageIcon),
                    height: 20,
                  ),
                ),
                Text(
                  EnumLocale.txtChooseFromYourFile.name.tr,
                  style: AppFontStyle.fontStyleW700(fontSize: 15, fontColor: AppColors.appColor),
                ),
              ],
            ),
          ),
        ),
      ],
    ),
  );
}

class _BlinkDot extends StatefulWidget {
  const _BlinkDot({super.key});
  @override
  State<_BlinkDot> createState() => _BlinkDotState();
}

class _BlinkDotState extends State<_BlinkDot> with SingleTickerProviderStateMixin {
  late final AnimationController ac = AnimationController(vsync: this, duration: const Duration(milliseconds: 800))..repeat(reverse: true);
  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: Tween(begin: 0.2, end: 1.0).animate(ac),
      child: Container(width: 8, height: 8, decoration: const BoxDecoration(color: Colors.red, shape: BoxShape.circle)),
    );
  }

  @override
  void dispose() {
    ac.dispose();
    super.dispose();
  }
}

// --------------------- Bubbles WITH AVATAR ---------------------
class _TextBubbleWithAvatar extends StatelessWidget {
  final String text;
  final DateTime time;
  final bool isMe;
  final String? leftAvatar;
  final String? rightAvatar;

  const _TextBubbleWithAvatar({
    required this.text,
    required this.time,
    required this.isMe,
    this.leftAvatar,
    this.rightAvatar,
  });

  String _hhmm(DateTime dt) => "${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}";

  @override
  Widget build(BuildContext context) {
    final bg = isMe ? AppColors.chatPurple : AppColors.chatPink;

    final bubble = Flexible(
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 7),
        padding: const EdgeInsets.symmetric(horizontal: 10),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: isMe
              ? const BorderRadius.only(bottomLeft: Radius.circular(12), topRight: Radius.circular(12), topLeft: Radius.circular(12))
              : const BorderRadius.only(bottomRight: Radius.circular(12), topLeft: Radius.circular(12), topRight: Radius.circular(12)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Flexible(
                child:
                    Text(text, style: AppFontStyle.fontStyleW600(fontSize: 16, fontColor: AppColors.white)).paddingOnly(right: 6, top: 7, bottom: 7)),
            Text(_hhmm(time), style: AppFontStyle.fontStyleW500(fontSize: 8, fontColor: AppColors.white)).paddingOnly(right: 2, bottom: 4),
          ],
        ),
      ).paddingOnly(right: isMe ? 0 : 55, left: isMe ? 55 : 0),
    );

    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      mainAxisAlignment: isMe ? MainAxisAlignment.end : MainAxisAlignment.start,
      children: [
        if (!isMe && leftAvatar != null) _Avatar(image: leftAvatar!).paddingOnly(bottom: 4),
        if (!isMe) const SizedBox(width: 6),
        bubble,
        if (isMe) const SizedBox(width: 6),
        if (isMe && rightAvatar != null) _Avatar(image: rightAvatar!).paddingOnly(bottom: 4),
      ],
    );
  }
}

class _ImageBubbleWithAvatar extends StatelessWidget {
  final String path; // can be URL or local file path
  final DateTime time;
  final bool isMe;
  final String? leftAvatar;
  final String? rightAvatar;
  final double width;
  final double height;
  final VoidCallback? onTap;

  const _ImageBubbleWithAvatar({
    required this.path,
    required this.time,
    required this.isMe,
    this.leftAvatar,
    this.rightAvatar,
    this.width = 150,
    this.height = 200,
    this.onTap,
  });

  String _hhmm(DateTime dt) => "${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}";
  bool get _isUrl => path.startsWith('http');

  @override
  Widget build(BuildContext context) {
    final bubble = Container(
      margin: const EdgeInsets.symmetric(vertical: 7),
      child: Column(
        crossAxisAlignment: isMe ? CrossAxisAlignment.end : CrossAxisAlignment.start,
        children: [
          GestureDetector(
            onTap: onTap ?? () => Get.to(() => FullScreenImageView(imageUrl: path)),
            child: Container(
              width: width,
              height: height,
              decoration: BoxDecoration(borderRadius: BorderRadius.circular(16)),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(16),
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    // 🔴 RED placeholder — always behind
                    Container(
                      decoration: BoxDecoration(
                        color: Colors.grey.shade100,
                      ),
                      child: Center(
                        child: Image.asset(AppAsset.chat),
                      ),
                    ),

                    // 📷 Image on top
                    if (_isUrl)
                      Image.network(
                        path,
                        fit: BoxFit.cover,
                        // show red till loaded + optional progress
                        loadingBuilder: (context, child, progress) {
                          if (progress == null) return child; // fully loaded → show image
                          final total = progress.expectedTotalBytes;
                          final loaded = progress.cumulativeBytesLoaded;
                          final value = (total != null && total > 0) ? loaded / total : null;

                          // while loading → keep red visible, show a spinner/percent if you want
                          return Stack(
                            fit: StackFit.expand,
                            children: [
                              // red is already behind
                              Center(child: CircularProgressIndicator(value: value)),
                            ],
                          );
                        },
                        errorBuilder: (_, __, ___) => const SizedBox(), // fallback keeps red bg
                      )
                    else
                      // Local file — red bg will flash until first frame paints
                      (File(path).existsSync() ? Image.file(File(path), fit: BoxFit.cover) : const SizedBox()), // keeps red bg on missing file
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 4),
          SizedBox(
            width: width,
            child: Row(
              children: [
                const Spacer(),
                Text(_hhmm(time), style: AppFontStyle.fontStyleW500(fontSize: 8, fontColor: AppColors.darkPurple)).paddingOnly(right: 2),
              ],
            ),
          ),
        ],
      ),
    );

    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      mainAxisAlignment: isMe ? MainAxisAlignment.end : MainAxisAlignment.start,
      children: [
        if (!isMe && leftAvatar != null) _Avatar(image: leftAvatar!).paddingOnly(bottom: 17),
        if (!isMe) const SizedBox(width: 6),
        bubble,
        if (isMe) const SizedBox(width: 6),
        if (isMe && rightAvatar != null) _Avatar(image: rightAvatar!).paddingOnly(bottom: 11),
      ],
    );
  }
}

// --------------------- AUDIO Bubble (local or URL) ---------------------
class _AudioBubbleWithAvatar extends StatefulWidget {
  final String path; // local file path OR URL
  final DateTime time;
  final bool isMe;
  final String? leftAvatar;
  final String? rightAvatar;

  const _AudioBubbleWithAvatar({
    required this.path,
    required this.time,
    required this.isMe,
    this.leftAvatar,
    this.rightAvatar,
    super.key,
  });

  @override
  State<_AudioBubbleWithAvatar> createState() => _AudioBubbleWithAvatarState();
}

class _AudioBubbleWithAvatarState extends State<_AudioBubbleWithAvatar> {
  final AudioPlayer player = AudioPlayer();
  bool isPlaying = false;
  Duration duration = Duration.zero;
  Duration position = Duration.zero;

  bool get _isUrl => widget.path.startsWith('http');

  @override
  void initState() {
    super.initState();

    player.onDurationChanged.listen((d) => setState(() => duration = d));
    player.onPositionChanged.listen((p) => setState(() => position = p));
    player.onPlayerStateChanged.listen((s) async {
      setState(() => isPlaying = s == PlayerState.playing);
      if (s == PlayerState.playing) {
        await _buzz(15);
      }
    });
    player.onPlayerComplete.listen((_) => setState(() => position = Duration.zero));
  }

  @override
  void dispose() {
    player.dispose();
    super.dispose();
  }

  Future<void> _togglePlay() async {
    try {
      if (!isPlaying) {
        await _buzz(15); // << haptic on play tap
        if (_isUrl) {
          await player.play(UrlSource(widget.path));
        } else if (File(widget.path).existsSync()) {
          await player.play(DeviceFileSource(widget.path));
        } else {
          Utils.showToast(Get.context!, "Audio file not found");
        }
      } else {
        await player.pause();
      }
    } catch (e) {
      Utils.showToast(Get.context!, "Audio error: $e");
    }
  }

  String _fmt(Duration d) {
    String two(int n) => n.toString().padLeft(2, '0');
    return "${two(d.inMinutes)}:${two(d.inSeconds.remainder(60))}";
  }

  @override
  Widget build(BuildContext context) {
    final bubbleColor = widget.isMe ? AppColors.chatPurple : AppColors.chatPink;
    final accent = widget.isMe ? AppColors.chatPurple : AppColors.chatPink;

    final bubble = Container(
      margin: const EdgeInsets.symmetric(vertical: 7),
      padding: const EdgeInsets.all(5),
      decoration: BoxDecoration(
        color: bubbleColor,
        borderRadius: widget.isMe
            ? const BorderRadius.only(topLeft: Radius.circular(10), topRight: Radius.circular(10), bottomLeft: Radius.circular(10))
            : const BorderRadius.only(topLeft: Radius.circular(10), topRight: Radius.circular(10), bottomRight: Radius.circular(10)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          SizedBox(
            height: 70,
            width: Get.width / 1.6,
            child: Stack(
              alignment: Alignment.center,
              children: [
                Container(
                  height: 75,
                  width: Get.width / 1.6,
                  margin: const EdgeInsets.only(bottom: 5),
                  padding: const EdgeInsets.symmetric(horizontal: 10),
                  clipBehavior: Clip.antiAlias,
                  decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(5)),
                  child: Row(
                    children: [
                      GestureDetector(
                        onTap: _togglePlay,
                        child: Icon(isPlaying ? Icons.pause_rounded : Icons.play_arrow_rounded, size: 30, color: accent),
                      ),
                      const SizedBox(width: 5),
                      Expanded(
                        child: SliderTheme(
                          data: SliderThemeData(
                            overlayShape: SliderComponentShape.noOverlay,
                            trackHeight: 5,
                          ),
                          child: Slider(
                            activeColor: accent,
                            min: 0,
                            max: duration.inSeconds > 0 ? duration.inSeconds.toDouble() : 1,
                            value: position.inSeconds.clamp(0, duration.inSeconds).toDouble(),
                            onChanged: (v) => player.seek(Duration(seconds: v.toInt())),
                          ),
                        ),
                      ),
                      const SizedBox(width: 3),
                      Container(
                        height: 44,
                        width: 44,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(shape: BoxShape.circle, color: accent),
                        child: Image.asset(AppAsset.microPhoneIcon, width: 20, color: AppColors.white),
                      ),
                    ],
                  ),
                ),
                Positioned(
                  bottom: 20,
                  right: 70,
                  child: Text(_fmt(position), style: AppFontStyle.fontStyleW600(fontColor: accent, fontSize: 9)),
                ),
              ],
            ),
          ),
          Text("${widget.time.hour.toString().padLeft(2, '0')}:${widget.time.minute.toString().padLeft(2, '0')}",
              style: AppFontStyle.fontStyleW600(fontColor: AppColors.white, fontSize: 8)),
        ],
      ),
    );

    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      mainAxisAlignment: widget.isMe ? MainAxisAlignment.end : MainAxisAlignment.start,
      children: [
        if (!widget.isMe && widget.leftAvatar != null) _Avatar(image: widget.leftAvatar!).paddingOnly(bottom: 11),
        if (!widget.isMe) const SizedBox(width: 6),
        bubble,
        if (widget.isMe) const SizedBox(width: 6),
        if (widget.isMe && widget.rightAvatar != null) _Avatar(image: widget.rightAvatar!).paddingOnly(bottom: 11),
      ],
    );
  }
}

// --------------------- Call Bubble (same look as your call UI) ---------------------
class _CallBubble extends StatelessWidget {
  final bool isVideo;
  final DemoCallStatus status;
  final Duration? duration;
  final DateTime time;
  final bool isMe;
  const _CallBubble({
    required this.isVideo,
    required this.status,
    required this.duration,
    required this.time,
    required this.isMe,
  });

  String _hhmm(DateTime dt) => "${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}";
  String _fmtDur(Duration d) => d.toString().split('.').first.padLeft(4, "0:0");

  @override
  Widget build(BuildContext context) {
    final bg = AppColors.chatCallColor;
    final icon = isVideo ? AppAsset.chatVideoCallIcon : AppAsset.callIcon;
    final title = isVideo ? "Video call" : "Audio call";
    final missed = status == DemoCallStatus.missed;
    final statusText = missed ? "Missed" : (isMe ? "Outgoing" : "Incoming");

    return Container(
      margin: const EdgeInsets.symmetric(vertical: 7),
      padding: const EdgeInsets.only(bottom: 3, left: 12, right: 12),
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(12)),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            padding: const EdgeInsets.all(9),
            decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle),
            child: Image.asset(missed && isVideo ? AppAsset.missedVideoCall : icon,
                height: 26, width: 26, color: missed ? AppColors.red : AppColors.darkPurple),
          ).paddingOnly(right: 11),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: AppFontStyle.fontStyleW700(fontSize: 15, fontColor: AppColors.black)).paddingOnly(bottom: 4),
              if (!missed && duration != null)
                Text(_fmtDur(duration!), style: AppFontStyle.fontStyleW500(fontSize: 12, fontColor: AppColors.darkPurple)),
              if (missed) Text(statusText, style: AppFontStyle.fontStyleW500(fontSize: 12, fontColor: AppColors.red)),
            ],
          ).paddingOnly(right: 19),
          Text(_hhmm(time), style: AppFontStyle.fontStyleW500(fontSize: 9, fontColor: AppColors.darkPurple)).paddingOnly(top: Get.height * 0.06),
        ],
      ),
    );
  }
}

class _Avatar extends StatelessWidget {
  final String image;
  const _Avatar({required this.image});
  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(shape: BoxShape.circle, color: AppColors.grey.withValues(alpha: 0.5)),
      child: Container(
        height: 36,
        width: 36,
        decoration: BoxDecoration(border: Border.all(color: AppColors.white, width: 1), shape: BoxShape.circle),
        child: ClipOval(child: CustomProfileImage(image: image)),
      ).paddingAll(1),
    );
  }
}

// --------------------- Full screen image (pinch zoom) ---------------------
class FullScreenImageView extends StatelessWidget {
  final String imageUrl;
  const FullScreenImageView({super.key, required this.imageUrl});

  bool get _isUrl {
    final uri = Uri.tryParse(imageUrl);
    return uri != null && (uri.scheme == 'http' || uri.scheme == 'https');
  }

  @override
  Widget build(BuildContext context) {
    return DismissiblePage(
      direction: DismissiblePageDismissDirection.down,
      onDismissed: () => Get.back(),
      isFullScreen: true,
      child: Scaffold(
        backgroundColor: Colors.black,
        body: Stack(
          children: [
            Center(
              child: InteractiveViewer(
                child: _isUrl
                    ? Image.network(
                        imageUrl,
                        fit: BoxFit.contain,
                        loadingBuilder: (c, w, p) => p == null ? w : const SizedBox(width: 36, height: 36, child: CircularProgressIndicator()),
                        errorBuilder: (_, __, ___) => const Icon(Icons.broken_image_outlined, color: Colors.white70, size: 48),
                      )
                    : Image.file(
                        File(imageUrl),
                        fit: BoxFit.contain,
                        errorBuilder: (_, __, ___) => const Icon(Icons.broken_image_outlined, color: Colors.white70, size: 48),
                      ),
              ),
            ),
            Positioned(
              top: 40,
              right: 20,
              child: GestureDetector(
                onTap: () => Get.back(),
                child: const CircleAvatar(
                  backgroundColor: Colors.black54,
                  child: Icon(Icons.close, color: Colors.white),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// --------------------- Helpers ---------------------
class _Ids {
  static const idList = 'id_list';
  static const idRecordHud = 'id_record_hud';
}

void _showImagePickerSheet({
  required VoidCallback onGallery,
  required VoidCallback onCamera,
}) {
  showModalBottomSheet(
    context: Get.context!,
    builder: (_) => SafeArea(
      child: Wrap(
        children: [
          ListTile(
            leading: const Icon(Icons.photo),
            title: const Text('Pick from Gallery'),
            onTap: () {
              Get.back();
              onGallery();
            },
          ),
          ListTile(
            leading: const Icon(Icons.camera_alt),
            title: const Text('Take a Photo'),
            onTap: () {
              Get.back();
              onCamera();
            },
          ),
        ],
      ),
    ),
  );
}

/// single short buzz (Android amplitude support hoy to crisp, iOS ma haptic)
Future<void> appBuzz({int ms = 40, int amp = 180}) async {
  try {
    if ((await Vibration.hasVibrator()) == true) {
      final hasAmp = await Vibration.hasAmplitudeControl() ?? false;
      if (hasAmp) {
        await Vibration.vibrate(duration: ms, amplitude: amp);
      } else {
        await Vibration.vibrate(duration: ms);
      }
    } else {
      HapticFeedback.selectionClick();
    }
  } catch (_) {
    HapticFeedback.selectionClick();
  }
}

Future<void> _buzz([int ms = 40]) async {
  try {
    if ((await Vibration.hasVibrator()) == true) {
      // amplitude 1..255 (Android); iOS ignore kare — koi error nathi
      await Vibration.vibrate(duration: ms, amplitude: 128);
    } else {
      HapticFeedback.mediumImpact();
    }
  } catch (_) {
    HapticFeedback.mediumImpact();
  }
}
