# CarRemoteKit Modern UI — GitHub + Codemagic ready template

هذه النسخة جاهزة للرفع على GitHub و الربط مع Codemagic لبناء APK أوتوماتيكياً.

## خطوات سريعة
1. فكّ الضغط وادفع المجلد إلى مستودع جديد على GitHub.
2. اشترك في Codemagic (https://codemagic.io/) واملأ بيانات الاتصال بحساب GitHub، ثم اختر المستودع.
3. اذهب لصفحة الإعدادات في Codemagic واضف ملف codemagic.yaml من جذر المشروع (موجود في القالب).
4. شغّل workflow `build-apk` — بعد اكتمال البناء ستحصل على APK جاهز للتحميل (app-debug.apk).