import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

const kUrl = String.fromEnvironment('SUPABASE_URL');
const kKey = String.fromEnvironment('SUPABASE_ANON_KEY');
SupabaseClient get db => Supabase.instance.client;

late SharedPreferences prefs;
final langN = ValueNotifier<String?>(null);
final themeN = ValueNotifier<ThemeMode>(ThemeMode.dark);
final refreshTick = ValueNotifier<int>(0);

const cats = ['general', 'love', 'family', 'work', 'study', 'health', 'friends', 'dreams'];

// ---------- translations: [ar, en] ----------
const _s = <String, List<String>>{
  'tagline': ['ارمِ ما في قلبك… دون أن يعرفك أحد', 'Say what is on your heart… anonymously'],
  'setup_t': ['التطبيق غير مهيّأ بعد', 'App is not configured yet'],
  'setup_m': [
    'أضف SUPABASE_URL و SUPABASE_ANON_KEY كأسرار (Secrets) في مستودع GitHub ثم أعد تشغيل البناء.',
    'Add SUPABASE_URL and SUPABASE_ANON_KEY as GitHub repository secrets, then re-run the build.'
  ],
  'home': ['الرئيسية', 'Home'],
  'explore': ['استكشاف', 'Explore'],
  'me': ['حسابي', 'Me'],
  'vent': ['فضفض', 'Vent'],
  'all': ['الكل', 'All'],
  'latest': ['الأحدث', 'Latest'],
  'top': ['الأكثر تفاعلاً', 'Top'],
  'cat_general': ['عام', 'General'],
  'cat_love': ['حب وعلاقات', 'Love'],
  'cat_family': ['عائلة', 'Family'],
  'cat_work': ['عمل', 'Work'],
  'cat_study': ['دراسة', 'Study'],
  'cat_health': ['صحة نفسية', 'Wellbeing'],
  'cat_friends': ['أصدقاء', 'Friends'],
  'cat_dreams': ['أحلام وطموح', 'Dreams'],
  'email': ['البريد الإلكتروني', 'Email'],
  'password': ['كلمة المرور', 'Password'],
  'login': ['تسجيل الدخول', 'Sign in'],
  'signup': ['إنشاء حساب', 'Create account'],
  'to_login': ['لديك حساب؟ سجّل الدخول', 'Have an account? Sign in'],
  'to_signup': ['ليس لديك حساب؟ أنشئ حساباً', 'No account? Create one'],
  'guest': ['المتابعة كزائر', 'Continue as guest'],
  'check_mail': ['تم إنشاء الحساب. أكّد بريدك الإلكتروني ثم سجّل الدخول.', 'Account created. Confirm your email, then sign in.'],
  'priv_note': ['بريدك لا يظهر لأحد، ومنشوراتك مجهولة دائماً.', 'Your email is never shown. Your posts are always anonymous.'],
  'v_email': ['أدخل بريداً إلكترونياً صحيحاً', 'Enter a valid email'],
  'v_pass': ['كلمة المرور 6 أحرف على الأقل', 'Password must be at least 6 characters'],
  'new_vent': ['فضفضة جديدة', 'New vent'],
  'hint': ['اكتب ما في قلبك…', 'Write what is on your heart…'],
  'category': ['التصنيف', 'Category'],
  'publish': ['نشر', 'Publish'],
  'confirm_pub': ['نشر الفضفضة؟', 'Publish this vent?'],
  'confirm_pub_msg': ['سيتم نشرها باسم مجهول.', 'It will be posted anonymously.'],
  'cancel': ['إلغاء', 'Cancel'],
  'ok': ['تأكيد', 'Confirm'],
  'save': ['حفظ', 'Save'],
  'posted': ['تم النشر', 'Published'],
  'too_short': ['اكتب 3 أحرف على الأقل', 'Write at least 3 characters'],
  'crisis_t': ['نحن معك', 'We are with you'],
  'crisis_m': [
    'يبدو أنك تمر بوقت صعب جداً. حياتك مهمة ولست وحدك. تواصل الآن مع خدمات الطوارئ في بلدك، أو مع شخص تثق به، أو مع مختص نفسي.\n\nيمكنك متابعة النشر إن أردت.',
    'It sounds like you are going through a very hard time. Your life matters and you are not alone. Please contact your local emergency services, someone you trust, or a mental health professional now.\n\nYou can still publish if you wish.'
  ],
  'edit': ['تعديل', 'Edit'],
  'continue_pub': ['متابعة النشر', 'Publish anyway'],
  'post': ['المنشور', 'Post'],
  'comments': ['التعليقات', 'Comments'],
  'no_comments': ['لا توجد تعليقات بعد، كن أول من يرد', 'No comments yet. Be the first.'],
  'add_comment': ['اكتب تعليقاً…', 'Write a comment…'],
  'comments_off': ['التعليقات معطّلة على هذا المنشور', 'Comments are turned off for this post'],
  'anon': ['مجهول', 'Anonymous'],
  'copy_link': ['نسخ رابط المنشور', 'Copy post link'],
  'link_copied': ['تم نسخ الرابط', 'Link copied'],
  'report': ['إبلاغ', 'Report'],
  'report_why': ['سبب البلاغ', 'Reason for report'],
  'reported': ['تم إرسال البلاغ، شكراً لك', 'Report sent. Thank you'],
  'r_spam': ['محتوى مزعج', 'Spam'],
  'r_harass': ['تنمر أو تحرش', 'Bullying or harassment'],
  'r_hate': ['كراهية أو عنف', 'Hate or violence'],
  'r_self': ['خطر على النفس أو الغير', 'Danger to self or others'],
  'r_other': ['أخرى', 'Other'],
  'block': ['حظر صاحب المنشور', 'Block author'],
  'block_c': ['حظر صاحب التعليق', 'Block commenter'],
  'block_confirm': ['لن ترى محتوى هذا المستخدم بعد الآن.', 'You will no longer see this user\'s content.'],
  'blocked': ['تم الحظر', 'Blocked'],
  'delete': ['حذف', 'Delete'],
  'deleted': ['تم الحذف', 'Deleted'],
  'sure': ['هل أنت متأكد؟', 'Are you sure?'],
  'disable_cm': ['تعطيل التعليقات', 'Turn off comments'],
  'enable_cm': ['تفعيل التعليقات', 'Turn on comments'],
  'post_gone': ['هذا المنشور غير متاح', 'This post is not available'],
  'empty': ['لا توجد منشورات هنا بعد', 'No posts here yet'],
  'retry': ['إعادة المحاولة', 'Retry'],
  'search': ['ابحث في الفضفضات…', 'Search vents…'],
  'trending_now': ['المواضيع الرائجة هذا الأسبوع', 'Trending this week'],
  'notifs': ['الإشعارات', 'Notifications'],
  'n_comment': ['تعليق جديد على فضفضتك', 'New comment on your vent'],
  'no_notifs': ['لا توجد إشعارات', 'No notifications'],
  'set_nick': ['الاسم المستعار', 'Nickname'],
  'nick_hint': ['اختياري، حتى 20 حرفاً', 'Optional, up to 20 characters'],
  'saved': ['المحفوظات', 'Saved'],
  'my_posts': ['منشوراتي', 'My posts'],
  'settings': ['الإعدادات', 'Settings'],
  'logout': ['تسجيل الخروج', 'Sign out'],
  'guest_acc': ['حساب زائر', 'Guest account'],
  'guest_warn': ['حساب الزائر مرتبط بهذا الجهاز، وإذا سجلت الخروج فلن تستطيع استرجاعه.', 'A guest account lives on this device only. If you sign out you cannot get it back.'],
  'language': ['اللغة', 'Language'],
  'theme': ['المظهر', 'Theme'],
  'th_dark': ['داكن', 'Dark'],
  'th_light': ['فاتح', 'Light'],
  'th_sys': ['النظام', 'System'],
  'notif_set': ['إشعارات التعليقات', 'Comment notifications'],
  'privacy': ['الخصوصية', 'Privacy'],
  'show_nick': ['إظهار اسمي المستعار على منشوراتي', 'Show my nickname on my posts'],
  'unblock_all': ['إلغاء حظر الجميع', 'Unblock everyone'],
  'unblocked': ['تم إلغاء الحظر', 'Unblocked'],
  'delete_acc': ['حذف الحساب وكل بياناتي', 'Delete account and all my data'],
  'delete_acc_msg': ['سيتم حذف حسابك وجميع منشوراتك وتعليقاتك نهائياً.', 'Your account, posts and comments will be permanently deleted.'],
  'privacy_pol': ['كيف نحمي خصوصيتك', 'How we protect your privacy'],
  'privacy_txt': [
    'لا يظهر بريدك ولا هويتك لأي مستخدم. كل منشور مرتبط بمعرّف داخلي لا يُعرض للآخرين. قد تصل الإدارة إلى هذا المعرّف عند الضرورة الأمنية والقانونية فقط.',
    'Your email and identity are never shown to other users. Each post is tied to an internal ID that is never shown. Moderators may use it only when security or legal need requires.'
  ],
  'ago_now': ['الآن', 'now'],
  'ago_m': ['منذ {n} د', '{n}m ago'],
  'ago_h': ['منذ {n} س', '{n}h ago'],
  'ago_d': ['منذ {n} يوم', '{n}d ago'],
  'e_net': ['لا يوجد اتصال بالإنترنت', 'No internet connection'],
  'e_gen': ['حدث خطأ، حاول مرة أخرى', 'Something went wrong. Try again'],
  'e_RATE_LIMIT': ['محاولات كثيرة، انتظر قليلاً ثم أعد المحاولة', 'Too many attempts. Please wait a bit'],
  'e_BAD_CONTENT': ['المحتوى يخالف قواعد المجتمع', 'This content breaks community rules'],
  'e_PERSONAL_INFO': ['لا يُسمح بنشر معلومات شخصية (أرقام هاتف أو بريد أو روابط)', 'Personal info (phone numbers, emails, links) is not allowed'],
  'e_BANNED_USER': ['حسابك موقوف', 'Your account is suspended'],
  'e_COMMENTS_OFF': ['التعليقات معطّلة على هذا المنشور', 'Comments are off for this post'],
  'e_login': ['البريد أو كلمة المرور غير صحيحة', 'Wrong email or password'],
  'e_exists': ['هذا البريد مسجّل مسبقاً', 'This email is already registered'],
  'e_pass': ['كلمة المرور غير مقبولة', 'Password not accepted'],
  'e_confirm': ['أكّد بريدك الإلكتروني أولاً', 'Confirm your email first'],
  'e_anon': ['الدخول كزائر غير مفعّل على الخادم', 'Guest sign-in is disabled on the server'],
};

