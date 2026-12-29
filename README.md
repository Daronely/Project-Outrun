# Outrun 2 • Meridian

**Windows x64** · [Download launcher](https://raw.githubusercontent.com/Daronely/Project-Outrun/5e82cc1a34716e4246987d36a9a9df910f17945e/Meridian.exe) · [Offline ZIP](https://raw.githubusercontent.com/Daronely/Project-Outrun/5e82cc1a34716e4246987d36a9a9df910f17945e/Meridian-Offline.zip) · [Latest release](https://github.com/Daronely/Project-Outrun/releases/latest)

## دانلود بازی برای ویندوز ۶۴ بیتی

**[دانلود لانچر Meridian.exe · حدود ۲٫۳ مگابایت](https://raw.githubusercontent.com/Daronely/Project-Outrun/5e82cc1a34716e4246987d36a9a9df910f17945e/Meridian.exe)**

فایل را در یک پوشهٔ ثابت نگه دار و دوبار روی آن کلیک کن. بار اول حدود ۳۴ مگابایت دانلود می‌شود و بازی خودکار باز می‌شود. از این به بعد همین لانچر را اجرا کن.

**[دانلود بستهٔ کامل آفلاین ZIP · حدود ۳۵٫۲ مگابایت](https://raw.githubusercontent.com/Daronely/Project-Outrun/5e82cc1a34716e4246987d36a9a9df910f17945e/Meridian-Offline.zip)**

اگر اینترنت ضعیف است یا لانچر به گیت‌هاب وصل نمی‌شود، این بسته را بگیر. با **Extract All** همهٔ فایل‌ها را استخراج کن و داخل پوشهٔ استخراج‌شده **Meridian.exe** را اجرا کن. پوشهٔ `payload` را کنار آن نگه دار.

فقط یکی از این دو دانلود کافی است. به نصب Unity یا Godot نیاز نداری. گزینه‌های **Source code** پایین ریلیز برای برنامه‌نویس‌ها هستند.

![نمای بازی مرایدین](Launcher/preview.png)

## آپدیت چطور کار می‌کند؟

لانچر هر بار نسخهٔ منتشرشده را در گیت‌هاب بررسی می‌کند. اگر نسخه جدید نباشد و فایل‌ها سالم باشند، دانلود دیگری برای بازی انجام نمی‌شود. موتور و داده‌های بازی جدا هستند. اگر فقط داده‌ها تغییر کنند، فقط بستهٔ دادهٔ جدید دریافت می‌شود. حجم این بسته در نسخهٔ ۲٫۱ حدود ۲۱۹ کیلوبایت است.

اگر قبلاً با `Outrun-Meridian.exe` بازی می‌کردی، یک‌بار لانچر جدید را بگیر. نسخهٔ قبلی خودش آپدیت نمی‌شود. رکورد و تنظیمات بازی در همان مسیر قبلی می‌مانند. پس از نصب می‌توانی بدون اینترنت هم بازی کنی.

## اولین رانندگی

| کلید | عملکرد |
|---|---|
| W / S | گاز، ترمز و سپس دنده‌عقب در حالت خودکار |
| A / D | فرمان |
| Space | ترمز دستی |
| C / R | دوربین و بازیابی خودرو |
| M | دندهٔ دستی یا خودکار |
| Enter | شروع یا تکرار مسیر ۱۷ دروازه‌ای |
| F3 | انتخاب مقصد و پیست تمرین |
| Esc | تنظیمات، تغییر کلیدها و خروج |

در ویندوز ۱۰ یا ۱۱ با درایور سازگار با OpenGL 3.3 اجرا کن. برای سیستم ضعیف‌تر، از منوی Settings گزینهٔ Graphics را روی LOW بگذار. نسخهٔ مستقل امضای دیجیتال ندارد. [راهنمای نصب و حذف](Launcher/PLAY-FA.txt) · [هش فایل‌ها](Launcher/SHA256SUMS)

## For developers

Run Meridian.exe to check for updates and start the game. For a first installation without network access, extract the offline ZIP and keep the payload folder beside the launcher. The game is a single-player driving prototype with free drive, test locations and a timed route. Police and traffic are future features.

- [Godot game source](https://github.com/Daronely/Project-Outrun/tree/godot-2/Godot) · [Launcher source, tests and update publishing](Launcher/README.md)
- [Original brief](agent.md) · [Legacy Unity build guide](UNITY.md) · [نسخهٔ قدیمی یونیتی](UNITY.fa.md)
