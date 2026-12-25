# Firebase — وين نروح

## المشروع
- الاسم: wain-nrouh
- الخدمات: Authentication (رقم الموبايل)، Cloud Firestore، Storage (صور المطاعم)

## المجموعات (Collections)
- `users/{uid}`: phone, accountType (visitor|owner|admin), displayName, createdAt
- `restaurants/{id}`: name, cuisine, area, description, priceLevel, hasDelivery, familyFriendly, hours, phone, menu[], tags[], featured, status (pending|published|rejected), ownerUid, createdAt, approvedAt
- `evenings/{id}`: title, place, restaurantId, dateLabel, timeLabel, type, description, status, ownerUid
- `adminMessages/{id}`: fromUid, fromType, phone, text, read, createdAt
- `adRequests/{id}`: restaurantId, restaurantName, ownerUid, phone, details, status (pending|active|rejected), startsAt, endsAt, createdAt
- `subscriptions/{restaurantId}`: ownerUid, freeUntil (بداية + 6 أشهر), paidUntil, status (free|active|expired), updatedAt
- `settings/app`: freeMonths=6, subscriptionPrice, paymentNote, facebookUrl, instagramUrl

## ملاحظات
- تسجيل رقم الموبايل في Firebase يحتاج خطة Blaze (فوترة) لإرسال SMS؛ لا تُفعَّل بدون موافقة Suzan.
- قواعد الأمان في `firestore.rules` و`storage.rules`.

## تم الإعداد (2026-12-24)
- المشروع: wain-nrouh-24465 (على حساب Google الخاص بنشوان nonatynashwan@gmail.com)
- Firestore: eur3، وضع الإنتاج، قواعد الأمان منشورة
- Authentication: رقم الموبايل مفعّل (حصة مجانية 10 SMS/يوم، بدون فوترة)
- Web app: wain-nrouh-web — الإعدادات في `lib/firebase_options.dart`
- وثيقة `settings/app` منشأة: freeMonths=6

## إعداد التحقق من الحسابات والإدارة (تحديث الأمان)

- لا يوجد PIN ثابت أو تسجيل حساب ببيانات غير مؤكدة. التسجيل اختياري، ويستخدم Firebase Phone Authentication، وفي الويب يحتاج reCAPTCHA والنطاق المصرح به، وفي Android يحتاج إعدادات SHA-1/SHA-256 وPlay Integrity وفق Firebase، وفي iOS يحتاج تهيئة APNs/reCAPTCHA. راجع https://firebase.google.com/docs/auth/flutter/phone-auth. إذا لم تتوفر SMS يبقى التصفح كضيف متاحاً.
- يجب تأكيد إعدادات المشروع، قائمة النطاقات المسموحة (بما فيها نطاق GitHub Pages)، حدود SMS وبلدان الاستلام قبل التشغيل. لا تفعّل فوترة أو خدمات مدفوعة دون الموافقة. استخدم مشروع اختبار مستقل وأرقام اختبار Firebase للتحقق من التدفق؛ لا ترسل رموز اختبار إلى مستخدمين فعليين.
- لإنشاء أدمن: سجّل الدخول في المشروع برقم موبايل الإدارة المصرح به، ثم يستخدم المسؤول الموثوق Firebase Console أو Admin SDK لتعيين `accountType: admin` في وثيقة `users/{uid}` لهذا المستخدم. يجب أن يطابق UID حساب Authentication المؤكد. لا يمكن للعميل إنشاء أو رفع دور إلى admin. لا تدخل رموز تحقق أو بيانات سرية في الكود.
- المفضلة: المستخدم غير المسجل يحتفظ بقائمته محلياً فقط. المستخدم الموثق يحتفظ بـ `favoriteRestaurants` و`favoriteEvenings` (مصفوفتا معرفات) في `users/{uid}`؛ القراءة والكتابة مقصورتان على حسابه/الإدارة حسب القواعد. لا تُدمج مفضلة الضيف تلقائياً مع أي حساب. لا نحفظ رموز SMS أو بيانات الحساب في تخزين الضيف.
- القواعد الجديدة تمنع عمليات الحساب غير المؤكد، ومنها إنشاء ملف مالك، طلب إعلان، مراسلة الإدارة، والتقييمات ورفع الصور. الحسابات القديمة المسجلة بشكل مجهول لا تنتقل ملكيتها تلقائياً إلى رقم مكتوب سابقاً لأن ملكيته لم تتحقق؛ تحتاج مراجعة/ترحيل آمن من مسؤول المشروع. اختبر القواعد في Emulator أو مشروع اختبار قبل نشرها؛ تحديث قواعد الإنتاج إجراء مستقل ومنسق مع إصدار التطبيق وتهيئة تسجيل الهاتف.
- لوحة الأدمن الحالية تحتوي أيضاً على عناصر تجريبية محلية؛ حمايتها لا تحولها إلى نظام إدارة متكامل. يلزم ربط تلك العمليات بالبيانات الحقيقية قبل الإعلان عن دعم إدارة كاملة.
