# Ava Music — نسخه iOS (SwiftUI + iOS 26 Liquid Glass)

این پوشه شامل سورس کامل و بومی نسخه iOS برنامه **Ava Music** با زبان **Swift 5.9** و فریم‌ورک **SwiftUI** است:

- رابط کاربری شیشه‌ای شناور (Liquid Glass) در تم شب و روز
- پخش صوتی در پس‌زمینه و کنترل صفحه قفل (`AVFoundation` + `MediaPlayer`)
- کتابخانه آفلاین + وارد کردن فایل صوتی (`Files`)
- بخش آنلاین (ترند اینستا، تازه‌های آنلاین و یوتیوب موزیک بدون نیاز به فیلترشکن با دانلود آفلاین)

## روش ساخت خروجی iOS (.ipa / اجرا در Xcode)
1. **از طریق GitHub Actions (بدون نیاز به مک):** پس از پوش پروژه به گیت‌هاب، ورک‌فلو `Build iOS App` به‌صورت خودکار پروژه را روی سرور macOS بیلد کرده و فایل `AvaMusic-unsigned.ipa` را در بخش Artifacts آماده دانلود می‌کند.
2. **روی مک با Xcode:**
   ```bash
   cd ios
   brew install xcodegen
   xcodegen generate
   open AvaMusic.xcodeproj
   ```
