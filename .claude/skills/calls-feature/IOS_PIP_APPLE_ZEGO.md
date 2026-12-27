# توازن · الشباك العائم (PiP) لمكالمات الفيديو على iPhone

19 نوفمبر 2026
الموضوع: محتاجين نطلب إيه من Apple، ومن Zego، وإيه اللي بيتعمل في التطبيق

---

## الخلاصة

| السؤال | الإجابة |
|---|---|
| محتاجين نطلب حاجة من Apple؟ | **لأ.** مفيش صلاحية (entitlement) محتاجين نطلبها عشان الشباك العائم يعرض فيديو الطرف التاني |
| صلاحية «الكاميرا أثناء تعدد المهام» (`multitasking-camera-access`)؟ | Apple **ألغتها (deprecated)**، ومتاحة بس للتطبيقات اللي فيها `voip`. **مانطلبهاش** |
| الطرف التاني هيشوف كاميرا المستخدم وهو بره التطبيق؟ | **لأ حاليًا.** Zego بيقول إن الكاميرا ما بتتسجلش في الخلفية، والصوت بيكمل عادي. ده قيد من Zego مش من Apple |
| محتاجين نغيّر حاجة في حساب Apple Developer؟ | لأ. خاصية Background Modes ← Audio, AirPlay, and Picture in Picture **مفعّلة أصلًا** (`audio` في `Info.plist`) |
| محتاجين حاجة من الباك؟ | لأ |

---

## 1) ليه مش محتاجين Apple

من توثيق Apple للخاصية `AVCaptureSession.isMultitaskingCameraAccessSupported`:

- الخاصية بتبقى `true` في حالة من دول:
  1. iPad بيدعم Stage Manager ومتوصّل بشاشة خارجية
  2. التطبيق مبني بـ iOS 18 SDK أو أحدث وفيه `voip` في `UIBackgroundModes`
  3. التطبيق عنده entitlement `com.apple.developer.avfoundation.multitasking-camera-access`
- مهندس من Apple (DTS) قال في المنتدى إن الـ entitlement ده **deprecated**، و«استخدامه مقصور على التطبيقات اللي بتستخدم `voip` في `UIBackgroundModes`».

**يعني إيه بالنسبة لنا:**
- **عرض فيديو الطرف التاني في الشباك العائم** (`AVPictureInPictureController` + `AVPictureInPictureVideoCallViewController`): متاح من iOS 15، ومحتاج بس background mode `audio`، وده موجود. **مش محتاج أي موافقة من Apple.**
- **كاميرا المستخدم نفسه في الخلفية:** محتاجة `voip`. وApple بترفض `voip` في المراجعة (Guideline 2.5.4) لو التطبيق ما بيستخدمش VoIP حقيقي، يعني مكالمات واردة بـ PushKit. إحنا معندناش ده دلوقتي، **فمش هنضيف `voip`.**

> لو عايزين كاميرا المستخدم تشتغل في الخلفية بعدين، المسار هيبقى: مكالمات واردة حقيقية بـ PushKit + CallKit ← نضيف `voip` ← Zego يدعم `isMultitaskingCameraAccessEnabled` (البند 3). من غير ما نطلب أي حاجة من Apple.

---

## 2) اللي بيتعمل في التطبيق (من غير أي طلب خارجي)

**المستخدم هيشوف:**
1. وهو في مكالمة فيديو، يضغط Home أو يروح لتطبيق تاني ← يظهر شباك عائم فيه فيديو الطرف التاني.
2. يضغط على الشباك ← يرجع للمكالمة.
3. يقفل الشباك بعلامة X ← يخرج من المكالمة على جهازه بس، والجلسة ما بتتقفلش (نفس سلوك Android).
4. المكالمة تخلص ← الشباك يقفل لوحده.
5. الصوت شغال في الاتجاهين طول الوقت. كاميرا المستخدم بتقف لحد ما يرجع للتطبيق.

**تقنيًا:**
- Dart: `enableCustomVideoRender` بنوع `CVPixelBuffer` ومعاه `enableEngineRender: true`، عشان الفيديو الحالي جوه التطبيق يفضل زي ما هو. ده على iOS بس.
- Swift: بنستقبل فريمات الطرف التاني من `onRemoteVideoFrameCVPixelBuffer` ← `CMSampleBuffer` ← `AVSampleBufferDisplayLayer` ← `AVPictureInPictureController`.
- `liveroom.video.enable_ios_multitask` (API تجريبي من Zego): بيتفعّل أول ما الشباك يبدأ، عشان فك الفيديو يكمل في الخلفية.
- بيحتاج iOS 15 أو أحدث، وجهاز حقيقي. **الشباك العائم مابيشتغلش على الـ Simulator.**

