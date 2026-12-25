## ميدان · Midan 0.1.1 R3

صُحّح شرط التحقق من ملف التشغيل في خدمة Linux. احتفظت حزم Windows وmacOS ببصماتها السابقة. هذه حزم للتثبيت الجديد. لا تحتاج إلى إعادة تثبيت ميدان لمجرد تغيير رقم مراجعة المثبّت.

Linux packages include a corrected systemd executable check. Windows and macOS installer bytes are unchanged. This revision is for fresh installations.


## ميدان لإدارة شركات المقاولات

تبدأ تجربة مجانية لمدة **30 يومًا** تلقائيًا عند أول تشغيل للخدمة على تثبيت جديد. اختر ملفًا واحدًا فقط. على Windows استخدم EXE للتثبيت المعتاد أو MSI للتثبيت الإداري. بعد التثبيت افتح ميدان على جهازك وأنشئ حساب مدير الشركة وكلمة استعادة مستقلة.

| نظام التشغيل · System | النسخة المناسبة · Installer |
| --- | --- |
| Windows ‏64 bit | [EXE · 64-bit](https://github.com/mohamedKsheer01/midan-downloads/releases/download/v0.1.1-r3/Midan-Setup-0.1.1-win-x64.exe) · [MSI · 64-bit](https://github.com/mohamedKsheer01/midan-downloads/releases/download/v0.1.1-r3/Midan-Setup-0.1.1-win-x64.msi) |
| Windows ‏32 bit | [EXE · 32-bit](https://github.com/mohamedKsheer01/midan-downloads/releases/download/v0.1.1-r3/Midan-Setup-0.1.1-win-x86.exe) · [MSI · 32-bit](https://github.com/mohamedKsheer01/midan-downloads/releases/download/v0.1.1-r3/Midan-Setup-0.1.1-win-x86.msi) |
| macOS | [Apple Silicon](https://github.com/mohamedKsheer01/midan-downloads/releases/download/v0.1.1-r3/Midan-Setup-0.1.1-darwin-arm64.pkg) · [Intel](https://github.com/mohamedKsheer01/midan-downloads/releases/download/v0.1.1-r3/Midan-Setup-0.1.1-darwin-x64.pkg) |
| Ubuntu / Debian | [DEB · x64](https://github.com/mohamedKsheer01/midan-downloads/releases/download/v0.1.1-r3/Midan-Setup-0.1.1-linux-x64.deb) · [DEB · ARM64](https://github.com/mohamedKsheer01/midan-downloads/releases/download/v0.1.1-r3/Midan-Setup-0.1.1-linux-arm64.deb) |
| Linux RPM | [RPM · x64](https://github.com/mohamedKsheer01/midan-downloads/releases/download/v0.1.1-r3/Midan-Setup-0.1.1-linux-x64.rpm) · [RPM · ARM64](https://github.com/mohamedKsheer01/midan-downloads/releases/download/v0.1.1-r3/Midan-Setup-0.1.1-linux-arm64.rpm) |

[بصمات الملفات · SHA-256](https://github.com/mohamedKsheer01/midan-downloads/releases/download/v0.1.1-r3/SHA256SUMS.txt)

هذه نسخة تقييم محلية. لا تحمل المثبّتات شهادة توقيع تجارية لنظام التشغيل. تحقّق من مصدر الملف ولا تعطّل حماية جهازك. إذا كانت لديك نسخة قائمة، احتفظ بنسخة احتياطية واطلب تحديثًا متوافقًا من الناشر.

## Midan for desktop

Download one installer for your system. A 30-day trial starts automatically when the service first starts on a new installation. Windows users can choose EXE for regular installation or MSI for managed deployment. Evaluation packages do not carry commercial OS signatures. Keep system protections on. Existing users should back up their data and use a compatible update.


## اختبارات التثبيت · Installation tests

- تم اختبار صيغتَي EXE وMSI بمعماريتَي x86 وx64 على Windows Server 2022 بنظام 64 بت. لم تُختبر نسخة x86 على نظام 32 بت مستقل. Both x86 and x64 EXE and MSI were installed on 64-bit Windows Server 2022. Native 32-bit Windows remains untested.
- اختُبر التثبيت على macOS 15 بمعالج Intel وعلى macOS 15 و26 بمعالج Apple Silicon. Tested on macOS 15 for Intel and macOS 15 and 26 for Apple Silicon.
- اختُبرت حزم DEB على Ubuntu 24.04 وحزم RPM في حاوية Fedora 44 مع systemd، بالمعماريتين x64 وARM64. DEB tested on Ubuntu 24.04 and RPM in a Fedora 44 systemd container, on both x64 and ARM64.

[Windows x64 EXE](https://github.com/mohamedKsheer01/midan-downloads/actions/runs/51818119588/job/160198508354) · [x64 MSI](https://github.com/mohamedKsheer01/midan-downloads/actions/runs/51818119588/job/160198508387) · [Windows x86 EXE](https://github.com/mohamedKsheer01/midan-downloads/actions/runs/51818119588/job/160198508466) · [x86 MSI](https://github.com/mohamedKsheer01/midan-downloads/actions/runs/51818119588/job/160198508436) · [macOS Intel](https://github.com/mohamedKsheer01/midan-downloads/actions/runs/51818119588/job/160198508503) · [Apple Silicon 15](https://github.com/mohamedKsheer01/midan-downloads/actions/runs/51817802148/job/160197481056) · [Apple Silicon 26](https://github.com/mohamedKsheer01/midan-downloads/actions/runs/51818119588/job/160198508532) · [Linux R3](https://github.com/mohamedKsheer01/midan-downloads/actions/runs/51849908412)