extension Ctx on BuildContext {
  String t(String k) {
    final v = _s[k];
    if (v == null) return k;
    return v[Localizations.localeOf(this).languageCode == 'ar' ? 0 : 1];
  }

  bool get dark => Theme.of(this).brightness == Brightness.dark;
  ColorScheme get cs => Theme.of(this).colorScheme;
}

// ---------- helpers ----------
String errText(BuildContext c, Object e) {
  final m = e is PostgrestException
      ? e.message
      : e is AuthException
          ? e.message
          : e.toString();
  for (final k in ['RATE_LIMIT', 'BAD_CONTENT', 'PERSONAL_INFO', 'BANNED_USER', 'COMMENTS_OFF']) {
    if (m.contains(k)) return c.t('e_$k');
  }
  if (m.contains('SocketException') || m.contains('ClientException') || m.contains('Failed host lookup') || m.contains('Network')) {
    return c.t('e_net');
  }
  if (e is AuthException) {
    final l = m.toLowerCase();
    if (l.contains('invalid login')) return c.t('e_login');
    if (l.contains('already')) return c.t('e_exists');
    if (l.contains('not confirmed')) return c.t('e_confirm');
    if (l.contains('anonymous')) return c.t('e_anon');
    if (l.contains('password')) return c.t('e_pass');
    return m;
  }
  return c.t('e_gen');
}