---

## 3) المطلوب من Zego (اختياري — بس لو عايزين كاميرا المستخدم في الخلفية)

**ابعتوه لـ:** دعم ZEGOCLOUD من لوحة التحكم (ZEGOCLOUD Console ← Support / Ticket)، أو لمدير الحساب لو عندكم واحد.

**الرسالة (إنجليزي):**

```text
Subject: iOS – local camera capture while in Picture-in-Picture (multitasking camera access)

Hello ZEGOCLOUD team,

We use ZegoExpressEngine (Flutter plugin zego_express_engine 3.25.0) for 1:1 video
calls on iOS. We implemented system Picture-in-Picture following your guide
"Minimize the live streaming window" (custom video render with CVPixelBuffer +
AVPictureInPictureController, and the experimental API
liveroom.video.enable_ios_multitask).

Remote video in PiP works as documented. Your guide states that publishing
(local camera capture) is not supported in the background.

Questions:
1. Does the SDK support setting AVCaptureSession.isMultitaskingCameraAccessEnabled
   on its internal capture session, so the local camera keeps publishing while the
   app shows PiP (iOS 16+ / apps linked against iOS 18 with the voip background mode)?
   If yes, which API or experimental method enables it?
2. If not, is it on your roadmap, and is there a recommended workaround
   (for example custom video capture with our own AVCaptureSession)?
3. Any recommended settings for enable_ios_multitask (when to enable/disable)
   to avoid black frames when PiP starts or stops?

App: Tawazon (iOS, Flutter). SDK: zego_express_engine 3.25.0.

Thank you.
```

---

## 4) قبل رفع النسخة على App Store

**Review Notes في App Store Connect** (App Information ← App Review Information ← Notes):

```text
Tawazon provides scheduled 1:1 audio/video counseling sessions between
beneficiaries and licensed specialists.

Background audio + Picture in Picture: during an active session the app keeps
the call audio running in the background (UIBackgroundModes: audio) and shows the
remote participant's video in a system Picture-in-Picture window
(AVPictureInPictureVideoCallViewController). This only happens while a call is
active, and stops as soon as the call ends.

CallKit is used to report the ongoing outgoing call to the system.

To test: sign in with the demo account below, open the scheduled session in
"Sessions", tap "Join", then press Home to see Picture in Picture.
Demo account: <ضيفوا الحساب التجريبي هنا>
```

**نقطة CallKit والصين:** Apple بترفض التطبيقات اللي بتستخدم CallKit لو متاحة في متجر الصين. تأكدوا إن **China mainland مش ضمن دول الإتاحة** في App Store Connect (Pricing and Availability).

---

## 5) خطوات التجربة على جهاز حقيقي (iOS 15+)

| # | الخطوة | المتوقع |
|---|---|---|
| 1 | ادخل مكالمة فيديو والطرف التاني فاتح الكاميرا، واضغط Home | يظهر شباك عائم فيه فيديو الطرف التاني |
| 2 | اتكلم من الشباك | الصوت شغال في الاتجاهين |
| 3 | اضغط على الشباك | ترجع للمكالمة، والفيديو والكاميرا يكملوا |
| 4 | اقفل الشباك بعلامة X | تخرج من المكالمة على الجهاز ده، والطرف التاني يفضل في الجلسة، وتقدر تنضم تاني |
| 5 | الطرف التاني يقفل الجلسة وأنت في الشباك | الشباك يقفل لوحده |
| 6 | يجيلك اتصال عادي وتختار End & Accept | تخرج من المكالمة، والجلسة ما بتتقفلش |
| 7 | جرّب على iPhone قديم بـ iOS 15 و iPhone حديث بـ iOS 18+ | نفس السلوك |

---

## مراجع

- [Apple — isMultitaskingCameraAccessSupported](https://developer.apple.com/documentation/avfoundation/avcapturesession/ismultitaskingcameraaccesssupported)
- [Apple Developer Forums — multitasking camera access on iPhone without VoIP](https://developer.apple.com/forums/thread/855269)
- [ZEGOCLOUD — Minimize the live streaming window (iOS)](https://www.zegocloud.com/docs/live-streaming-ios-swift/best-practice/minimize-the-live-streaming-window)
