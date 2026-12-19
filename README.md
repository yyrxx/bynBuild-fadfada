# فَضْفَضَة — Fadfada

تطبيق تواصل اجتماعي عربي كامل (Flutter + Supabase) يركّز على الخصوصية والنشر المجهول.
هذا المستودع يحتوي **تطبيقًا حقيقيًا** يعمل مع قاعدة بيانات Supabase، وليس واجهات تجريبية:
كل زر متصل بجدول/سياسة/دالة على الخادم.

---

## 1) ما الموجود داخل المشروع

```
lib/
  main.dart                 تشغيل التطبيق + بوابة الجلسة (AuthGate)
  app_state.dart            الحالة العامة: الثيم/اللغة + جلسة المستخدم وملفه
  core/
    config.dart             مفاتيح البناء (dart-define) + أسماء المفاتيح المحلية
    theme.dart              الهوية البصرية (أسود/بنفسجي/أزرق + Glassmorphism)
    l10n/strings.dart       تعريب كامل AR/EN لكل نصوص التطبيق
    utils/                  تحقق الحقول، تنسيق التواريخ والأرقام
    widgets/                GlassCard، Avatar، PagedList، حالات التحميل/الخطأ، البلاغات
  data/
    models.dart             Profile / Post / Comment / Story / Group / Notification ...
    repositories.dart       كل عمليات Supabase (Auth, Posts, Comments, Stories, Groups, Admin…)
    interaction_cache.dart  جلب حالة الإعجاب/الحفظ دفعة واحدة لكل صفحة (أداء)
  features/
    auth/                   ترحيب، تسجيل، دخول، استعادة كلمة المرور، ربط المشروع
    shell/                  الشريط السفلي + زر النشر
    feed/                   الصفحة الرئيسية + بطاقة المنشور + عرض الصور والفيديو
    post/                   إنشاء منشور، تفاصيل المنشور، شجرة التعليقات والردود
    stories/                شريط القصص، المشاهد، إنشاء قصة (24 ساعة)
    groups/                 المجموعات، الأعضاء، الطلبات، الإنشاء، الحذف
    explore/                البحث في المنشورات/المستخدمين/المجموعات + مقترحات
    notifications/          مركز الإشعارات (قراءة/حذف/تحديد الكل كمقروء)
    profile/                الملف الشخصي، المتابعات، تعديل الملف
    settings/               المظهر، اللغة، الخصوصية، كلمة المرور، الحظر
    admin/                  لوحة إدارة محمية على مستوى الخادم
supabase/migrations/        ملف SQL واحد: الجداول + العلاقات + RLS + Views + RPCs + Storage
.github/workflows/build.yml بناء APK تلقائيًا على GitHub Actions
tool/patch_android.py       ضبط AndroidManifest و Gradle بعد `flutter create`
```

---

## 2) إعداد Supabase (5 دقائق)

1. أنشئ مشروعًا جديدًا على <https://supabase.com>.
2. افتح **SQL Editor** → **New query** → الصق كامل محتوى
   `supabase/migrations/20260101000000_init.sql` → **Run**.
   الملف ينشئ:
   - الجداول: `profiles, follows, groups, group_members, group_join_requests, posts, comments,
     post_likes, comment_likes, saves, stories, story_views, notifications, reports, blocks`
   - كل العلاقات والمفاتيح والفهارس والعدّادات (Trigger‑based counters)
   - سياسات **RLS** لكل جدول + View مموّه `posts_feed` و`comments_feed` و`stories_active`
   - دوال الأمان: `is_admin`, `is_group_admin`, `can_view_post`, `join_group`, `respond_join_request` …
   - دوال الإدارة: `admin_stats`, `admin_ban_user`, `admin_set_role`, `admin_hide_post`, …
   - Bucket التخزين `fadfada-media` وسياساته.
3. **Authentication → Providers → Email**: فعّل Email.
   إن أردت تسجيلًا فوريًا بدون تأكيد بريد، أوقف **Confirm email** (للتجربة فقط).