void toast(BuildContext c, String m) {
  ScaffoldMessenger.of(c)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(m)));
}

Future<bool> confirm(BuildContext c, String title, [String? msg]) async {
  final r = await showDialog<bool>(
    context: c,
    builder: (d) => AlertDialog(
      title: Text(title),
      content: msg == null ? null : Text(msg),
      actions: [
        TextButton(onPressed: () => Navigator.pop(d, false), child: Text(c.t('cancel'))),
        FilledButton(onPressed: () => Navigator.pop(d, true), child: Text(c.t('ok'))),
      ],
    ),
  );
  return r ?? false;
}

String ago(BuildContext c, String iso) {
  final d = DateTime.now().difference(DateTime.parse(iso));
  if (d.inMinutes < 1) return c.t('ago_now');
  if (d.inMinutes < 60) return c.t('ago_m').replaceAll('{n}', '${d.inMinutes}');
  if (d.inHours < 24) return c.t('ago_h').replaceAll('{n}', '${d.inHours}');
  return c.t('ago_d').replaceAll('{n}', '${d.inDays}');
}

final _crisis = RegExp(
    r'(انتحر|اقتل نفسي|أقتل نفسي|ابي اموت|أبي أموت|اريد ان اموت|أريد أن أموت|انهي حياتي|أنهي حياتي|suicide|kill myself|end my life|want to die)',
    caseSensitive: false);
