# VipStore — تطبيق أندرويد

تطبيق Flutter يفتح متجر VipStore (https://vip-eg.pages.dev) جوه WebView مع دعم كامل للطلب ورفع صورة إثبات التحويل.

## المواصفات
- اسم الحزمة: `com.vipstore.app`
- minSdk: 21 (أندرويد 5.0)
- targetSdk / compileSdk: 34
- الإصدار: 1.0.0 (build 1)

## البناء محليًا
```
flutter pub get
flutter build apk --release --split-per-abi
```

## البناء على GitHub Actions
الـworkflow في `.github/workflows/build-apk.yml` بيبني APK لكل معمارية ويحتاج السيكرتس دي:
- `ANDROID_KEYSTORE_BASE64` — الـkeystore بصيغة base64
- `ANDROID_STORE_PASSWORD` — باسورد الـkeystore
- `ANDROID_KEY_ALIAS` — اسم المفتاح
- `ANDROID_KEY_PASSWORD` — باسورد المفتاح

ملف التوقيع مش موجود في الريبو، بيتفك وقت البناء من السيكرتس.
