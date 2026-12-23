# دليل نشر تطبيق «دليل عزبة البرج» على المتاجر الرسمية

تم تجهيز كل الملفات الأساسية المطلوبة داخل المشروع. اتبع الخطوات التالية بالترتيب:

## أولاً: تجهيزات جاهزة لك الآن داخل المستودع
- **أيقونة التطبيق الرسمية:** تم تحديثها تلقائياً لكل مقاسات Android وiOS.
- **مواد متجر Google Play:**
  - الأيقونة (`512×512`): `store/play_store_icon_512.png`
  - صورة الغلاف (`1024×500`): `store/feature_graphic_1024x500.png`
- **صفحة سياسة الخصوصية المجانية (GitHub Pages):** `docs/privacy-policy.html`
  - لتفعيل رابطها العام: افتح إعدادات المستودع على GitHub ← **Settings → Pages → Deploy from a branch → `main` / `/docs` ← Save**.
  - الرابط بعد التفعيل: `https://hossamelgizawy-code.github.io/ezbet-elborg-guide/privacy-policy.html`
- **توقيع الإصدار التلقائي وملف `.aab`:** `.github/workflows/build_play_store_aab.yml`

---

## ثانياً: النشر على **Google Play (أندرويد)**
1. **إنشاء حساب مطور:** ادفع **\$25** مرة واحدة في [Google Play Console](https://play.google.com/console).
2. **إنشاء مفتاح التوقيع (`upload-keystore.jks`) مرة واحدة على جهازك:**
   ```bash
   keytool -genkey -v -keystore upload-keystore.jks -storetype JKS \
     -keyalg RSA -keysize 2048 -validity 10000 -alias upload
   ```
   > **مهم جداً:** احتفظ بالملف وكلمة المرور في مكان آمن ولا تشاركه أو ترفعه إلى Git!
3. **إضافة الأسرار في GitHub (`Settings → Secrets and variables → Actions`):**
   - `ANDROID_KEYSTORE_BASE64`: ناتج تحويل ملف `upload-keystore.jks` إلى Base64.
   - `KEYSTORE_PASSWORD`: كلمة مرور الـ keystore.
   - `KEY_ALIAS`: `upload`
   - `KEY_PASSWORD`: كلمة مرور المفتاح.
4. **تشغيل بناء `.aab`:** من تبويب **Actions** ← **Build Google Play AAB** ← **Run workflow** (أو عند رفع tag مثل `v1.0.0`)، وحمّل `app-release.aab`.
5. **في Google Play Console:**
   - ارفع `store/play_store_icon_512.png` و`store/feature_graphic_1024x500.png` ولقطات شاشة من التطبيق.
   - ضع رابط سياسة الخصوصية (`.../privacy-policy.html`).
   - في قسم **التصريح الحكومي**: وضّح أن التطبيق دليل مجتمعي مستقل **وليس تطبيقاً حكومياً رسمياً**.
   - للحسابات الشخصية الجديدة: شغّل **الاختبار المغلق (Closed Test)** مع **12 مستخدماً حقيقياً لمدة 14 يوماً متواصلة** ثم قدّم طلب النشر العام (Production).

---

## ثالثاً: النشر على **Apple App Store (آيفون)**
1. **استبدال كل البيانات الموسومة بـ `تجريبي`** بأرقام حقيقية أولاً (مراجعة Apple ترفض التطبيقات التي تحتوي على نصوص تجريبية).
2. **الاشتراك في Apple Developer Program:** **\$99 سنوياً** عبر [developer.apple.com](https://developer.apple.com/programs/).
3. **البناء بدون جهاز Mac:** يمكنك استخدام **Codemagic** أو **GitHub Actions (`macos-latest`)** لربط شهادات التوقيع والرفع مباشرة إلى **TestFlight** ثم **App Store Connect**.
4. أضف نفس رابط **سياسة الخصوصية** ولقطات الشاشة (مقاس iPhone 6.7" / 6.5") وأرسل التطبيق للمراجعة.
