# البنية البرمجية — TAJWEED (المرحلة 1)

## المبدأ
Modular Architecture: كل قسم (feature) مستقل منطقياً في مجلد خاص
به (data + screens + engine)، ويعتمد على `lib/core/` فقط. لا
استيراد متقاطع بين الأقسام إلا عبر الواجهات المعلنة.

```
lib/
  main.dart                 # نقطة الدخول: prefs + db ثم التطبيق
  app.dart                  # MaterialApp + شريط التنقل السفلي (5)
  core/
    theme/  app_theme.dart   # نظام التصميم الموحد (ألوان/خطوط/مسافات)
            app_icons.dart   # أيقونات خطية موحدة فقط
    router/ app_router.dart  # المسارات المسماة
    db/     app_database.dart# SQLite + FTS5، تحقق 6236 آية، جداول المستخدم
    utils/  arabic_text.dart # تطبيع عربي (للمقارنة فقط، لا يمس النص)
            result.dart      # Result<T> للأخطاء الصريحة
    services/
      preferences_service.dart
      download_manager.dart  # HEAD + Range + SHA-256، بلا تقدم وهمي
      audio_player_service.dart # just_audio: تشغيل/تكرار/سرعة
      notification_service.dart # تذكيرات الورد
  features/
    quran_reader/   # المصحف + فهرس السور + خيارات الآية + آخر موضع
    tafsir/         # فهرس الكتب + الحالة (بلا نص مخترع)
    audio_library/  # 20 قارئاً + صفحة القارئ + المشغل
    recitation/     # المحرك الجديد (انظر أدناه)
      engine/
        models.dart            # الثقة/الطبقات/التقرير
        arabic_phonology.dart  # بيانات مرجعية للحروف
        tajweed_rules.dart     # محرك قواعد حتمي من النص
        word_diff.dart         # مطابقة كلمات (LCS)
        confidence.dart        # سياسة العتبات
        asr_interface.dart     # واجهة مجردة + Unavailable/ONNX
        audio_quality.dart     # مقاييس PCM حقيقية
        recitation_analyzer.dart # منسق الطبقات
      screens/      # إعداد/جلسة/تقرير
    tajweed/        # موسوعة الأحكام
    memorization/   # خطة + جدولة مراجعة (1/3/7/14/30)
    wird/           # جدولة التذكير (كل 5 ساعات، أيام، تواريخ)
    assistant/      # استرجاعي فقط من النص المحلي
    search/         # بحث FTS5 دون إنترنت
    downloads/      # مركز التنزيلات الموحد
    settings/       # إعدادات + نسخ احتياطي JSON حقيقي
    more/           # محور «المزيد» + المفضلة
test/               # اختبارات وحدة Dart (قواعد/مطابقة/ثقة/صوت/محلل)
tools/
  build_db.py       # بناء quran.db من quran-uthmani مع تحقق صارم
  patch_android.py  # تطبيق applicationId والصلاحيات بعد flutter create
  make_icon.py      # توليد mipmap من الأيقونة المؤقتة
  check_phase1.py   # فحوصات ثابتة بدون Flutter
```

## قاعدة البيانات (schema v1)
- `surahs` (114)، `ayahs` (6236: text + text_plain + juz + page + sajda)،
  `ayahs_fts` (FTS5 على النص منزوع التشكيل).
- جداول المستخدم تُنشئها التطبيق (لا سكربت البناء) حتى لا يمحو
  إعادة بناء النص بيانات المستخدم: bookmarks, reading_position,
  memorized, wird_history, recitation_sessions, downloads.
- التحقق عند التشغيل: عدد الآيات يجب أن يكون 6236 وإلا فشل صريح.

## محرك التسميع الجديد (مستقل، من الصفر)
- لا يُنسخ أي كود من محرك تلاوة السابق.
- 9 طبقات مستقلة (حفظ/كلمات/تشكيل/مخارج/صفات/تجويد/مدود/غنة/
  وقف/جودة صوت) + طبقة ثقة عاشرة. نتيجة طبقة لا تُسقَط تلقائياً
  على غيرها.
- المنفذ فعلياً في المرحلة 1: محرك قواعد حتمي من النص (نون/ميم/
  مدود/قلقلة/راء/لام/غنة)، مطابقة كلمات، مقاييس جودة صوت من PCM،
  سياسة ثقة (مؤكد ≥0.90 فقط).
- غير المنفذ: التحليل الصوتي (فونيم/محاذاة قسرية) — واجهة ASR
  مجردة، والطبقات الصوتية «لم تُقيَّم» حتى نموذج موثق.

## القرارات التقنية
- Flutter + Dart، Android فقط في المرحلة 1 (applicationId:
  `com.tajweed.app` — ثابت بعد أول إصدار).
- لا نماذج ولا تسجيلات داخل APK؛ كل محتوى ضخم تنزيل اختياري.
- CI: analyze + test + build apk (debug-signed للاختبار فقط).
  لا Flutter محلياً في بيئة التأليف — كل ما لم يخضر في CI فهو
  غير مختبر، ويُقال ذلك صراحة في PHASE1_REPORT.md.
