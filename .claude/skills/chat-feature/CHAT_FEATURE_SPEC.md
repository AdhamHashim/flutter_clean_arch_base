# مواصفات الشات (Chat Feature Spec) — نسخة Resaala المرجعية

> **الغرض:** المرجع الكامل لفيتشر الشات في تطبيق رسالة (عميل + موظف)، بالتصميم والسلوك والـ API بالتفصيل،
> عشان يتستخدم **كـ default** في أي مشروع جاي. كل رقم في الملف ده مأخوذ من الكود الفعلي (commit `e407bf8`،
> 2026-10-12)، مش من الذاكرة.
>
> **طريقة الاستخدام في مشروع جديد:** ادّي الملف ده لـ Claude وقول له: "نفّذ الشات حسب `CHAT_FEATURE_SPEC.md`
> بالظبط، وغيّر بس الـ endpoints والألوان والنصوص حسب المشروع". القسم الأخير فيه checklist للنقل.

---

## الفهرس

1. [نظرة عامة والمعمارية](#1-نظرة-عامة-والمعمارية)
2. [نموذج البيانات](#2-نموذج-البيانات)
3. [محرك المحادثة (ChatThreadCubit)](#3-محرك-المحادثة-chatthreadcubit)
4. [الـ Realtime (SignalR hubs)](#4-الـ-realtime-signalr-hubs)
5. [الـ REST API](#5-الـ-rest-api)
6. [التصميم: الـ tokens](#6-التصميم-الـ-tokens)
7. [شاشة المحادثة: التخطيط العام](#7-شاشة-المحادثة-التخطيط-العام)
8. [الفقاعة (Bubble) بالتفصيل](#8-الفقاعة-bubble-بالتفصيل)
9. [الصور: إرسال صورة + نص في رسالة واحدة](#9-الصور-إرسال-صورة--نص-في-رسالة-واحدة)
10. [الرد على الرسائل (Reply)](#10-الرد-على-الرسائل-reply)
11. [تسجيل الرسائل الصوتية (Record)](#11-تسجيل-الرسائل-الصوتية-record)
12. [تشغيل الرسائل الصوتية (Playback)](#12-تشغيل-الرسائل-الصوتية-playback)
13. [الـ Composer (خانة الكتابة)](#13-الـ-composer-خانة-الكتابة)
14. [قائمة الرسائل: الأيام، التاريخ العائم، النزول لآخر رسالة](#14-قائمة-الرسائل-الأيام-التاريخ-العائم-النزول-لآخر-رسالة)
15. [بدء محادثة جديدة](#15-بدء-محادثة-جديدة)
16. [ميزات الموظف: ملاحظة داخلية، تعيين، تحويل](#16-ميزات-الموظف-ملاحظة-داخلية-تعيين-تحويل)
17. [هيدر المحادثة: المفضلة وكتم الإشعارات](#17-هيدر-المحادثة-المفضلة-وكتم-الإشعارات)
18. [عرض المحادثة في الرئيسية (Conversation row)](#18-عرض-المحادثة-في-الرئيسية-conversation-row)
19. [الحالات: تحميل، فاضي، خطأ، أوفلاين](#19-الحالات-تحميل-فاضي-خطأ-أوفلاين)
20. [النصوص AR / EN](#20-النصوص-ar--en)
21. [الصلاحيات والإعدادات الأصلية](#21-الصلاحيات-والإعدادات-الأصلية)
22. [قواعد RTL والإتاحة (Accessibility)](#22-قواعد-rtl-والإتاحة-accessibility)
23. [الاختبارات](#23-الاختبارات)
24. [قيود معروفة ومتطلبات الباك-إند](#24-قيود-معروفة-ومتطلبات-الباك-إند)
25. [Checklist النقل لمشروع جديد](#25-checklist-النقل-لمشروع-جديد)

---

## 1) نظرة عامة والمعمارية

### الشاتات الموجودة

| الشات | مين بيكلم مين | الشاشة | الـ Cubit | صوت | Typing | Hub |
|---|---|---|---|---|---|---|
| شات العميل | عميل ↔ شركة | `ClientChatScreen` | `ClientChatCubit` | ✅ | ✅ | `/hubs/conversation` |
| شات الموظف مع العميل | موظف ↔ عميل | `EmployeeCustomerChatScreen` | `EmployeeCustomerChatCubit` | ✅ | ✅ | `/hubs/employee-conversation` |
| شات الزملاء | موظف ↔ موظف | `EmployeeStaffChatScreen` | `EmployeeStaffChatCubit` | ❌ | ❌ | `/hubs/staff-conversation` |

الملاحظة الداخلية (Internal note) بتكون نص أو صورة بس، من غير صوت.

### الفكرة الأساسية

**محرك واحد مشترك + واجهة واحدة مشتركة**، وكل شات بيوفّر بس الـ REST والـ hub بتوعه.

```
lib/src/features/common/chat_ui/            ← الجزء المشترك (يتنقل كما هو)
├── domain/entities/
│   ├── chat_message.dart                   ChatMessage, ChatReplyRef, ChatPage, ChatOutgoing,
│   │                                       ChatAttachment, ChatTimelineCard, ChatThreadHeader
│   └── chat_realtime.dart                  ChatRealtimeChannel + الأحداث + ChatConnectionStatus
├── data/
│   ├── hub_chat_channel.dart               HubChatChannel (أساس الـ SignalR) + HubPayload + ChatHubFactory
│   ├── chat_page_parser.dart               parseChatPage (الـ envelope)
│   ├── chat_upload.dart                    chatImagePart, chatVoiceFields, chatUploadedUrl, chatSentMessageId
│   └── voice_module.dart                   تسجيل VoiceEngine / VoiceRecorder في الـ DI
└── presentation/
    ├── cubits/chat_thread_cubit.dart       المحرك (history, send, retry, read, typing, realtime, lifecycle)
    ├── cubits/chat_thread_state.dart
    ├── widgets/
    │   ├── chat_thread_view.dart           الشاشة كاملة (header + banner + list + composer)
    │   ├── chat_message_list.dart          القائمة المقلوبة + الأيام + التاريخ العائم + القفز للأصل
    │   ├── chat_bubble.dart                الفقاعة + الوقت/العلامات + الصورة + الملف
    │   ├── chat_reply.dart                 السحب للرد + الاقتباس + شريط الرد
    │   ├── chat_composer.dart              خانة الكتابة + زر الإرسال/المايك
    │   ├── chat_image_caption_screen.dart  معاينة الصورة + التعليق قبل الإرسال
    │   ├── chat_dividers.dart              فاصل اليوم + "يكتب الآن" + بانر الاتصال + التاريخ العائم
    │   ├── chat_header.dart                الهيدر + أزرار الهيدر
    │   ├── chat_timeline_card.dart         كروت العروض والرسائل العامة (عميل)
    │   ├── chat_promo_banner.dart          شكل كارت العرض
    │   ├── chat_linkified_text.dart        الروابط القابلة للضغط
    │   └── chat_formatters.dart            تنسيق الوقت/اليوم/المعاينة
    └── voice/
        ├── voice_record_controller.dart    منطق التسجيل (الحالات والإيماءات)
        ├── voice_composer_controls.dart    زر المايك + شريط التسجيل + القفل
        ├── chat_voice_note.dart            الرسالة الصوتية جوه الفقاعة
        ├── chat_voice_scope.dart           إدارة المقاطع + التشغيل التلقائي للي بعدها
        └── voice_waveform.dart             رسم الموجة + السحب للتقديم

packages/app_voice/                          ← باكدج منفصل (التسجيل والتشغيل الأصلي)
├── voice_recorder.dart                     WaveformVoiceRecorder (audio_waveforms)
├── voice_clip.dart                         VoiceEngine / VoiceClip + الكاش + voiceCacheKey
├── voice_audio_session.dart                جلسة صوت واحدة للتسجيل والتشغيل (iOS)
└── waveform.dart                           Waveform.bars (40 عمود)

lib/src/features/client/chat/               ← شات العميل (REST + hub + cubits + الشاشة)
lib/src/features/client/companies/          ← بدء محادثة (بحث الشركات → القسم → إنشاء)
lib/src/features/employee/customer_chat/    ← شات الموظف مع العميل (تعيين، تحويل، ملاحظة داخلية)
lib/src/features/employee/staff_chat/       ← شات الزملاء + دليل الموظفين
```

### الـ Stack

- Flutter, `flutter_bloc` (Cubit), `injectable` / `get_it`, `easy_localization`, `dartz` (Either).
- `app_realtime` (SignalR) للـ hubs.
- `audio_waveforms` ^2.0.2 للتسجيل والتشغيل واستخراج الموجة.
- `audio_session` ^0.2.4، `flutter_cache_manager` ^3.4.1، `path_provider`.
- `url_launcher` للروابط، و`uuid` للـ `clientMessageId`.

### العقد اللي كل شات لازم ينفّذه (abstract members في `ChatThreadCubit`)

```dart
Future<Either<Failure, ChatPage>> fetchPage(String? cursor);     // null = أحدث صفحة
Future<Either<Failure, int>> postMessage(ChatOutgoing message);  // يرجّع messageId
Future<Either<Failure, String>> uploadImage(String filePath);    // يرجّع URL
bool get supportsVoice => false;
Future<Either<Failure, String>> uploadVoice(String filePath, int durationSeconds);
Future<Either<Failure, Unit>> postRead(int? upToMessageId);
ChatRealtimeChannel createChannel();
bool get supportsTyping => true;
bool acceptsIncoming(ChatMessage message) => true;  // فلترة رسايل الـ hub
```

كل شات بيعمل `start(...)`، يحفظ الـ ids، وبعدين ينادي `begin()` مرة واحدة.

---

## 2) نموذج البيانات

### `ChatMessage`

| الحقل | النوع | المعنى |
|---|---|---|
| `localId` | String (مطلوب) | uuid للرسالة المتفائلة، أو `srv:<id>` لرسالة السيرفر، أو `tl:<key>` لكارت |
| `id` | int? | الـ `messageId` من السيرفر (null طول ما الرسالة لسه بتتبعت) |
| `author` | `ChatAuthor` | `me` / `customer` / `staff` |
| `sentAt` | DateTime | UTC من السيرفر |
| `senderId`, `senderName` | String? | للزملاء في شات الموظف |
| `text` | String? | النص أو التعليق على الصورة |
| `attachmentUrl` | String? | رابط المرفق بعد الرفع |
| `attachmentKind` | `image` / `voice` / null | من الـ API؛ لو null بيتخمّن من امتداد الملف |
| `attachmentDuration` | Duration? | مدة الصوت (`attachmentDurationSeconds`) |
| `localWaveform` | List<double>? | الموجة اللي اتسجلت محليًا (تظهر لحد ما الملف يتحلل) |
| `localAttachmentPath` | String? | الصورة أو الصوت قبل الرفع |
| `status` | `sending` / `sent` / `read` / `failed` | لرسايلي بس |
| `isInternalNote` | bool | ملاحظة داخلية (للموظف) |
| `timelineKey` | String? | `timelineItemKey` في تايم لاين العميل |
| `card` | `ChatTimelineCard`? | عرض أو رسالة عامة بدل الفقاعة |
| `replyTo` | `ChatReplyRef`? | الرسالة اللي بيرد عليها |

**Getters مهمة:**

- `isMine`: `author == me`.
- `serverKey`: `id:<id>` أو `tl:<key>`، ويُستخدم لمنع التكرار.
- `hasText`: النص بعد trim مش فاضي.
- `isVoice`: فيه مرفق و`attachmentKind == voice`.
- `hasImage`: مش صوت، وفيه ملف محلي أو رابط امتداده صورة أو من غير امتداد.
  - امتدادات الصور: jpg, jpeg, png, gif, webp, heic, heif, bmp.
- `hasFile`: مرفق مش صورة ومش صوت، ويظهر كـ file chip.
- `isEmpty`: مفيش نص ولا مرفق ولا كارت، ويظهر كـ "هذه الرسالة غير متاحة".
- `canBeRepliedTo`: `!isEmpty && status != failed`.

**امتدادات الصوت** (لو `attachmentKind` مش موجود): m4a, mp4a, aac, mp3, ogg, oga, opus, webm, wav.

### `ChatReplyRef` (الاقتباس)

- الحقول: `messageId`، `localId`، `timelineKey` (لو بيرد على كارت)، `author`، `senderName`، `text`، `attachmentUrl`، `localAttachmentPath`، `attachmentKind`، `attachmentDuration`.
- `ChatReplyRef.of(message)`: صورة لحظية من الرسالة. الكارت بيقتبس صورته المصغرة.
- `isResolved`: فيه بيانات للعرض. لو جه من السيرفر `replyToMessageId` بس، القائمة بتدوّر على الرسالة الأصلية المحمّلة وتملاه منها.
- `parse(replyTo, replyToMessageId:, author:)`: بيقرا `{messageId|id, senderName, content, attachmentUrl, attachmentKind, attachmentDurationSeconds}`.

### `ChatPage`

`items` (الأحدث أولًا)، `nextCursor`، `hasMore`، `header`، و`peerLastReadMessageId` (بيرجّع ✓✓ عند التحميل).

### `ChatOutgoing` (body الإرسال)

```json
{
  "content": "النص (لو موجود)",
  "attachmentUrl": "…", "attachmentKind": "image|voice", "attachmentDurationSeconds": 12,
  "replyToMessageId": 123, "replyToTimelineItemKey": "offer:5",
  "isInternalNote": false,          // شات الموظف بس
  "clientMessageId": "uuid-v4"
}
```

- `attachmentKind` و`attachmentDurationSeconds` بيتبعتوا بس مع `attachmentUrl`.
- الـ reply fields بيتبعتوا بس لو `AppConfig.messageReplyApi` (`--dart-define=MESSAGE_REPLY_API=true`).

---

## 3) محرك المحادثة (ChatThreadCubit)

### التوقيتات (`ChatThreadTimings`)

| الإعداد | القيمة | الاستخدام |
|---|---|---|
| `typingThrottle` | 3 ث | `Typing(true)` مرة كحد أقصى كل 3 ث |
| `typingIdle` | 4 ث | `Typing(false)` بعد 4 ث من غير كتابة |
| `peerTypingTimeout` | 8 ث | إخفاء "يكتب الآن" لو مجاش `false` |
| `markReadDebounce` | 700 مللي | تجميع طلبات القراءة |
| `fallbackPoll` | 20 ث | تحديث REST لو الـ realtime مش شغال |
| `maxFallbackPoll` | 2 د | أقصى مدة (20 → 40 → 80 → 120 ث مع كل فشل، وترجع 20 بعد نجاح) |
| `catchUpMinInterval` | 5 ث | أقل فاصل بين طلبات التحديث بعد إعادة الاتصال |
| `catchUpStaleAfter` | 10 ث | أول اتصال يعمل catch-up بس لو التحميل الأول أقدم من كده |
| `threadUpdateSettle` | 1.5 ث | حدث "المحادثة اتغيرت" يحدّث بس لو مفيش رسالة وصلت في الفترة دي |

### الـ State (`ChatThreadState`)

- الحالة والرسايل:
  - `status`: `initial` / `loading` / `ready` / `failure`.
  - `messages`: الأحدث أولًا، و`index 0` تحت.
  - `failure`.
- التحميل الأقدم: `hasMore`، `loadingOlder`، `olderFailed`.
- الاتصال والكتابة: `connection`، `peerTyping`، `peerTypingName`.
- المحادثة نفسها: `header`، و`routedAway` (المحادثة اتحولت لغيري، فالكتابة بتتقفل).
- `notice`: toast مرة واحدة، و`seq` بيخلّي الإشعارين المتشابهين مختلفين.
- `replyTo`: الرسالة اللي الـ composer بيرد عليها.

### التحميل والـ paging

1. `begin()`:
   - بيعمل الـ channel، ويشترك في الحالة والأحداث، ويعمل `open()` من غير ما يستنى.
   - بعدين بيحمّل أحدث صفحة.
2. لما التحميل ينجح:
   - بيدمج الرسايل المحلية اللي لسه مش على السيرفر مع الصفحة.
   - بيطبّق `peerLastReadMessageId`، يعني رسايلي لحد الـ id ده تبقى ✓✓.
   - بيعمل mark read إجباري (`_markRead(force: true)`).
3. `loadOlder()` بيجيب الصفحة اللي بعد `nextCursor`، ويدمج بالـ `serverKey` من غير تكرار.
   - الأقدم بيتحمّل لما توصل لمسافة 320px من أعلى القائمة.
   - لو المحادثة قصيرة ومش مالية الشاشة، بيكمّل تحميل لحد ما تتملا.
4. `refreshLatest()`: بيجيب أحدث صفحة ويدمجها.
   - الطلبات المتزامنة بتتجمع في طلب واحد زيادة كحد أقصى.
   - لو الصفحة مفيهاش أي رسالة نعرفها وفيه صفحات تانية (الفجوة أكبر من صفحة)، بيبدأ الـ history من جديد.
5. الترتيب (`_sorted`): الرسايل المتفائلة فوق بالوقت المحلي، وبعدها رسايل السيرفر بالـ id تنازليًا. الكروت اللي من غير id بتترتب بالوقت.

### الإرسال (Optimistic)

- `sendText(text, {internalNote})`:
  - trim، والنص الفاضي بيتجاهل.
  - بيوقف الـ typing.
  - بيضيف رسالة `sending` فورًا بـ `localId = uuid`.
- `sendImage(path, {internalNote, caption})`: الصورة والتعليق **في رسالة واحدة**.
- `sendVoice(path, duration:, waveform:)`: لو المدة أقل من ثانية الرسالة بتتجاهل، ولو أكتر من 300 ث بتتقص لـ 300.
- كل رسالة بتاخد الـ `replyTo` الحالي، وبعدها الـ reply بيتمسح من الـ composer.
- **الترتيب مضمون:** الإرسال بيمشي في سلسلة (`_sendChain`)، فكل رسالة بتستنى اللي قبلها.
- `_deliver`:
  1. لو فيه ملف محلي ومفيش URL، بيرفعه الأول (صورة أو صوت). لو الرفع فشل، الرسالة بتبقى `failed`.
  2. بعدين `postMessage` بالـ `clientMessageId = localId`.
  3. لو نجح:
     - الرسالة بتاخد الـ `id`، وحالتها `sent`، أو `read` لو الطرف التاني قرأ لحد الـ id ده.
     - بعدها **mark read لحد أحدث رسالة** (رسالتي مش المفروض تتحسب غير مقروءة عندي).
  4. لو الـ hub جاب نفس الرسالة قبل رد الـ REST، بتفضل نسخة واحدة، وبنحتفظ بالاقتباس اللي الجهاز عارفه.
- الفشل: الرسالة بتبقى `failed` + toast برسالة الخطأ. الإلغاء (`CancelledFailure`) مفيهوش toast.
- `retrySend(localId)`: نفس الـ `clientMessageId`، فالسيرفر يقدر يمنع التكرار.
- `discard(localId)`: بيمسح الرسالة الفاشلة بس.

### منع التكرار (REST ↔ hub)

- كل رسالة واصلة ليها `serverKey`، ولو موجود قبل كده بتتجاهل.
- رسالتي اللي رجعت من الـ hub قبل رد الـ REST بتتربط بالرسالة المتفائلة المطابقة:
  - نفس النص ونفس الـ URL.
  - حالتها `sending` ومن غير id.
  - مش بتضيف رسالة جديدة.

### القراءة (Read receipts)

- **أنا بقرأ:**
  - `postRead(newest)`، حيث `newest` أكبر id على السيرفر، **رسايلي ضمنه**.
  - بيتبعت:
    - عند الفتح (إجباري).
    - بعد كل رسالة واردة (debounce 700 مللي).
    - بعد كل إرسال ناجح.
    - بعد كل refresh.
  - مش بيتبعت والتطبيق في الخلفية.
  - العميل: `POST conversations/{id}/read` من غير id، يعني "كله".
  - الموظف مع العميل: `{messageId}`.
  - الزملاء: من غير id.
- **الطرف التاني قرأ:**
  - حدث `ChatPeerRead(lastReadMessageId)`: كل رسايلي `sent` اللي الـ id بتاعها أقل أو يساوي الرقم ده تبقى `read` (✓✓ أزرق).
  - لو الرقم null، كل رسايلي تبقى مقروءة.
  - الحد بيزيد بس، عمره ما يقل.

### الكتابة (Typing)

- `composerChanged(text)` بيتنادى مع كل تغيير في الكتابة.
  - لو النص فاضي: `Typing(false)`.
  - لو الاتصال مش `online`: مفيش إرسال.
  - غير كده: `Typing(true)` مرة كل 3 ث، و`Typing(false)` بعد 4 ث من غير كتابة، أو عند الإرسال، أو عند قفل الشاشة (timeout ثانيتين).
- "يكتب الآن" عند الطرف التاني:
  - بيختفي بعد 8 ث، أو لما رسالة منه توصل، أو لما الاتصال يقع.
- الأخطاء بتتبلع (best effort).

### دورة الحياة (Lifecycle)

- `appHidden()` (التطبيق راح الخلفية)، أو `routeCovered()` (صفحة كاملة اتفتحت فوق الشات):
  - بيوقف الـ typing والـ polling والـ catch-up والـ mark read.
  - بيعمل `suspend` للـ hub (leave + stop).
- `appResumed()` (بس لو كان فيه hide فعلًا)، أو `routeUncovered()`:
  - بيفتح الـ hub تاني، ويعمل catch-up **واحد** مع أول نتيجة اتصال.
- الـ bottom sheet أو الـ dialog فوق الشات **مش** بيقفلوا الـ hub. الصفحة الكاملة (`PageRoute`) بس هي اللي بتقفله.
- `AppLifecycleListener(onHide, onResume)`: الـ resume من غير hide قبله بيتجاهل (iOS بيبعته عند التشغيل وعند حوارات الصلاحيات).

### حالات الاتصال والبانر

| `ChatConnectionStatus` | البانر | الـ polling |
|---|---|---|
| `connecting` | لا شيء | لا |
| `online` | لا شيء | لا |
| `reconnecting` | info: "جاري إعادة الاتصال…" | لا |
| `offline` | warning: "أنت غير متصل بالإنترنت حالياً" | نعم (20 ث ↑) |
| `unavailable` | info: "التحديث المباشر غير متاح، يتم تحديث الرسائل تلقائياً" | نعم |

- الرجوع لـ `online` بعد ما كان online قبل كده = catch-up (REST) يجيب اللي فاتك.

---

## 4) الـ Realtime (SignalR hubs)

### `HubChatChannel` (الأساس)

- `open()`:
  - لو `canConnect == false`، الحالة بتبقى `unavailable`.
  - غير كده: `bindEvents()`، والـ join بيتسجّل في `addConnectedHandler`، وبعدين `hub.start()`.
- الحالة بتبقى `online` **بس بعد نجاح الـ join**. لو الـ join فشل، الحالة بتبقى `unavailable`، وده بيشغّل الـ polling.
- الـ join بيتعمل **بعد كل reconnect**.
- `suspend()`: leave (timeout 3 ث) + `hub.stop()`، والقناة بتفضل صالحة.
- `close()`: leave + dispose، ودي نهائية.
- `invokeWhenJoined(method, args)`: بينفّذ بس لو joined.
- الـ token بييجي من `DioClient().freshAccessToken()`، اللي بيجدد الجلسة لو قربت تنتهي.
- `HubPayload`:
  - قراءة المفاتيح case-insensitive (الـ hub ممكن يبعت PascalCase).
  - `date()`: **الوقت اللي من غير zone بيتقرا UTC** (بيتضاف له `Z`).
  - `sameId()` بيقارن case-insensitive.

### شات العميل: `/hubs/conversation`

| الاتجاه | الاسم | التفاصيل |
|---|---|---|
| invoke | `JoinConversation(conversationId, companyId ?? 0)` | **لازم arg تاني** حتى لو السيرفر بيتجاهله (طلب بـ arg واحد اترفض) |
| invoke | `Typing(conversationId, isTyping)` | |
| on | `TimelineItemReceived` | رسالة أو عرض أو رسالة عامة → `CustomerTimelineModel.fromJson` |
| on | `MessagesRead` | `{conversationId, lastReadMessageId}` |
| on | `UserTyping` | `{conversationId, isTyping, userName}` |

مفيش `LeaveConversation` ومفيش `MessageReceived` للعميل.

### شات الموظف مع العميل: `/hubs/employee-conversation`

| الاتجاه | الاسم | التفاصيل |
|---|---|---|
| invoke | `JoinConversation(conversationId)` / `LeaveConversation(conversationId)` | |
| invoke | `Typing(conversationId, isTyping)` | |
| on | `MessageReceived` | `{conversationId, messageId, content, senderId, isInternalNote, sentAt, attachmentUrl}`، **من غير senderName** |
| on | `ConversationListChanged` | `ChatThreadUpdated`، وبيعمل refresh بعد 1.5 ث لو مفيش رسالة وصلت |
| on | `ConversationRoutedAway` | المحادثة اتحولت، فالكتابة بتتقفل + toast |
| on | `MessagesRead` | لو `readerName` موجود، ده زميل وبيتجاهل. العلامات بتتغير بقراءة العميل بس |
| on | `UserTyping` | بيتجاهل لو `userId == selfId` |

- رسالة من زميل اسمه مش معروف لسه، أو الـ customerId مش معروف، بتبقى `ChatMessageHint` وبيتعمل REST refresh.
- الـ payload القديم الـ positional `(messageId, …)` بيتعامل كـ hint.

### شات الزملاء: `/hubs/staff-conversation`

- `JoinStaffConversation(id)` و`LeaveStaffConversation(id)`.
- `StaffMessageReceived`: رسايل المحادثة دي بس.
- مفيش typing ولا read في الـ hub (القراءة REST).

---

## 5) الـ REST API

كل الـ endpoints relative على `baseUrl`. الـ envelope:

```json
{ "data": [...] | { "header": {...}, "items": [...], "peerLastReadMessageId": 120 },
  "pagination": { "nextCursor": "…", "hasMore": true } }
```

- لو `pagination` مش موجودة، دي آخر صفحة.
- `peerLastReadMessageId` بييجي في `data` (العميل) أو في `data.header` (الموظف والزملاء).

### العميل

| Method | Endpoint | Body / Query | Response |
|---|---|---|---|
| GET | `conversations/{id}/timeline` | `cursor?` | تايم لاين مختلط (شات + عروض + رسائل عامة) |
| POST | `conversations/{id}/messages` | `ChatOutgoing` | `data.messageId` |
| POST | `conversations/{id}/attachments` | multipart `file` (صورة) | `data.url` |
| POST | `conversations/{id}/attachments` | multipart `file` (m4a) + `durationSeconds` | `data.url` |
| POST | `conversations/{id}/read` | — | — |
| POST / DELETE | `conversations/{id}/mute` | — | كتم أو إلغاء كتم |
| POST / DELETE | `favorites/{conversationId}` | — | مفضلة |
| GET | `favorites` | `cursor?` | `data[].conversationId` |
| GET | `companies?q=` | — | بحث الشركات |
| GET | `companies/{id}`، `companies/{id}/departments` | — | تفاصيل الشركة + الأقسام |
| POST | `conversations` | `{companyId, departmentId?}` | `data.conversationId` (get-or-create) |

**عنصر التايم لاين** (`CustomerTimelineItemDto`، والـ hub بيسمي المفتاح `itemKey`):

```
{timelineItemKey, kind, sortAt, isFromCustomer, isPromotional, preview?, thumbnailUrl?, mediaCount?,
 chat?{messageId, content?, attachmentUrl?, attachmentKind?, attachmentDurationSeconds?, senderName?,
       replyTo?, replyToMessageId?},
 campaignOffer?{campaignId, mediaUrls, content?, openedAtUtc?},
 publicBroadcast?{companyPublicMessageId, content?, attachmentUrl?, openedAtUtc?}}
```

- `isFromCustomer = true`: الرسالة `me` (من وجهة نظر العميل).
- `preview` السيرفر لرسالة مرفق من غير نص (زي "رسالة صوتية") **مش** نص الرسالة.

### الموظف (مع العميل)

| Method | Endpoint | Body |
|---|---|---|
| GET | `employee/conversations/{id}/messages` | `cursor?`، `limit=30` (أقصى حد 50) |
| POST | `employee/conversations/{id}/messages` | `ChatOutgoing` + `isInternalNote` |
| POST | `employee/conversations/{id}/read` | `{messageId?}` |
| POST | `employee/conversations/{id}/assign` | — |
| POST | `employee/conversations/{id}/forward` | `{assigneeId}` **أو** `{toDepartmentId}` (واحد بس) |
| POST | `employee/file-uploads` | multipart (صورة أو صوت + `durationSeconds`) |
| GET | `employee/departments` | — |

- الـ header: `{customerId, customerName, departmentName, status, assignedToUserId, assignedToName}`.
- تحديد صاحب الرسالة:
  - `senderId == selfId`: رسالتي.
  - `senderId == customerId`، أو الـ customerId مش معروف: العميل.
  - أي حد تاني: زميل.

### الزملاء

| Method | Endpoint | Body |
|---|---|---|
| GET / POST | `employee/staff-conversations/{id}/messages` | `cursor?`، `limit=30` / `ChatOutgoing` |
| POST | `employee/staff-conversations/{id}/read` | — |
| POST | `employee/staff-conversations` | `{otherEmployeeId}` (get-or-create) |
| GET | `employee/directory` | `q?` (بحث الزملاء) |

### تفاصيل الرفع (`chat_upload.dart`)

- **الصورة:**
  - multipart `file`، والـ content-type `image/<jpeg|png|gif|webp|heic|bmp>` حسب الامتداد. الافتراضي jpeg.
  - أقصى حجم في الـ picker: **10MB** (`kChatMaxImageBytes`).
- **الصوت:**
  - multipart `file` بامتداد `.m4a` (لو مش موجود بيتضاف)، والـ content-type `audio/mp4`.
  - `durationSeconds` عدد صحيح من 1 لـ 300، مقرّب (`voiceSeconds`).
- كل الطلبات ليها `cancelKey`، عشان طلب "الأحدث" وطلب "الأقدم" ميلغوش بعض، وكل إرسال ليه مفتاحه.
- `normalizeArabicDigits: false` في الإرسال: الأرقام العربية في النص بتتبعت زي ما هي.

---

## 6) التصميم: الـ tokens

### الألوان (`AppColors`)

| Token | Hex | الاستخدام في الشات |
|---|---|---|
| `brand` | `#FF6B00` | فقاعتي، زر الإرسال والمايك، الاقتباس بتاعي، الـ highlight |
| `brandLight` | `#FFB581` | زر الإرسال وهو معطّل، أيقونة الشات الفاضي |
| `brandDark` | `#E05E00` | الروابط في الفقاعات البيضا، نص البانر الـ info |
| `brandSurface` | `#FFF3E8` | الكروت الترويجية، البانر الـ info، زر الهيدر النشط |
| `main` | `#29221C` | النص الأساسي |
| `primary` | `#606266` | النص الثانوي، فاصل اليوم، معاينة الاقتباس |
| `hintText` | `#9CA3AF` | الوقت، الـ placeholder، علامات الإرسال على الأبيض |
| `icon` | `#666C6B` | أيقونات عامة |
| `scaffoldBackground` | `#FBFBF9` | خلفية الشات |
| `card` | `#FFFFFF` | الفقاعة الواردة، الـ composer، الهيدر |
| `fill` | `#FAFAFA` | خلفية الاقتباس، شريط الرد، pill اليوم |
| `border` | `#E5E7EB` | حدود الفقاعة الواردة، خانة الكتابة، خط اليوم |
| `info` | `#2A77C0` | شريط الاقتباس للطرف التاني، اسم الزميل |
| `error` | `#EE1F11` | لم يتم الإرسال، نقطة التسجيل، الحذف |
| `dangerSurface` | `#F9EBEC` | البانر الـ warning، الصورة اللي فشلت |
| `warning` | `#F4B400` | حدود الملاحظة الداخلية |
| `warningSurface` | `#F4EEE6` | خلفية الملاحظة الداخلية |
| **readBlue** | `#53BDEB` | ✓✓ مقروءة (أزرق واتساب) |

### الخطوط

- **IBM Plex Sans Arabic** (عربي) و**IBM Plex Sans** (إنجليزي) بس.

| النمط | الحجم والوزن |
|---|---|
| `RText.display` | 22/w700 |
| `RText.title` | 16/w700 |
| `RText.label` | 14/w600 |
| `RText.body` | 14/w400 |
| `RText.bodySecondary` | 13/w400 |
| `RText.caption` | 12/w400 |
| `RText.link` | 12/w600 |

### قواعد عامة

- أي هدف ضغط لا يقل عن **48×48**.
- الأرقام في الوقت والمدة **لاتيني** و`textDirection: ltr` (زي واتساب).
- ص / م بالعربي، AM / PM بالإنجليزي، والوقت بصيغة `h:mm`.

---

## 7) شاشة المحادثة: التخطيط العام

```
┌─────────────────────────────────────────┐
│ [→] (avatar 40) الاسم (سطرين max)   (♡) (🔔) │ ← ChatHeader (أبيض، corner سفلي 24، ظل 0x0A000000 blur 16)
├─────────────────────────────────────────┤
│ [بانر الاتصال لو مش online]               │ ← margin 16/8/16/0، radius 12
│                                         │
│        ── اليوم ──                        │ ← فاصل يوم
│ (فقاعة واردة بيضا)                         │
│                     (فقاعتي برتقالي) ✓✓   │
│ [● ● ●] فلان يكتب الآن…                    │
│                                    (↓ 3) │ ← زر النزول لآخر رسالة
├─────────────────────────────────────────┤
│ [شريط الرد لو فيه]                         │
│ [🎤/➤]  ( مراسلة …………………… 📎 )            │ ← ChatComposer
└─────────────────────────────────────────┘
```

- الخلفية `scaffoldBackground`.
- `ChatThreadView<C>` بياخد:
  - `header` builder، و`composerAccessory`، و`internalNote`.
  - `showSenderNames`، و`onOpenCard`.
  - `peerName` (اسم الطرف التاني في الاقتباسات)، و`peerAvatarUrl` (صورته في الرسائل الصوتية).
  - `selfIsEmployee` / `peerIsCustomer` (لاختيار الـ placeholder).
- `routedAway`: الـ composer بيتبدل بشريط "لم يعد بإمكانك الرد على هذه المحادثة" (أيقونة info 18، `bodySecondary`).

### الهيدر (`ChatHeader`)

- padding: `fromSTEB(4, statusBar+8, 12, 12)`.
- العناصر:
  - `ResaalaBackButton`.
  - avatar 40.
  - 10px.
  - العنوان `label w700`، سطرين بحد أقصى + ellipsis.
  - subtitle اختياري (`caption`، سطر واحد).
  - الأزرار.
- `ChatHeaderAction`:
  - دايرة 36 جوه هدف ضغط 48.
  - العادي: أبيض بحدود `border`.
  - `active`: `brandSurface`.
  - `busy`: spinner 16.
- الـ status bar: `SystemUiOverlayStyle.dark` بخلفية شفافة.

---

## 8) الفقاعة (Bubble) بالتفصيل

### المكان والعرض

- **رسايلي يمين، والواردة شمال، في العربي والإنجليزي** (عرف الماسنجرات، مش اتجاه القراءة):
  - `side = mine == ltr ? end : start`.
- أقصى عرض للفقاعة **72% من عرض الشاشة**.
- الهوامش:
  - أفقي: 16 من الطرفين.
  - رأسي: 6 فوق و6 تحت. لو مجمّعة مع اللي قبلها أو بعدها، 2.

### الألوان (`_BubblePalette`)

| النوع | الخلفية | النص | الروابط | الحدود |
|---|---|---|---|---|
| رسالتي | `brand` برتقالي كامل | أبيض | أبيض | — |
| واردة (عميل / شركة / زميل) | `card` أبيض | `main` | `brandDark` | `border` |
| ملاحظة داخلية | `warningSurface` | `main` | `info` | `warning` + label 🔒 "ملاحظة داخلية" (11/w700) |

### الشكل

- radius **12**.
- padding للنص: `fromSTEB(12, 10, 12, 10)`.
- نص الرسالة: **13 / w600**.
- اسم الزميل فوق الفقاعة الواردة (لو `showSenderNames` وأول رسالة في المجموعة): 11 / w700 / `info`، وتحته 4px.

### التجميع (زي واتساب)

- رسايل **نفس المرسل في نفس الدقيقة ونفس اليوم** بتتجمع:
  - الوقت والعلامات بيظهروا **مرة واحدة على آخر فقاعة**.
  - المسافة بينهم 2 بدل 6.
- شروط التجميع:
  - نفس `author` ونفس `isInternalNote`.
  - في الزملاء: نفس `senderId`.
  - الكروت عمرها ما بتتجمع.

### الوقت والعلامات **جوه** الفقاعة (`_BubbleMeta`)

- الوقت: 11px، `height 1.2`. اللون `hintText` على الأبيض، وأبيض 85% على البرتقالي.
- العلامات (لرسايلي بس)، وبعد الوقت 3px:
  - `sending`: ⏱ `schedule_rounded` 13.
  - `sent`: ✓ `done_rounded` 16.
  - `read`: ✓✓ `done_all_rounded` 16 بلون **`#53BDEB`**.
  - `failed`: ⓘ `error_outline_rounded` 14 أحمر.
  - على البرتقالي: الـ ⏱ والـ ✓ أبيض.
- **التخطيط (`_TextWithMeta`):**
  - بيقيس آخر سطر بـ `TextPainter`.
  - لو `آخر سطر + عرض الوقت ≤ أقصى عرض`: الوقت في نفس السطر في الركن.
  - غير كده: سطر لوحده تحت (padding سفلي 16).
  - عرض الوقت = `8 + عرض النص + (3 + 16 لو فيه علامة)`.
- على صورة من غير نص: الوقت جوه pill غامق `#66000000`، radius 10، padding 6/2، أبيض، في الركن (`end 6, bottom 6`).
- الرسالة الصوتية: الوقت تحت المدة جوه صف الصوت (§12).

### الرسالة اللي فشلت

- تحت الفقاعة (4px):
  - ⓘ 14 + "لم يتم الإرسال" (11، أحمر).
  - "إعادة المحاولة" (brand، تحته خط، 11/w700).
  - "حذف" (primary، تحته خط).
- كل زرار هدف ضغطه 48×48.

### الملفات (pdf وغيره) والصور اللي فشلت

- `_ChatFileChip`:
  - خلفية `foreground 8%`، radius 10، أقل ارتفاع 48، أقصى عرض 240.
  - المحتوى: أيقونة 22 (ملف أو صورة مكسورة) + اسم الملف من الـ URL (12/w600، ltr، سطر واحد) + ↗ 16 لو الرابط http/https.
  - بيفتح خارج التطبيق.
- الصورة اللي الـ decode بتاعها فشل: بتتحول لـ chip صغير بدل مستطيل فاضي.

### الروابط

- `http(s)://…` و`www.…` بتتحول لروابط قابلة للضغط.
- علامات الترقيم في الآخر `.,;:!?)]،؛` مش جزء من الرابط.
- `www.` بيتضاف لها `https://`.
- بيفتح **http/https بس** في المتصفح الخارجي (`LaunchMode.externalApplication`).

### الإتاحة

- كل الفقاعة label واحد: "المرسل، النوع، النص، الوقت، الحالة".
- مثال: "أنت، صورة، تعليق، 2:34 ص، تم الإرسال".
- الرسالة الصوتية بتسيب أزرارها متاحة.

---

## 9) الصور: إرسال صورة + نص في رسالة واحدة

### التدفق

1. 📎 في الـ composer بيفتح bottom sheet "إرفاق صورة":
   - أبيض، corner علوي 24، أقل ارتفاع ⅓ الشاشة.
   - صفين ارتفاعهم 56 وأيقوناتهم `brand`: 📷 الكاميرا، 🖼 معرض الصور.
2. `AppImagePickerService.pick(source, multiple:false, crop:false, maxBytes: 10MB)`.
   - رفض الصلاحية: toast "يلزم منح الإذن للمتابعة".
   - الصورة كبيرة: "حجم الصورة المختارة كبير جداً".
   - أي فشل تاني: "تعذر تحميل الوسائط".
3. **شاشة المعاينة والتعليق** (`ChatImageCaptionScreen`، `fullscreenDialog`):
   - خلفية سودا. AppBar أسود فيه ✕ للإغلاق.
   - الصورة `BoxFit.contain` جوه `InteractiveViewer` (zoom).
   - تحت: خانة التعليق، و8px، وزر الإرسال:
     - الخانة: بيضا، radius 24، `autofocus`، 1–4 أسطر، max 4000 من غير عدّاد، hint "أضف تعليقاً...".
     - زر الإرسال: دايرة 48 `brand` فيها `sent.svg` 30، والسهم بيتعكس في LTR.
   - Keys: `chat-caption-field`، `chat-caption-send`.
   - بترجع التعليق (`''` لو مفيش)، أو `null` لو اتقفلت (مفيش إرسال).
4. `sendImage(path, caption:)`: **رسالة واحدة**، `text = caption`، ورفع واحد ثم إرسال واحد.

### شكل فقاعة الصورة

| الحالة | الشكل |
|---|---|
| **صورة لوحدها** (من غير نص ولا رد ولا ملاحظة) | من غير خلفية ولا إطار. الصورة radius 12، والوقت والعلامة في pill غامق على الركن |
| **صورة + تعليق أو رد** (framed) | الفقاعة بلونها، padding **4** من كل ناحية، الصورة radius **9**، والتعليق تحتها padding `fromSTEB(6,6,6,4)`، والوقت في آخر سطر التعليق |

- عرض الفقاعة: `min(72% من الشاشة, 280)`.
- الصورة:
  - العرض: `imageWidth - 8` في الـ framed، و`imageWidth` في الصورة لوحدها.
  - الارتفاع: **العرض × 0.75** (4:3، `BoxFit.cover`).
- أقصى عرض لنص التعليق: `photoWidth - 12`.
- أثناء الرفع: طبقة `#33000000` + spinner أبيض 24 (stroke 2.4) في النص، والعلامة ⏱.
- أثناء تحميل الصورة: مستطيل `border` فيه spinner 20 + "جاري التحميل" (11).
- الفشل: `dangerSurface` + 🖼 مكسورة 22 + "تعذر تحميل الصورة". بعدها بتتحول لـ file chip.

### عرض الصورة بملء الشاشة (`AppMediaViewerPage`)

- الضغط على الصورة بيفتح viewer أسود.
- AppBar أسود، والسهم أبيض.
  - **العنوان: "أنت"** أو اسم المرسل (الزميل، أو اسم الطرف التاني).
  - **العنوان الفرعي: "اليوم، 2:34 ص"** (`formatChatDay` + فاصلة `،` في العربي و`, ` في الإنجليزي + الوقت)، أبيض 70%.
- الصورة جوه `InteractiveViewer` (zoom من 0.8 لـ 4).
- **التعليق تحت** (لو موجود):
  - شريط `#99000000` بعرض الشاشة، padding 16/12.
  - نص أبيض في النص، `height 1.4`.
  - أقصى ارتفاع 30% من الشاشة، والزيادة بتتسكرول.
  - Key: `media-viewer-caption`.

---

## 10) الرد على الرسائل (Reply)

### السحب للرد (`ChatSwipeToReply`)

- **السحب لليمين دايمًا** (فيزيائيًا)، في العربي والإنجليزي، لأن الفقاعات ثابتة في أماكنها.
- `triggerDistance = 64`، و`maxDistance = 96`.
  - بعد 64 بيبدأ **rubber band**: `64 + 32 × (1 − e^(−(drag−64)/32))`.
- عند الوصول لـ 64: **haptic light** مرة واحدة.
- عند الإفلات، الرد بيتنفذ لو:
  - كان armed (عدّى 64)، **أو**
  - flick: سرعة أكبر من 700 ومسافة ≥ 32. ده كمان معاه haptic.
- الرجوع: **Spring** (mass 1، stiffness 520، damping 34).
- أيقونة الرد:
  - مكانها `left: 12`، في النص رأسيًا.
  - opacity بتزيد مع التقدم، وscale من 0.4 لـ 1 بـ `easeOutBack`.
  - دايرة 32، ظل `0x1F000000` blur 6.
  - قبل الـ arm: بيضا وفيها ↩ رمادي 18. بعد الـ arm: `brand` وفيها ↩ أبيض.
  - **السهم `reply_rounded` مايتعكسش** (`textDirection: ltr`)، فبيفضل ↩ زي واتساب.
- مقفول على: الكروت المقفولة، الرسالة الفاضية، والرسالة الفاشلة.
- **العروض والرسائل العامة يتّرد عليها كمان** (`replyToTimelineItemKey`).
- الإتاحة: custom semantics action اسمه "رد".

### بعد بدء الرد

- `cubit.startReply(localId)` بيحط `state.replyTo`.
- **الكيبورد بيفتح تلقائيًا** (`requestFocus`)، زي واتساب.
- شريط الرد بيظهر فوق الخانة بـ `AnimatedSize` 180 مللي (`easeOut`).
- الرد الجديد بيستبدل القديم.

### شريط الرد فوق الـ composer (`ChatReplyBar`)

- الشكل: خلفية `fill`، حدود `border`، radius 12.
- المحتوى:
  - شريط لون 4px.
  - الاسم: سطر واحد.
  - المعاينة: سطر واحد، padding `10,8,8,8`.
  - صورة مصغرة 40 (لو صورة).
  - ✕ "إلغاء الرد" (أيقونة 20).
- **الضغط على الشريط بينقلك للرسالة الأصلية** (`showOriginal`).
- Key: `chat-reply-bar`.

### الاقتباس جوه الفقاعة (`ChatReplyQuote`)

- مكانه أعلى الفقاعة، وتحته 6px.
- الشكل العام: radius 8، أقل عرض 160.
- المحتوى:
  - شريط لون 4px.
  - الاسم: 12 / w700 بلون الشريط.
  - المعاينة: 12، سطرين بحد أقصى.
  - صورة مصغرة 44 (radius 6) في الآخر لو صورة.
- **على فقاعتي البرتقالي:** الخلفية `#29000000` (أغمق)، والشريط والاسم أبيض، والمعاينة أبيض 85%.
- **على الفقاعة البيضا:** الخلفية `fill`.
  - لون الشريط: `brand` لو الاقتباس من رسالتي، `info` (أزرق) لو من الطرف التاني.
- **الاسم:** "أنت" لرسالتي، وغير كده `senderName`، أو اسم الطرف التاني (`peerName`)، أو "العميل".
- **المعاينة:**

  | المقتبس | المعاينة |
  |---|---|
  | صوت | 🎤 + "رسالة صوتية (0:12)" |
  | صورة | 📷 + النص أو "صورة" |
  | ملف | 📄 + النص أو اسم الملف |
  | نص | النص |
  | مش معروف | "الرسالة الأصلية غير محمّلة" |

- **الضغط على الاقتباس:**
  - بيسكرول للأصل، ويحمّل الأقدم لحد 40 مرة × 80% من الشاشة.
  - `ensureVisible(alignment 0.5, 300 مللي, easeOutCubic)`.
  - **وميض** برتقالي `#1FFF6B00` لمدة 1.2 ث (`AnimatedContainer` 300 مللي).
  - لو الأصل مش موجود: toast "الرسالة الأصلية غير محمّلة".

### الإرسال للسيرفر

- `replyToMessageId` للرسالة، و`replyToTimelineItemKey` للكارت.
- للرسالة اللسه بتتبعت: الـ id بيتاخد بعد ما تتسلّم (السلسلة مرتّبة).
- ⚠️ بيتبعت **بس** مع `--dart-define=MESSAGE_REPLY_API=true`.
  - من غيره، الاقتباس بيظهر محليًا ويختفي بعد إعادة التحميل من السيرفر.
  - القراءة جاهزة: `replyTo` أو `replyToMessageId` في الـ REST والـ hub.

---

## 11) تسجيل الرسائل الصوتية (Record)

### المواصفات الصوتية

- الصيغة: **AAC في `.m4a`**، بتترفع كـ `audio/mp4`.
- الجودة: **sampleRate 22050، bitRate 48000**، تقريبًا 360KB في الدقيقة.
- الملف: `<temp>/voice_<microseconds>.m4a`.
- المدة: **أقل حاجة ثانية، وأقصى حاجة 300 ث (5 دقايق)**.

### الحالات (`VoiceRecordPhase`)

`idle` → `starting` → `recording` → (`locked` → `review`) → `idle`

### الإيماءات (`VoiceMicButton`)

- **المايك بيظهر بدل زر الإرسال لما الخانة فاضية.**
  - دايرة **48** `brand`، فيها 🎤 أبيض 26. Key: `chat_mic_button`.
- **ضغطة مطولة 150 مللي** تبدأ التسجيل، ومعاها `HapticFeedback.mediumImpact`.
  - الزرار بيكبر لـ **×1.35** (160 مللي، `easeOut`)، وعليه توهج `#55FF6B00` blur 16 spread 2.
- **الضغطة العادية** بتعرض toast "اضغط مطولًا للتسجيل، وارفع إصبعك للإرسال".
  - مع قارئ الشاشة: بتبدأ تسجيل مقفول على طول.
- **السحب ناحية البداية** (يمين في العربي، شمال في الإنجليزي) **110px** بيلغي ويمسح الملف.
- **السحب لفوق 70px** بيقفل (hands-free)، ومعاه haptic light مع تغيير الحالة.
- **رفع الإصبع** وهو مش مقفول بيوقف ويبعت. لو أقل من ثانية: toast "اضغط مطولًا…".
- **أول ضغطة ممكن تكون بس للرد على طلب الصلاحية.** التسجيل بيبدأ بس لو الإصبع لسه دايس بعد ما الصلاحية تتمنح.
- **لو الإصبع اترفع والمسجّل لسه بيبدأ:** إلغاء + "قصير".
- **قبل التسجيل:** أي صوت شغال بيقف (`onWillRecord → pauseAll`).
- **عند 5 دقايق:** بيقف ويتبعت لوحده + toast "وصلت للحد الأقصى (5 دقائق) وتم إرسال التسجيل".
- **التطبيق راح الخلفية أثناء التسجيل:** بيقف ويتحفظ للمراجعة (**المايك عمره ما يفضل مفتوح في الخلفية**).
- **رفض الصلاحية:** toast "اسمح لتطبيق رسالة باستخدام الميكروفون من الإعدادات…".
- **فشل البدء:** "تعذر بدء التسجيل، حاول مرة أخرى".

### الواجهة أثناء التسجيل (`VoiceRecordingBar`، بدل خانة الكتابة)

- الحاوية: أقل ارتفاع 48، radius 24، أبيض بحدود `border`، padding `4,4,12,4`.
- **أثناء الضغط (`recording`):**
  - 🔴 نقطة 10 حمرا بتومض: opacity من 1 لـ 0.25 كل 700 مللي (reverse). من غير وميض لو "تقليل الحركة" مفعّل.
  - الوقت المنقضي `m:ss` (`label`، tabular figures، ltr).
  - "‹ اسحب للإلغاء":
    - بيتحرك مع الإصبع لحد 60px.
    - opacity من 1 لـ 0.25.
    - السهم `keyboard_arrow_right` في العربي و`left` في الإنجليزي.
  - **pill القفل:**
    - مكانه فوق المايك على `bottom: 64 + 24×التقدم`.
    - عرضه 40، radius 20، ظل.
    - فيه 🔓 بيتحول 🔒 بعد 60% (اللون من `hintText` لـ `brand`) + سهم ⌃.
    - tooltip "اسحب لأعلى للتسجيل بدون الضغط".
- **مقفول (`locked`):**
  - 🗑 حذف (أحمر 24)، 🔴، الوقت.
  - **موجة حية** من مستوى الميكروفون (ارتفاع 26، عمود 2.5، `brand` / `brandLight`).
  - ⏹ إيقاف للمراجعة (`stop_circle_outlined` brand).
  - زر الإرسال البرتقالي على اليمين بيبعت على طول.
- **مراجعة (`review`):**
  - 🗑 حذف.
  - مشغّل كامل للتسجيل (`VoiceClipView`): تشغيل، موجة، سحب للتقديم، سرعة.
  - زر الإرسال بيبعت.
  - الحذف بيمسح الملف من الجهاز.

### بعد الإرسال

- `sendVoice` بيعمل رسالة `sending` فيها الملف المحلي والموجة المسجّلة، فبتظهر فورًا.
- بعدين رفع `durationSeconds` ثم الإرسال بـ `attachmentKind: "voice"`.
- الرسالة المرسلة **بتفضل تشغّل من الملف المحلي** (من غير تنزيل)، بنفس الـ `localId`.

---

## 12) تشغيل الرسائل الصوتية (Playback)

### شكل الرسالة الصوتية في الفقاعة (صف واحد، زي واتساب)

```
[ (avatar 40 + 🎤) ] 6px [ ▶ 38 ] 8px [ ▁▃▅▇▅▃▁▂▅ موجة ] 8px [ 0:12 ]
                                                        [ 2:34 ✓✓ ]
```

- **الـ avatar (40):**
  - صورتي في رسايلي. صورة الطرف التاني (لوجو الشركة أو العميل) في رسايله.
  - placeholder: `avatar_customer.png` أو `avatar_employee.png` حسب التطبيق والطرف.
  - شارة 🎤 (16) في الركن السفلي من ناحية البداية: بيضا على البرتقالي، `brand` على الأبيض.
  - **وقت التشغيل** (أو لو السرعة مش 1×) الـ avatar بيتبدل بـ **chip السرعة**.
- **زر التشغيل (38):**
  - على البرتقالي: دايرة بيضا جواها أيقونة brand. على الأبيض: دايرة brand جواها أيقونة بيضا.
  - الأيقونة 26: ▶ أو ⏸، أو ↻ لو التحميل فشل، أو spinner 18 وقت التحميل.
  - **▶ مايتعكسش في العربي.**
  - Key: `chat_voice_play`.
- **الموجة:**
  - ارتفاع 30، عمود 3، مسافة = 0.8 × عرض العمود، أطراف مدوّرة.
  - **بتبدأ من البداية: يمين في العربي.**
  - الجزء المسموع: أبيض على البرتقالي، `brand` على الأبيض.
  - الباقي: أبيض 45% على البرتقالي، `brand` 28% على الأبيض.
  - قبل التحليل: أعمدة مسطحة 0.12.
  - **الضغط أو السحب على الموجة بيقدّم أو يأخّر** (رقم السحب بيظهر قبل الـ seek).
  - الإتاحة: slider بخطوة ±5 ث.
- **المدة فوق وقت الرسالة** في عمود واحد في الآخر:
  - المدة 11، tabular، لون النص 85%.
  - وقت التشغيل بتعرض الوقت الحالي، وغير كده المدة الكلية.
  - تحتها 4px ثم الوقت والعلامات.
- **chip السرعة:**
  - `1×`، `1.5×`، `2×`، والضغط بيلف بينهم.
  - 11/w700، radius 10.
  - على البرتقالي: خلفية أبيض 22% ونص أبيض. على الأبيض: خلفية `brandSurface` ونص `brandDark`.

### المحرك (`packages/app_voice`)

- **التنزيل مرة واحدة:**
  - `CacheManager('resaala_voice', stalePeriod: 30 يوم, maxNrOfCacheObjects: 300)`.
  - **مفتاح الكاش = الرابط من غير الـ query** (`voiceCacheKey`)، فالروابط الموقّعة اللي التوكن بتاعها بيتغير متتنزلش تاني.
- **تحميل تلقائي:**
  - كل رسالة صوتية بتعمل `load()` أول ما تظهر (زي auto-download في واتساب)، فالموجة الحقيقية تظهر قبل التشغيل.
  - **تحميلين بس في نفس الوقت** (`_LoadPool(2)`)، عشان السكرول في شات طويل ميشغّلش decoders كتير.
- **الموجة الحقيقية:**
  - بتتستخرج من الملف (`extractWaveformData`, 120 sample) وبتتحول لـ **40 عمود** (`Waveform.bars`).
  - الـ bars: peak لكل جزء، normalize على أعلى عمود، وأقل ارتفاع 0.08.
  - متكيّشة في الذاكرة طول الجلسة.
- **مشغّل native واحد لكل رسالة، بيتعمل عند أول تشغيل بس.**
  - `FinishMode.pause`، و`UpdateFrequency.high`.
- **صوت واحد بس شغال في كل التطبيق:** تشغيل رسالة بيوقف اللي قبلها.
- **التشغيل التلقائي للي بعدها:**
  - لما الرسالة الصوتية تخلص، الرسالة اللي بعدها في الوقت بتشتغل **لو كانت صوتية**.
  - أي رسالة تانية (نص، صورة، كارت) بتوقف السلسلة.
  - التنفيذ: `ChatVoiceClips._playNext` بيستخدم `order` (رسايل الشات، الأحدث أولًا)، و`clip.onFinished`.
- **الصوت بيكمّل لو الفقاعة خرجت من الشاشة**، لأن المقاطع مملوكة للشات نفسه (`ChatVoiceScope`)، مش للفقاعة.
- **عند خروج التطبيق للخلفية:** كل الأصوات بتقف.
- **جلسة الصوت (iOS):**
  - `playAndRecord` + `defaultToSpeaker` + `allowBluetooth` للتسجيل والتشغيل الاتنين.
  - كده مفيش تبديل يضيّع أول كلمات التسجيل، والصوت بيشتغل حتى والـ silent switch مقفول.
  - Android: `speech` / `media` / `gainTransient`.

---

## 13) الـ Composer (خانة الكتابة)

- الحاوية:
  - أبيض بظل لفوق: `#0F000000` blur 24 offset (0, −4)، جوه SafeArea.
  - padding `16,12,16,12`.
- **من فوق لتحت:**
  1. `accessory` (زي مفتاح الملاحظة الداخلية)، وتحته 8. بيختفي وقت التسجيل.
  2. شريط الرد (`AnimatedSize` 180 مللي)، وتحته 8.
  3. صف: [الخانة] 12px [زر الإرسال أو المايك].
- **الخانة:**
  - أقل ارتفاع 48، radius **24**، أبيض بحدود `border`.
  - في وضع الملاحظة الداخلية: `warningSurface` بحدود `warning`.
  - `TextField`:
    - 1–5 أسطر، **max 4000 حرف من غير عدّاد**، multiline، newline action.
    - `sentences` capitalization، الخط 14.
    - hint "مراسلة"، أو "اكتب ملاحظة داخلية".
    - padding `16,14,8,14`، من غير حدود.
  - 📎 `link_02.svg` 22 بلون `primary`، في آخر الخانة. tooltip "إرفاق صورة".
- **زر الإرسال:**
  - دايرة 48، Key: `chat_send_button`.
  - اللون `brand` لو فيه نص، أو التسجيل مقفول، أو بيتراجع. غير كده `brandLight` (معطّل).
  - فيه `sent.svg` 30. **السهم مرسوم للعربي وبيتعكس في الإنجليزي.**
  - بيبعت النص بعد trim، ويفضّي الخانة، وينادي `onChanged('')`.
- **زر الإرسال ↔ المايك:**
  - الخانة فاضية، والصوت متاح، ومش في وضع مقفول أو مراجعة: 🎤.
  - غير كده: ➤.
- **السحب في القائمة بيقفل الكيبورد** (`keyboardDismissBehavior.onDrag`).
- لو مش جاهز (`enabled = false`)، كل حاجة معطّلة.

---

## 14) قائمة الرسائل: الأيام، التاريخ العائم، النزول لآخر رسالة

### القائمة

- `ListView.builder(reverse: true, shrinkWrap: true)` جوه `Align(topCenter)`.
  - **المحادثة القصيرة بتبدأ من فوق** (مفيش فراغ فوقها).
  - الطويلة بتبدأ من آخر رسالة تحت.
- padding رأسي 8.
- كل فقاعة ليها `GlobalKey` بالـ `localId`، عشان القفز للأصل والتاريخ العائم.

### فاصل اليوم (`ChatDayDivider`)

- بيظهر قبل أول رسالة في كل يوم.
- خطين 1px `border` على الجانبين، وفي النص pill:
  - `fill`، radius 12، padding 12/4، margin أفقي 12.
  - النص 11/w500 `primary`.
- النص:
  - "اليوم"، "أمس".
  - غير كده "5 سبتمبر"، ويتضاف السنة لو مش السنة الحالية (`d MMMM [yyyy]` بلغة التطبيق).
- padding الصف: `16,12,16,8`.
- نسخة "رسائل جديدة": pill `brand` بنص أبيض w700، والخط `brandLight`.

### التاريخ العائم (زي واتساب)

- وقت السكرول بيظهر pill فوق، فيه **يوم أعلى رسالة ظاهرة**.
- بيختفي **بعد 1.5 ث** من وقوف السكرول (fade 200 مللي).
- الشكل:
  - أبيض، radius 12، ظل `#1A000000` blur 6، padding 12/4.
  - النص 12/w600 `primary`.
  - مكانه top 8 في النص. Key: `chat-floating-day`.

### "يكتب الآن" (`ChatTypingIndicator`)

- دايمًا **على الشمال** زي فقاعاته.
- كارت أبيض بحدود، radius 12، padding 12/10، فيه صورة `typing_dots.png` ارتفاعها 8.
- بعده 8px ونص 11:
  - "فلان يكتب الآن…"، أو "جاري الكتابة…" من غير اسم.
- liveRegion للإتاحة.

### زر النزول لآخر رسالة

- بيظهر بعد سكرول **480px** لفوق.
  - مكانه: `end 16`، `bottom 12`.
- الشكل:
  - stadium أبيض، elevation 3، أقل حجم 48×48.
  - فيه ⌄ `brand`.
- **لو وصلت رسايل جديدة وانت فوق:** "رسائل جديدة" (12/w700 brand) + عدّاد `UnreadBadge` + ⌄.
- الضغط: `animateTo(0, 250 مللي, easeOut)`، والعدّاد بيتصفّر.
- **لما أبعت رسالة**، القائمة بتنزل لتحت لوحدها.

### تحميل الأقدم

- أثناء التحميل: spinner 22 `brand` (stroke 2.4) فوق.
- لو فشل: "تعذر تحميل الرسائل الأقدم" + "إعادة المحاولة".

---

## 15) بدء محادثة جديدة

### العميل → شركة

1. زر **+** (FAB برتقالي) في الرئيسية بيفتح bottom sheet "الشركات" (`ClientNewConversationScreen.pick`):
   - خانة بحث فيها:
     - **debounce 400 مللي**، أقصى طول 100 حرف.
     - ✕ للمسح، و`GET companies?q=`.
   - قائمة `PaginatedListWidget`: كل صف فيه اللوجو والاسم وعلامة التوثيق، وpill "إبدأ المحادثة".
   - الحالة الفاضية لها نسختين: "مفيش شركات خالص" و"مفيش نتيجة للبحث".
2. اختيار الشركة بيقفل الـ sheet ويفتح **صفحة الشركة**:
   - اللوجو، والاسم، و"موثّقة".
   - **الأقسام العامة:** radio فيه "التوجيه الافتراضي" + الأقسام.
3. "إبدأ المحادثة":
   - بيبعت `POST conversations {companyId, departmentId?}`، وده **get-or-create**.
   - بعدها بيفتح `ClientChatScreen`.
   - الضغط تاني على نفس القسم بيفتح الشات من غير طلب جديد.
   - الخطأ `companies.not_found` ليه رسالة مخصوصة.
4. الشات الفاضي: 💬 (48، `brandLight`) + "ابدأ المحادثة" + "لا توجد رسائل بعد. اكتب رسالتك الأولى.".

### الموظف → زميل

- sheet "محادثة جديدة": بحث في دليل الموظفين (`employee/directory?q=`، debounced).
- كل صف فيه "إبدأ المحادثة"، وعليه spinner وقت التنفيذ.
- بيبعت `POST employee/staff-conversations {otherEmployeeId}` (get-or-create)، وبعدها بيفتح `EmployeeStaffChatScreen`.

### فتح المحادثة من الرئيسية

`ClientChatScreen(conversationId, title, companyId?, avatarUrl?, isFavorite?, isMuted?)`:

- `isFavorite` و`isMuted` بييجوا من صف الرئيسية، فمفيش طلب زيادة.

---

## 16) ميزات الموظف: ملاحظة داخلية، تعيين، تحويل

### الملاحظة الداخلية

- مفتاح فوق الخانة (`InternalNoteToggle`):
  - pill radius 20، أقل ارتفاع 40، padding `10,6,12,6`.
  - **مقفول:** `fill`، بحدود `border`، 🔓، والنص `primary`.
  - **مفتوح:** `warningSurface`، بحدود `warning`، 🔒، والنص `main`.
  - النص: "ملاحظة داخلية" (caption w700).
- وهو مفتوح:
  - الخانة بتتلوّن.
  - الـ hint بيبقى "اكتب ملاحظة داخلية".
  - الرسايل بتتبعت بـ `isInternalNote: true`.
  - **مفيش صوت**، نص وصورة بس.
- فقاعة الملاحظة: `warningSurface` + حدود `warning` + 🔒 "ملاحظة داخلية" فوقها.
  - **عمرها ما بتتجمع** مع الرسايل العادية.

### هيدر شات الموظف

- العنوان: `customerName` من الـ header، وإلا العنوان اللي اتبعت للشاشة.
- العنوان الفرعي: "القسم · مسندة إلى فلان" / "مسندة إلى أنت" / "غير مسندة".
- زر ⋮ "خيارات المحادثة" بيفتح sheet على قد الخيارات:
  - **"تعيين المحادثة لي"** (بيظهر بس لو مش متعيّنة ليا):
    - `POST …/assign`.
    - toast "تم تعيين المحادثة لك" + refresh.
  - **"تحويل المحادثة"**:
    - picker فيه تابين، "موظف" و"قسم" (`SegmentedTabs`).
    - الاختيار معلّق لحد الضغط على "تحويل".
    - `POST …/forward` (واحد بس من `assigneeId` أو `toDepartmentId`).
    - toast "تم تحويل المحادثة"، و**يرجع للإنبوكس**.
- `ConversationRoutedAway`:
  - الكتابة بتتقفل: "لم يعد بإمكانك الرد على هذه المحادثة".
  - toast "تم تحويل هذه المحادثة إلى جهة أخرى".
  - زر ⋮ بيختفي.
- `showSenderNames: true`: اسم الزميل بيظهر فوق رسايله.

---

## 17) هيدر المحادثة: المفضلة وكتم الإشعارات

- **الكتم 🔔** (`ConversationMuteCubit`):
  - `POST`/`DELETE conversations/{id}/mute`.
  - **optimistic**: بيتغير فورًا، ويرجع لو الطلب فشل.
  - طلب واحد بس لكل محادثة في نفس الوقت (والزرار عليه spinner).
  - الـ toast: "تم كتم إشعارات هذه المحادثة" / "تم تفعيل إشعارات هذه المحادثة".
  - الكتم بيوقف الإشعارات بس، والعدّاد وصف الرئيسية بيفضلوا زي ما هم.
  - الأيقونة: `notifications_off_outlined` مكتوم، و`notifications_none_rounded` عادي. حجمها 18 ولونها `brand`، والزرار `active` لو مكتوم.
- **المفضلة ♡** (`ClientChatFavoriteCubit`):
  - `POST`/`DELETE favorites/{id}`، optimistic برضه ويرجع لو فشل.
  - الـ toast: "تمت الإضافة إلى المفضلة" / "تمت الإزالة من المفضلة".
  - الأيقونة: `favourite.svg` عادي، و`favorite_rounded` لما تبقى مفضلة. حجمها 18، `brand`.

---

## 18) عرض المحادثة في الرئيسية (Conversation row)

### صف المحادثة (`ConversationTile`)

- `Material(card)` + `InkWell`، padding 16.
- **avatar 48** (حلقة برتقالي) → 12px → [العنوان + المعاينة] → 8px → [الوقت + العدّاد].
- **العنوان:**
  - **15 / w700 / `main`**، سطر واحد.
  - بجانبه الـ tag ("ترويجي" / "عام") + أيقونات الحالة 14: ♥ مفضلة `brand`، 🔕 مكتوم `hintText`.
- **المعاينة:**
  - 13 / `primary`، سطر واحد. **w600 لو فيه غير مقروء**، وإلا w400.
  - **📷 قبلها** (`photo_camera_rounded` 16 `hintText` + 4px) لو آخر رسالة صورة. السيرفر بيبعت `thumbnailUrl` في الحالة دي بس.
  - من غير تعليق: "📷 صورة".
- **المعاينة من السيرفر** (`chatPreviewText`):
  - لو جت key زي `common.image` بتتترجم: صورة، رسالة صوتية، ملف.
  - لو فاضية: "مرفق"، أو "عرض ترويجي جديد" للكروت الترويجية.
- **الوقت:**
  - 11px.
  - النهارده: `h:mm ص/م`. امبارح: "أمس". غير كده: `d/M/yyyy`.
- **العدّاد** (`UnreadBadge`): دايرة `brand` بنص أبيض، و"99+" لو فوق 99.
- **الضغطة المطولة:** خيارات (المفضلة / الكتم).

### تحديث الرئيسية لايف

- الـ hub `FeedChanged` بيحدّث الصف.
- `UnreadCountChanged` بيحدّث عدّاد "غير مقروءة (N)".
- الدخول على المحادثة بيصفّر العدّاد محليًا.

---

## 19) الحالات: تحميل، فاضي، خطأ، أوفلاين

| الحالة | العرض |
|---|---|
| تحميل أول مرة | `AppStateView.loading` + skeleton فقاعات (`ChatThreadSkeleton`) + "جاري تحميل الرسائل" |
| فاضي | 💬 48 `brandLight` + "ابدأ المحادثة" + "لا توجد رسائل بعد. اكتب رسالتك الأولى." |
| خطأ شبكة / timeout | `AppStateView.offline`: "أنت غير متصل بالإنترنت حالياً" + الرسالة + "إعادة المحاولة" |
| خطأ تاني | `AppStateView.error`: "تعذر تحميل الرسائل" + "إعادة المحاولة" |
| رسالة فاضية | "هذه الرسالة غير متاحة" (caption italic) |
| فشل إرسال | toast بالخطأ + صف "لم يتم الإرسال · إعادة المحاولة · حذف" |

- **ممنوع عرض نص الاستثناء الخام** من السيرفر أو الـ plugin. الخطأ بيعدّي على `failure.displayMessage(overrides:)`.

---

## 20) النصوص AR / EN

| Key | عربي | English |
|---|---|---|
| chat_message_hint | مراسلة | Message |
| chat_add_caption | أضف تعليقاً... | Add a caption... |
| chat_attach_image | إرفاق صورة | Attach image |
| common_camera / common_gallery | الكاميرا / معرض الصور | Camera / Gallery |
| common_send | إرسال | Send |
| chat_you | أنت | You |
| chat_customer | العميل | Customer |
| chat_image | صورة | Image |
| chat_file | ملف | File |
| chat_voice_message | رسالة صوتية | Voice message |
| chat_image_loading / chat_image_failed | جاري التحميل / تعذر تحميل الصورة | Loading / Couldn't load the image |
| chat_open_file | فتح الملف | Open file |
| chat_message_unavailable | هذه الرسالة غير متاحة | This message is unavailable |
| chat_not_sent | لم يتم الإرسال | Not sent |
| common_retry / common_delete | إعادة المحاولة / حذف | Retry / Delete |
| chat_status_sending / sent / read | جاري الإرسال / تم الإرسال / تمت القراءة | Sending / Sent / Read |
| common_today / common_yesterday | اليوم / أمس | Today / Yesterday |
| common_am / common_pm | ص / م | AM / PM |
| chat_new_messages | رسائل جديدة | New messages |
| chat_jump_latest | الانتقال إلى أحدث الرسائل | Jump to latest messages |
| chat_typing / chat_someone_typing | يكتب الآن… / جاري الكتابة… | is typing… / Typing… |
| chat_offline_banner | أنت غير متصل بالإنترنت حالياً | You're currently offline |
| chat_reconnecting | جاري إعادة الاتصال… | Reconnecting… |
| chat_live_unavailable | التحديث المباشر غير متاح، يتم تحديث الرسائل تلقائياً | Live updates unavailable — messages refresh automatically |
| chat_loading_messages | جاري تحميل الرسائل | Loading messages |
| chat_load_failed | تعذر تحميل الرسائل | Couldn't load messages |
| chat_older_failed | تعذر تحميل الرسائل الأقدم | Couldn't load older messages |
| chat_empty_title / chat_empty_body | ابدأ المحادثة / لا توجد رسائل بعد. اكتب رسالتك الأولى. | Start the conversation / No messages yet. Write your first message. |
| chat_reply_action | رد | Reply |
| chat_reply_cancel | إلغاء الرد | Cancel reply |
| chat_replying_to | ردًا على | Replying to |
| chat_reply_not_loaded | الرسالة الأصلية غير محمّلة | Original message not loaded |
| chat_voice_record | تسجيل رسالة صوتية | Record a voice message |
| chat_voice_hold_hint | اضغط مطولًا للتسجيل، وارفع إصبعك للإرسال | Hold to record, release to send |
| chat_voice_slide_cancel | اسحب للإلغاء | Slide to cancel |
| chat_voice_lock_hint | اسحب لأعلى للتسجيل بدون الضغط | Slide up to record hands-free |
| chat_voice_recording | جاري التسجيل | Recording |
| chat_voice_stop / chat_voice_delete / chat_voice_send | إيقاف التسجيل / حذف التسجيل / إرسال الرسالة الصوتية | Stop recording / Delete recording / Send voice message |
| chat_voice_too_short | التسجيل قصير جدًا | The recording is too short |
| chat_voice_max_reached | وصلت للحد الأقصى (5 دقائق) وتم إرسال التسجيل | Reached the 5-minute limit; the recording was sent |
| chat_voice_permission_denied | اسمح لتطبيق رسالة باستخدام الميكروفون من الإعدادات لإرسال رسائل صوتية | Allow Resaala to use the microphone in Settings to send voice messages |
| chat_voice_start_failed | تعذر بدء التسجيل، حاول مرة أخرى | Could not start recording. Try again |
| chat_voice_play / pause / retry | تشغيل الرسالة الصوتية / إيقاف مؤقت / إعادة تحميل الرسالة الصوتية | Play voice message / Pause / Reload voice message |
| chat_voice_seek / chat_voice_speed | موضع التشغيل / سرعة التشغيل | Playback position / Playback speed |
| chat_internal_note / _hint / _toggle | ملاحظة داخلية / اكتب ملاحظة داخلية / وضع الملاحظة الداخلية | Internal note / Write an internal note / Internal note mode |
| chat_actions | خيارات المحادثة | Conversation options |
| chat_assign_to_me / chat_assigned_success | تعيين المحادثة لي / تم تعيين المحادثة لك | Assign to me / The conversation is now assigned to you |
| chat_assigned_to / chat_unassigned | مسندة إلى / غير مسندة | Assigned to / Unassigned |
| chat_forward / _confirm / _success | تحويل المحادثة / تحويل / تم تحويل المحادثة | Forward conversation / Forward / Conversation forwarded |
| chat_forward_to_employee / _department | موظف / قسم | Employee / Department |
| chat_forward_pick_hint | اختر موظفاً أو قسماً لتحويل المحادثة | Choose an employee or a department |
| chat_routed_away | تم تحويل هذه المحادثة إلى جهة أخرى | This conversation was routed elsewhere |
| chat_routed_away_composer | لم يعد بإمكانك الرد على هذه المحادثة | You can no longer reply to this conversation |
| chat_mute / chat_unmute | كتم الإشعارات / إلغاء كتم الإشعارات | Mute notifications / Unmute notifications |
| chat_muted / chat_unmuted | تم كتم إشعارات هذه المحادثة / تم تفعيل إشعارات هذه المحادثة | Notifications muted… / Notifications turned on… |
| chat_favorite_add / _remove | إضافة إلى المفضلة / إزالة من المفضلة | Add to favorites / Remove from favorites |
| chat_favorite_added / _removed | تمت الإضافة إلى المفضلة / تمت الإزالة من المفضلة | Added to favorites / Removed from favorites |
| common_promotional / chat_public_message_tag | ترويجي / عام | Promotional / Public |
| chat_offer_fallback / chat_public_fallback | عرض ترويجي جديد / رسالة جديدة من الشركة | New promotional offer / New message from the company |
| chat_card_photos / chat_card_open | صور / اضغط مرتين لعرض التفاصيل | photos / Double tap to view details |
| chat_start_chat | إبدأ المحادثة | Start chat |
| chat_new_staff_title | محادثة جديدة | New chat |
| chat_search_employee | بحث .. | Search colleagues |
| chat_select_colleague | اختر زميلاً لبدء المحادثة | Select a colleague to start chatting |
| image_too_large | حجم الصورة المختارة كبير جداً | The selected image is too large |
| permission_required | يلزم منح الإذن للمتابعة | Permission is required to continue |
| media_load_failed | تعذر تحميل الوسائط | Media could not be loaded |

---

## 21) الصلاحيات والإعدادات الأصلية

**iOS (`Info.plist`)**:

- `NSMicrophoneUsageDescription`: "يستخدم تطبيق رسالة الميكروفون فقط عندما تضغط مطولًا على زر التسجيل لإرسال رسالة صوتية في محادثة."
- `NSCameraUsageDescription`: "…الكاميرا فقط عندما تختار التقاط صورة لإرسالها في محادثة أو لصورة ملفك الشخصي."
- `NSPhotoLibraryUsageDescription`: "…معرض الصور فقط عندما تختار صورة لإرسالها في محادثة أو لصورة ملفك الشخصي."

**Android (`AndroidManifest.xml`)**:

- `android.permission.RECORD_AUDIO`.
- `UCropActivity` بـ theme `Theme.AppCompat.Light.NoActionBar` (من غيره قص الصور بيكرش).
- `proguard-rules.pro`: `-dontwarn okhttp3.**` و`-dontwarn okio.**` (uCrop، من غيرهم الـ release build بيفشل في R8).

**الـ DI**: `voice_module.dart` بيسجل `VoiceEngine` كـ lazySingleton و`VoiceRecorder` كـ factory.

- لو مش متسجّلين (زي في الـ widget tests)، الصوت بيتقفل تلقائيًا.

---

## 22) قواعد RTL والإتاحة (Accessibility)

### الاتجاه

| العنصر | السلوك |
|---|---|
| أماكن الفقاعات | ثابتة: رسايلي يمين والواردة شمال، في اللغتين |
| "يكتب الآن" | شمال دايمًا |
| السحب للرد | لليمين فيزيائيًا في اللغتين، و↩ مايتعكسش |
| ▶ زر التشغيل | مايتعكسش |
| سهم الإرسال | مرسوم للعربي، بيتعكس في الإنجليزي |
| الموجة | بتبدأ من البداية (يمين في العربي) |
| الضغط على الموجة | بيتحسب حسب الاتجاه |
| "اسحب للإلغاء" | السحب ناحية البداية |
| السهم في "اسحب للإلغاء" | `arrow_right` في العربي |
| الأرقام (الوقت، المدة، السرعة) | `TextDirection.ltr` |
| أسماء الملفات | `TextDirection.ltr` |

### الإتاحة

- **أهداف الضغط ≥ 48.**
- **Semantics:**
  - كل فقاعة label واحد.
  - الموجة slider ±5 ث.
  - السحب للرد custom action.
  - "يكتب الآن" والبانر والوقت المنقضي liveRegion.
  - فاصل اليوم header.
- **قارئ الشاشة:** الضغطة العادية على المايك بتبدأ تسجيل مقفول.
- **تقليل الحركة:** نقطة التسجيل مابتومضش.
- **تكبير الخط:** قياس الوقت في آخر السطر بيستخدم `MediaQuery.textScalerOf`.

---

## 23) الاختبارات

143 اختبار في `test/features/chat/` + 2 في `packages/app_voice/test/`. أهمها:

| الملف | بيغطي |
|---|---|
| `chat_thread_cubit_test.dart` | التحميل والـ paging والإرسال والترتيب والفشل والإعادة والتكرار مع الـ hub والقراءة (+ إن رسالتي بتحرك علامة القراءة) والـ typing والـ realtime |
| `chat_bubble_meta_test.dart` | التجميع في نفس الدقيقة، والوقت والعلامات جوه آخر فقاعة، والسحب للرد على الكارت |
| `chat_image_caption_test.dart` | المحادثة القصيرة من فوق، والصورة + التعليق رسالة واحدة |
| `chat_image_viewer_test.dart` | الـ viewer بيعرض المرسل ("أنت" أو اسم الزميل) واليوم والوقت والتعليق |
| `chat_reply_test.dart` | الاقتباس والشريط والـ parse والقفز للأصل |
| `chat_voice_test.dart` / `chat_voice_autoplay_test.dart` | التسجيل والحالات والتشغيل والتشغيل التلقائي للي بعدها |
| `chat_channels_test.dart` / `client_chat_channel_test.dart` | ربط أحداث الـ hub والـ join args |
| `client_chat_polling_test.dart` / `chat_thread_view_lifecycle_test.dart` | الـ polling والـ backoff والخلفية والصفحات اللي فوق الشات |
| `employee_*_view_test.dart` | الملاحظة الداخلية والتعيين والتحويل وشات الزملاء |
| `app_voice/test/voice_cache_key_test.dart` | مفتاح الكاش من غير query |

- الـ widget tests بتستخدم `localized_widget_harness.dart`، وده بيسمح بـ pump واحد بلغة واحدة لكل ملف.
- `pumpChat` بيستخدم مقاس `1125×2436` @3x.
- المطلوب تغطيته: AR / EN، و RTL / LTR، وتكبير الخط، والـ semantics، والنجاح والفشل والإلغاء والتزامن والـ dispose.

---

## 24) قيود معروفة ومتطلبات الباك-إند

- **الرد:** `replyToMessageId` / `replyTo` لسه مش متفعّل في الـ API، فالتطبيق مش بيبعته إلا بـ `MESSAGE_REPLY_API=true`.
- **رسالتي بتتحسب غير مقروءة عندي:** السيرفر بيرجّع `unreadCount=1` لما آخر رسالة تكون بتاعتي، حتى بعد `POST read`. اتبلّغ في `BACKEND_REQUEST_2026-10-12.md`.
- **الأوقات:** لازم UTC بـ `Z`. التطبيق بيقرا الوقت اللي من غير zone على إنه UTC.
- **روابط الصوت الموقّعة:** المسار لازم يفضل ثابت (الـ query بس اللي يتغير)، عشان الكاش.
- **تفاصيل الموافقة (approval) مفيهاش `createdAt`**: التطبيق بياخده من القائمة.
- **`JoinConversation` للعميل محتاج arg تاني** (`companyId ?? 0`)، حتى لو السيرفر بيتجاهله.
- **`MessageReceived` للموظف مفيهوش `senderName`**: رسالة الزميل اللي اسمه مش معروف بتعمل REST refresh.

---

## 25) Checklist النقل لمشروع جديد

1. انسخ `lib/src/features/common/chat_ui/` و`packages/app_voice/` كما هم.
2. نفّذ لكل نوع شات:
   - `XChatCubit extends ChatThreadCubit` (الـ 6 دوال في §1).
   - `XChatChannel extends HubChatChannel` (`join`، `leave`، `setTyping`، `bindEvents`).
   - الـ data source بالـ endpoints بتاعة المشروع.
3. الشاشة: `ChatThreadView<XChatCubit>(header: (ctx, state) => ChatHeader(...), peerName:, peerAvatarUrl:)`.
4. سجّل `VoiceEngine` و`VoiceRecorder` في الـ DI (`voice_module.dart`)، وحط `supportsVoice => true`.
5. ضيف صلاحيات المايك والكاميرا والصور (iOS + Android) وإعدادات uCrop وR8.
6. انسخ مفاتيح `chat_*` من §20، وغيّر اسم التطبيق في رسالة صلاحية المايك.
7. بدّل `AppColors` (البراند) والخط. **خلي `readBlue #53BDEB` زي ما هو.**
8. انسخ الأصول:
   - `assets/svg/app_svg/sent.svg`، `link_02.svg`، `favourite.svg`.
   - `assets/images/typing_dots.png`، `avatar_customer.png`، `avatar_employee.png`.
9. اتأكد من الباك-إند:
   - `clientMessageId` لمنع التكرار.
   - `peerLastReadMessageId` في الصفحة.
   - `attachmentKind` و`attachmentDurationSeconds`.
   - UTC بـ `Z`.
   - رسايل المستخدم متتحسبش غير مقروءة عنده.
10. شغّل اختبارات `test/features/chat/` بعد ما تغيّر الـ fakes.
11. **اختبر يدويًا على جهاز** (زي ما اتعمل هنا):
    - صورة + نص في رسالة واحدة، وتفضل واحدة بعد إعادة التحميل.
    - ⏱ ← ✓ ← ✓✓.
    - السحب للرد والقفز للأصل.
    - التسجيل: ضغط، إلغاء، قفل، مراجعة، و5 دقايق.
    - التشغيل التلقائي للصوت اللي بعده.
    - التاريخ العائم.
    - المحادثة القصيرة بتبدأ من فوق.
    - الخلفية / الرجوع.
    - أوفلاين.
    - AR / EN.
