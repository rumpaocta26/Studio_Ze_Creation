# APK তৈরির নির্দেশিকা

1. GitHub.com-এ একটি নতুন repository তৈরি করুন (যেমন `studio-ze-creation`).
2. `android_app` ফোল্ডারের ভেতরের ফাইলগুলো repository root-এ upload/push করুন — `pubspec.yaml`, `lib/`, `android/`, `.github/` সহ।
3. GitHub repository → Actions → `Build Studio ZE Creation APK` → Run workflow।
4. Build সফল হলে workflow run-এর Artifacts থেকে `studio-ze-creation-release-apk` download করুন।
5. ZIP extract করে `app-release.apk` Android ফোনে install করুন। প্রথমবার Android-এ unknown app install permission চাইতে পারে।

এই source-এ APK compile করা হয়নি; GitHub Actions-এ build সফল হওয়া আবশ্যক।
