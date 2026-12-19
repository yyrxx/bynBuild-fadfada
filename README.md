# FADFADA · فضفضة

تطبيق Flutter (أندرويد) + Supabase (قاعدة بيانات + حسابات + أمان) + لوحة إدارة.

## الإعداد (مرة واحدة)

1. أنشئ مشروعًا في https://supabase.com ثم افتح **SQL Editor** والصق محتوى `supabase/schema.sql` ونفّذه.
2. **Authentication → Providers**: فعّل **Anonymous sign-ins** (للدخول كزائر).
   اختياريًا: عطّل **Confirm email** إذا أردت دخولًا فوريًا بعد التسجيل.
3. **Project Settings → API**: انسخ `Project URL` و `anon public key`.
4. في مستودع GitHub: **Settings → Secrets and variables → Actions → New repository secret**
   - `SUPABASE_URL`
   - `SUPABASE_ANON_KEY`
5. ارفع المشروع (push). من تبويب **Actions** نزّل الملف `fadfada-apk` وفيه `app-release.apk`.

## حساب المشرف

سجّل حسابًا بالبريد داخل التطبيق، ثم نفّذ في SQL Editor:

```sql
update public.profiles set is_admin = true
where id = (select id from auth.users where email = 'you@example.com');
```

افتح `admin/index.html` في المتصفح، أدخل Supabase URL و anon key وبيانات المشرف.

## ملاحظات

- المجهولية: واجهات القراءة لا تُرجع معرّف الكاتب أبدًا. المعرّف الداخلي يصل إليه المشرف فقط.
- الفلترة: يمنع الخادم البريد والروابط والأرقام الطويلة والكلمات الممنوعة (جدول `banned_words`)، ويحدّد 5 منشورات و30 تعليقًا في الساعة لكل حساب.
- المحتوى الذي يشير إلى خطر على صاحبه يظهر له تنبيه دعم قبل النشر، ويُعلَّم للمشرف في اللوحة.
- 5 بلاغات من حسابات مختلفة تخفي المنشور تلقائيًا إلى أن يراجعه المشرف.
- لتقليل إساءة الاستخدام عبر حسابات الزوار، فعّل CAPTCHA من إعدادات Authentication في Supabase.
