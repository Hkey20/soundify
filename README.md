# Soundify - اپلیکیشن استریم آنلاین موسیقی (Flutter)

اپلیکیشن اندرویدی پخش آنلاین موسیقی با فریمورک Flutter، پیاده‌سازی‌شده با معماری ماژولار، احراز هویت امن، مدیریت هوشمند نشست با Dio Interceptor و پخش موسیقی در پس‌زمینه.

## قابلیت‌های کلیدی
- **احراز هویت و امنیت:** ثبت‌نام، ورود، OTP با تایمر ارسال مجدد، فراموشی رمز عبور دو مرحله‌ای، ذخیره امن توکن‌ها با `flutter_secure_storage`، تمدید خودکار توکن (Refresh Interceptor)، ورود بیومتریک (`local_auth`) و تشخیص Root/Emulator (`safe_device`).
- **شبکه و API:** کلاس شبکه مبتنی بر `dio`، دریافت کاتالوگ و آهنگ‌های منتخب، جستجوی زنده با Debounce، عملیات کامل CRUD پلی‌لیست‌ها و علاقه‌مندی‌ها (Favorites) با مدیریت وضعیت‌های Loading / Empty / Error + Retry.
- **پخش صوت و پس‌زمینه:** استریم آنلاین، کنترلر کامل پخش، MiniPlayer شناور در کل برنامه، پخش در پس‌زمینه و کنترل از نوار اعلان و صفحه قفل (`just_audio` + `just_audio_background`).
- **رابط کاربری:** چیدمان راست‌چین (RTL)، زبان فارسی، تم تاریک (Dark Mode)، صفحه Onboarding تنها در اولین اجرا، صفحه Player تمام‌صفحه با اکولایزر و صفحه پروفایل.

## پیش‌نیازها
- Flutter SDK (`>= 3.24`) و Dart (`>= 3.5.0`)
- Android SDK (حداقل `minSdk = 24`, هدف `compileSdk = 34/35`)
- اتصال اینترنت برای برقراری ارتباط با `https://soundify.easyfound.ir/api/v1`

## کتابخانه‌های استفاده‌شده
- `flutter_riverpod`: مدیریت وضعیت (State Management)
- `dio`: ارتباط با REST API و Interceptor تمدید خودکار توکن
- `flutter_secure_storage`: ذخیره‌سازی رمزنگاری‌شده توکن‌ها
- `shared_preferences`: ذخیره تنظیمات غیرحساس (نمایش Onboarding و فعال بودن بیومتریک)
- `local_auth`: احراز هویت با اثر انگشت و تشخیص چهره
- `safe_device`: بررسی وضعیت امنیتی دستگاه (Root و Emulator)
- `just_audio` & `just_audio_background`: پخش آنلاین استریم صوتی و کنترل اعلان پس‌زمینه
- `cached_network_image`: کش و نمایش بهینه کاور آلبوم‌ها

## راهنمای اجرا و ساخت APK
1. دریافت پکیج‌ها:
   ```bash
   flutter pub get
2. اجرا روی دستگاه یا شبیه‌ساز اندروید:
   ```bash
   flutter run
   ```
3. ساخت فایل خروجی Release بهینه برای معماری `arm64-v8a`:
   ```bash
   flutter build apk --release --target-platform android-arm64
   ```
   فایل نهایی در مسیر `build/app/outputs/flutter-apk/app-release.apk` ساخته می‌شود.