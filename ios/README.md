# Ava Music — نسخه iOS (SwiftUI + iOS 26 Liquid Glass)

این پوشه شامل سورس کامل و بومی نسخه iOS برنامه **Ava Music** با زبان **Swift 5.9** و فریم‌ورک **SwiftUI** است:

- رابط کاربری شیشه‌ای شناور (Liquid Glass) در تم شب و روز
- پخش صوتی در پس‌زمینه و کنترل صفحه قفل (`AVFoundation` + `MediaPlayer`)
- کتابخانه آفلاین + وارد کردن فایل صوتی (`Files`)
- بخش آنلاین (ترند اینستا، تازه‌های آنلاین و یوتیوب موزیک بدون نیاز به فیلترشکن با دانلود آفلاین)

## روش ساخت و امضای خروجی iOS (.ipa)

### ۱) امضای خودکار در GitHub Actions (با گواهی Apple Developer)
در تنظیمات ریپازیتوری گیت‌هاب (**Settings → Secrets and variables → Actions**) این سکرت‌ها را اضافه کنید تا ورک‌فلو `Build iOS App` به‌صورت خودکار فایل امضاشده `AvaMusic-signed.ipa` بسازد:

- `IOS_CERT_P12_BASE64`: محتوای فایل گواهی `.p12` تبدیل‌شده به Base64
- `IOS_CERT_PASSWORD`: رمز عبور فایل `.p12`
- `IOS_PROVISION_PROFILE_BASE64`: محتوای فایل `.mobileprovision` تبدیل‌شده به Base64
- `APPLE_TEAM_ID` (اختیاری، در صورت نبود از پروفایل خوانده می‌شود): شناسه تیم اپل
- `IOS_EXPORT_METHOD` (اختیاری، پیش‌فرض `ad-hoc`): یکی از `ad-hoc`، `development` یا `app-store-connect`
- `IOS_BUNDLE_ID` (اختیاری): در صورت نیاز به جایگزینی Bundle ID (به‌طور پیش‌فرض از پروفایل خوانده می‌شود)

> برای تبدیل فایل‌ها به Base64 در ویندوز (PowerShell):
> `[Convert]::ToBase64String([IO.File]::ReadAllBytes("cert.p12"))`
> و در مک/لینوکس: `base64 -i cert.p12 | tr -d '\n'`

### ۲) نصب و امضای رایگان بدون حساب Apple Developer
اگر سکرت‌ها تنظیم نشده باشند، ورک‌فلو فایل `AvaMusic-unsigned.ipa` را در بخش Artifacts قرار می‌دهد که می‌توانید آن را با **Sideloadly**، **AltStore** یا **SideStore** (با Apple ID رایگان) روی آیفون امضا و نصب کنید.

### ۳) بیلد و امضا روی مک با Xcode
```bash
cd ios
brew install xcodegen
xcodegen generate
open AvaMusic.xcodeproj
```