4. أنشئ حسابك من التطبيق أولًا، ثم نفّذ في SQL Editor لتصبح مديرًا:

   ```sql
   update public.profiles set role = 'admin' where username = 'اسم_المستخدم_الخاص_بك';
   ```

5. من **Settings → API** انسخ:
   - `Project URL`
   - `anon public key`  ← هذا فقط يُستخدم داخل التطبيق
   > ⛔ لا تضع `service_role` في التطبيق أو في GitHub Secrets أبدًا. كل شيء هنا
   > يعتمد على RLS + دوال SECURITY DEFINER محمية، لا على مفتاح خدمة.

---

## 3) البناء على GitHub Actions (تلقائي)

1. ارفع محتويات هذا المجلد إلى مستودع GitHub (الـ workflow داخل `.github/workflows`).
2. **Settings → Secrets and variables → Actions → New repository secret**:

   | الاسم | القيمة |
   |---|---|
   | `SUPABASE_URL` | `https://xxxx.supabase.co` |
   | `SUPABASE_ANON_KEY` | مفتاح anon العام |

3. اذهب إلى **Actions → Build Fadfada APK → Run workflow**.
4. بعد الانتهاء نزّل الـ Artifact باسم `fadfada-apk` → بداخله `fadfada-release.apk`.

الـ workflow يقوم بـ:
`flutter create --platforms=android` (توليد ملفات أندرويد) → `patch_android.py`
→ `flutter pub get` → `flutter analyze` (لا يوقف البناء) → `flutter build apk --release`
مع حقن مفاتيح Supabase عبر `--dart-define`.

### بناء محلي

```bash
flutter create --platforms=android --org com.fadfada --project-name fadfada .
python3 tool/patch_android.py
flutter pub get
flutter build apk --release \
  --dart-define=SUPABASE_URL="https://xxxx.supabase.co" \
  --dart-define=SUPABASE_ANON_KEY="eyJhbGciOi..."
```

إن بنيت الـ APK بدون المفتاحين، سيظهر عند أول تشغيل **شاشة ربط المشروع**:
تلصق `Project URL` + `anon key` مرة واحدة وتُحفظ محليًا على الجهاز.

---

## 4) نموذج الأمان (مطبّق في قاعدة البيانات لا في الواجهة)

- **النشر المجهول**: يُخزَّن `author_id` في الجدول (لأغراض الإدارة والحد من الإساءة)،
  لكن القراءة تمر عبر `posts_feed` / `comments_feed` التي تُرجع `NULL` لكل حقول الهوية
  عندما `is_anonymous = true`. لا يستطيع عميل عادي كشف صاحب المنشور عبر الـ API.
- **الحظر**: جدول `blocks` + دوال `is_blocked` تُستثني المنشورات والتعليقات والقصص،
  ومنع التفاعل (متابعة/إعجاب/تعليق) عبر Trigger يرفض العملية بـ `42501`.
- **الخصوصية**: أعلام `show_followers/show_following/show_groups` تُطبَّق في الواجهة،
  والحقول الحسّاسة في `profiles` محمية على مستوى الأعمدة (`grant update (col…)`)،
  بحيث لا يمكن للمستخدم تعديل `role / is_banned / العدّادات` حتى لو استدعى الـ API مباشرة.
- **لوحة الإدارة**: كل عملية إدارية هي RPC من نوع `SECURITY DEFINER` تتحقق من
  `is_admin()`/`is_super_admin()` على الخادم. إخفاء الأزرار ليس الحماية.
- **المجموعات الخاصة**: `can_view_group` تمنع قراءة المنشورات لغير الأعضاء،
  والانضمام يمر عبر `join_group` (طلب أو انضمام مباشر حسب نوع المجموعة).
- **التخزين**: السياسة تربط المسار بـ `{kind}/{auth.uid()}/{file}` — لا يمكن رفع أو حذف
  ملفات مستخدم آخر.

---

