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
