# Studio ZE Creation — MVP 02 (Android)

## কী আছে
- Gallery / Camera থেকে ছবি নেওয়া
- Crop, Rotate, Brightness
- 35×45 mm, 2×2 inch, 25×30 mm preset
- A4 sheet export ও edited JPG share
- Black + Gold UI

## APK Build
এই ZIP-এ Flutter app-এর Dart source ও GitHub Actions workflow আছে। Build করার জন্য GitHub-এ repository তৈরি করে এই ফোল্ডারের ভেতরের সব ফাইল push করুন। এরপর GitHub-এর Actions tab থেকে **Build Studio ZE Creation APK** workflow চালান। সফল হলে Artifacts থেকে `studio-ze-creation-release-apk` নামের artifact download করে ZIP খুলে `app-release.apk` নিন।

## গুরুত্বপূর্ণ
এই পরিবেশে Flutter SDK / Android SDK নেই, তাই এখানে সরাসরি APK compile বা device test করা হয়নি। Workflow-টি GitHub-hosted runner-এ Android platform files generate করে APK build করবে।