## 5) ما تم تنفيذه فعليًا

- حسابات: تسجيل/دخول/خروج/استعادة كلمة المرور/تغييرها، صورة شخصية وغلاف، اسم مستخدم فريد، نبذة.
- Main feed: منشورات نصية/صور/فيديو، أعجبني/تعليق/حفظ/مشاركة، حذف من الصاحب، إبلاغ،
  تغذية «متابعاتك»، ترقيم صفحات + سحب للتحديث + حالات فراغ/خطأ/تحميل.
- منشورات مجهولة + تعليقات مجهولة + إدارة منشوراتك المجهولة من تبويب «مجهولة» بملفك.
- قصص: صورة/فيديو، 24 ساعة، شريط أعلى الرئيسية، مشاهد مع عدّاد مشاهدات، حذف.
- مجموعات: إنشاء، عامة/خاصة، انضمام/طلب، قبول/رفض، أعضاء، ترقية مشرف، إزالة، مغادرة، حذف، منشورات داخل المجموعة.
- استكشاف: بحث في المنشورات/المستخدمين/المجموعات + الأكثر تفاعلًا + مقترحات.
- إشعارات: إعجاب/تعليق/رد/إعجاب بتعليق/متابعة/طلبات المجموعات، مقروء/غير مقروء، حذف، تحديد الكل.
- ملف شخصي: متابعة/إلغاء، قوائم المتابعين والمتابَعين، تبويبات (منشورات/صور/فيديو/مجهولة).
- إعدادات: الوضع الداكن/الفاتح/النظام، العربية/English مع RTL/LTR، خصوصية، حظر وإدارة المحظورين.
- لوحة إدارة: إحصائيات، إدارة المستخدمين (حظر/أدوار)، المنشورات (إخفاء/حذف)، المجموعات (حذف)، البلاغات (معالجة/تجاهل).
- أداء: Pagination، جلب حالة الإعجاب/الحفظ دفعة واحدة لكل صفحة، تخزين صور مؤقت،
  عدم انهيار الشاشة عند فشل الشبكة (حالات خطأ مع إعادة المحاولة).

### خارج النطاق حاليًا (بصراحة)
- **Push notifications** (FCM) غير مضافة: الإشعارات تُخزَّن في قاعدة البيانات وتظهر داخل
  مركز الإشعارات عند التحديث، بدون تنبيه نظام.
- تحديث القوائم تلقائيًا دون سحب (Realtime) غير مفعّل؛ يمكن إضافته لاحقًا عبر
  `supabase.channel(...)`.
- حذف ملفات Storage تلقائيًا عند حذف المنشور/القصة غير مربوط (السجل يُحذف، والملف يبقى).
  يمكن أتمتته بدالة Edge Function.
- حذف القصص المنتهية: يوجد `cleanup_expired_stories()` — جدولها بـ `pg_cron` إن أردت.

---

## 6) ملاحظات تشغيل

- Android 6.0+ (minSdk 23). التطبيق Responsive من 320px وحتى الأجهزة اللوحية.
- حجم رفع الوسائط: حتى 50MB للملف (حد الـ bucket)، وفيديو المنشورات حتى 3 دقائق من المعرض.
- إن ظهرت رسالة صلاحيات عند أول رفع صورة، فهي ناتجة عن رفض إذن الوسائط من النظام.

---

## English (quick)

Fadfada is a full Flutter + Supabase anonymous‑first social app.
1. Run `supabase/migrations/20260101000000_init.sql` in the Supabase SQL editor.
2. Add `SUPABASE_URL` + `SUPABASE_ANON_KEY` as GitHub Actions secrets.
3. Run the `Build Fadfada APK` workflow → download `fadfada-apk` → `fadfada-release.apk`.
4. Promote your first admin: `update public.profiles set role='admin' where username='you';`

Server‑side enforcement (RLS, masked views for anonymous content, SECURITY DEFINER admin RPCs,
column‑level grants, storage path policies) — the UI is never the security boundary.
