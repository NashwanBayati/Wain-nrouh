# Firebase — وين نروح

## المشروع
- الاسم: wain-nrouh
- الخدمات: Authentication (رقم الموبايل)، Cloud Firestore، Storage (صور المطاعم)

## المجموعات (Collections)
- `users/{uid}`: phone, accountType (visitor|owner), displayName, createdAt
- `adminEmails/{normalized verified Google email}`: active (boolean), إدارة خاصة ينشئها مسؤول المشروع من Firebase Console/Admin SDK فقط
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
- المشروع: wain-nrouh-24465
- Firestore: eur3، وضع الإنتاج، قواعد الأمان منشورة
- Authentication: رقم الموبايل مفعّل (حصة مجانية 10 SMS/يوم، بدون فوترة)
- Web app: wain-nrouh-web — الإعدادات في `lib/firebase_options.dart`
- وثيقة `settings/app` منشأة: freeMonths=6

## إعداد التحقق من الحسابات والإدارة (تحديث الأمان)

- لا يوجد PIN ثابت أو تسجيل حساب ببيانات غير مؤكدة. التسجيل اختياري، ويستخدم Firebase Phone Authentication، وفي الويب يحتاج reCAPTCHA والنطاق المصرح به، وفي Android يحتاج إعدادات SHA-1/SHA-256 وPlay Integrity وفق Firebase، وفي iOS يحتاج تهيئة APNs/reCAPTCHA. راجع https://firebase.google.com/docs/auth/flutter/phone-auth. إذا لم تتوفر SMS يبقى التصفح كضيف متاحاً.
- يجب تأكيد إعدادات المشروع، قائمة النطاقات المسموحة (بما فيها نطاق GitHub Pages)، حدود SMS وبلدان الاستلام قبل التشغيل. لا تفعّل فوترة أو خدمات مدفوعة دون الموافقة. استخدم مشروع اختبار مستقل وأرقام اختبار Firebase للتحقق من التدفق؛ لا ترسل رموز اختبار إلى مستخدمين فعليين.
- لإنشاء أدمن: فعّل Google في Firebase Authentication وأضف نطاق Web app المصرّح، ثم يستخدم المسؤول الموثوق Firebase Console أو Admin SDK لإنشاء وثيقة في المجموعة الخاصة `adminEmails`. معرّف الوثيقة هو عنوان Google المصرح به بعد تحويله إلى أحرف صغيرة، والحقل `active` من نوع boolean وقيمته true. لا تضع عناوين الإدارة في المستودع. تغيير الحقل إلى false أو حذف الوثيقة يلغي الصلاحية في القواعد فوراً. لا يحتاج حساب Google الإداري إلى موبايل أو ملف `users`. القواعد ترفض القوائم والكتابات إلى سجل الإدارة من جميع العملاء؛ حتى قيمة `accountType: admin` القديمة لا تمنح أي صلاحية.
- تسجيل Google للإدارة مدعوم في نسخة الويب بواسطة Firebase Google popup فقط حاليًا. يجب تهيئة OAuth الأصلي وSHA/APNs قبل إضافة دعم تسجيل Google إلى Android/iOS؛ استخدم نسخة الويب حتى تكتمل التهيئة. الزائر وصاحب المطعم يسجلان بالموبايل فقط.
- رفع صور الإدارة من Google يحتاج نشر قواعد Storage الجديدة وربط Storage مع Firestore عبر الإذن الذي يطلبه Firebase Console أول مرة؛ قراءة وثيقة الإدارة عند رفع صورة تحتسب ضمن حصة Firestore. لا تُفعّل فوترة أو ربط خدمات دون موافقة المسؤول. الصور تُرفع فقط لمسار UID صاحب الحساب؛ لا تسمح القواعد بسرد الملفات عامةً. روابط التحميل المنشورة تبقى روابط عامة حسب التصميم.
- المفضلة: المستخدم غير المسجل يحتفظ بقائمته محلياً فقط. المستخدم الموثق يحتفظ بـ `favoriteRestaurants` و`favoriteEvenings` (مصفوفتا معرفات) في `users/{uid}`؛ القراءة والكتابة مقصورتان على حسابه/الإدارة حسب القواعد. لا تُدمج مفضلة الضيف تلقائياً مع أي حساب. لا نحفظ رموز SMS أو بيانات الحساب في تخزين الضيف.
- القواعد الجديدة تمنع عمليات الحساب غير المؤكد، ومنها إنشاء ملف مالك، طلب إعلان، مراسلة الإدارة، والتقييمات ورفع الصور. الحسابات القديمة المسجلة بشكل مجهول لا تنتقل ملكيتها تلقائياً إلى رقم مكتوب سابقاً لأن ملكيته لم تتحقق؛ تحتاج مراجعة/ترحيل آمن من مسؤول المشروع. اختبر القواعد في Emulator أو مشروع اختبار قبل نشرها؛ تحديث قواعد الإنتاج إجراء مستقل ومنسق مع إصدار التطبيق وتهيئة تسجيل الهاتف.
- لوحة الأدمن الحالية تحتوي أيضاً على عناصر تجريبية محلية؛ حمايتها لا تحولها إلى نظام إدارة متكامل. يلزم ربط تلك العمليات بالبيانات الحقيقية قبل الإعلان عن دعم إدارة كاملة.

## اختبار قواعد الأمان محلياً

باستخدام Java 21 وNode 24 (لا تستخدم مشروع الإنتاج):

```sh
npm ci --prefix firebase/tests --ignore-scripts
npx --yes firebase-tools@14.19.1 emulators:exec --project demo-wain-admin-registry --config firebase/emulator.json --only firestore,storage "npm --prefix firebase/tests test"
```

تختبر المجموعة مستخدمًا مجهولًا قديمًا، صلاحية إدارة قديمة زائفة بعد التحقق، عدم رفع الدور، عرض المطاعم المنشورة فقط، دخول Google محمي بسجل الإدارة، منع سرد السجل أو الكتابة فيه، ورفع الصور. لا تستخدم القواعد منشورة في الإنتاج قبل تمرير اختبار المحاكيات ومراجعة بياناتك الحالية. حسابات Anonymous القديمة تبقى بياناتها محفوظة؛ لا تُربط تلقائيًا بأي رقم/بريد جديد. مسؤول المشروع يراجعها ويقرر ما يجب ترحيله.