bool crisisText(String s) => _crisis.hasMatch(s);

AppBar bar(BuildContext c, String title, {List<Widget>? actions}) => AppBar(
      title: Text(title, style: const TextStyle(fontWeight: FontWeight.w700)),
      centerTitle: true,
      elevation: 0,
      scrolledUnderElevation: 0,
      surfaceTintColor: Colors.transparent,
      backgroundColor: c.dark ? const Color(0xFF0B1030) : const Color(0xFFF4F3FF),
      actions: actions,
    );

InputDecoration deco(BuildContext c, String hint, {Widget? prefix}) => InputDecoration(
      hintText: hint,
      prefixIcon: prefix,
      filled: true,
      fillColor: c.dark ? const Color(0x14FFFFFF) : Colors.white,
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
    );

// ---------- shared widgets ----------
class Bg extends StatelessWidget {
  final Widget child;
  const Bg({super.key, required this.child});
  @override
  Widget build(BuildContext c) => Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: c.dark ? const [Color(0xFF090D25), Color(0xFF17113D), Color(0xFF21134C)] : const [Color(0xFFF7F6FF), Color(0xFFEDEAFF), Color(0xFFE3E7FF)],
          ),
        ),
        child: child,
      );
}

class Glass extends StatelessWidget {
  final Widget child;
  final EdgeInsets pad;
  final VoidCallback? onTap;
  const Glass({super.key, required this.child, this.pad = const EdgeInsets.all(16), this.onTap});
  @override
  Widget build(BuildContext c) {
    final d = c.dark;
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
      decoration: BoxDecoration(
        color: d ? const Color(0xFF211F49) : const Color(0xFFFFFFFF),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: d ? const Color(0xFF39345F) : const Color(0xFFE1DEFA)),
        boxShadow: d ? [const BoxShadow(color: Color(0x22000000), blurRadius: 16, offset: Offset(0, 6))] : [const BoxShadow(color: Color(0x120E0A3D), blurRadius: 14, offset: Offset(0, 5))],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: onTap,
          child: Padding(padding: pad, child: child),
        ),
      ),
    );
  }
}

class Logo extends StatelessWidget {
  const Logo({super.key});
  @override
  Widget build(BuildContext c) => Column(mainAxisSize: MainAxisSize.min, children: [
        Container(
          width: 84,
          height: 84,
          decoration: const BoxDecoration(
            shape: BoxShape.circle,
            gradient: LinearGradient(colors: [Color(0xFF8B7BFF), Color(0xFF2D9CFF)], begin: Alignment.topLeft, end: Alignment.bottomRight),
          ),
          child: const Icon(Icons.forum_rounded, color: Colors.white, size: 40),
        ),
        const SizedBox(height: 14),
        const Text('FADFADA', style: TextStyle(fontSize: 26, fontWeight: FontWeight.w800, letterSpacing: 3)),
      ]);
}

class Avatar extends StatelessWidget {
  final String seed;
  final double r;
  const Avatar({super.key, required this.seed, this.r = 18});
  @override
  Widget build(BuildContext c) {
    final hue = (seed.hashCode.abs() % 360).toDouble();
    return CircleAvatar(
      radius: r,
      backgroundColor: HSLColor.fromAHSL(1, hue, 0.55, 0.5).toColor(),
      child: Icon(Icons.person_outline_rounded, color: Colors.white, size: r * 1.1),
    );
  }
}

class ErrBox extends StatelessWidget {
  final String msg;
  final VoidCallback onRetry;
  const ErrBox({super.key, required this.msg, required this.onRetry});
  @override
  Widget build(BuildContext c) => Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            const Icon(Icons.cloud_off_rounded, size: 48),
            const SizedBox(height: 12),
            Text(msg, textAlign: TextAlign.center),
            const SizedBox(height: 14),
            FilledButton.tonal(onPressed: onRetry, child: Text(c.t('retry'))),
          ]),
        ),
      );
}

class CatBar extends StatelessWidget {
  final String? sel;
  final ValueChanged<String?> onSel;
  const CatBar({super.key, required this.sel, required this.onSel});
  @override
  Widget build(BuildContext c) => SizedBox(
        height: 46,
        child: ListView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 12),
          children: [
            for (final k in <String?>[null, ...cats])
              Padding(
                padding: const EdgeInsetsDirectional.only(end: 8),
                child: ChoiceChip(
                  label: Text(k == null ? c.t('all') : c.t('cat_$k')),
                  selected: sel == k,
                  onSelected: (_) => onSel(k),
                ),
              ),
          ],
        ),
      );
}
