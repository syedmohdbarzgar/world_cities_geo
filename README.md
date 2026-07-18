# world_cities_geo

کتابخانه‌ی Dart برای داده‌های جغرافیایی کشور > استان/ایالت > شهر، برای اکثر کشورهای دنیا؛ هر شهر شامل مختصات، جهت قبله، ارتفاع از سطح دریا، جمعیت و منطقه زمانی است. بدون وابستگی به Flutter (pure Dart).

## آمار داده

| مورد | تعداد |
|---|---|
| کشورها | 223 (از ۲۵۰ کشور موجود در منبع؛ ۲۷ کشور بدون هیچ شهری در منبع حذف شدند) |
| استان/ایالت | ~۴٬۲۸۰ |
| شهرها | ~۱۵۳٬۰۰۰ |
| حجم کل داده (JSON) | ~۳۰ مگابایت (خام) |

## ساختار پروژه

```
world_cities_geo/
  lib/
    world_cities_geo.dart        نقطه ورود اصلی (export)
    src/
      models.dart                کلاس‌های Country / StateProvince / City / CountryIndex / StateIndexEntry
      qibla.dart                 محاسبه جهت قبله + فاصله هاورساین
      data_loader.dart           اینترفیس بارگذاری داده + InMemoryDataLoader (بدون dart:io)
      data_loader_io.dart        FileSystemDataLoader واقعی (dart:io - VM/موبایل/دسکتاپ)
      data_loader_stub.dart      نسخه جایگزین بدون dart:io (برای وب - export شرطی)
      bundled_data_extractor_io.dart    استخراج data.zip به یک پوشه محلی (dart:io + package:archive)
      bundled_data_extractor_stub.dart  نسخه جایگزین بدون dart:io (برای وب - export شرطی)
      repository.dart            کلاس اصلی پرس‌وجو (WorldCitiesRepository)
  assets/
    data.zip                     همان assets/data فشرده‌شده (~۷ مگابایت) - برای باندل‌کردن در اپ
    data/
      index.json                 فهرست سبک همه‌ی کشورها (~۴۰ کیلوبایت)
      countries/
        IR/
          index.json             متادیتای کشور + خلاصه هر استان (بدون شهر)
          states/
            3929.json, ...       فقط شهرهای همان یک استان
        US/ ...                  (۲۲۳ پوشه کشور)
  example/main.dart
  tool/
    build_data.py                بازتولید کامل داده از منابع خام
    resplit_by_state.py          تبدیل فایل‌های تخت قدیمی به این ساختار
    pack_data_zip.py             ساخت assets/data.zip از assets/data
    validate_data.py             اعتبارسنجی ساختار داده در برابر مدل‌های Dart
    generate_flutter_assets.py   تولید لیست assets مناسب pubspec.yaml (روش بدون zip)
```

داده در سه سطح تکه‌تکه شده تا هر پرس‌وجو فقط کوچک‌ترین فایل لازم را بخواند: فهرست جهانی کشورها → متادیتای هر کشور (خلاصه‌ی استان‌ها، بدون شهر) → فایل جداگانه‌ی هر استان (فقط شهرهای همان استان). قبلاً هر کشور یک فایل JSON بود (تا ۳٫۲ مگابایت برای آمریکا با ۵۲ ایالت)، و خواندن حتی یک ایالت هم به پارس‌کردن کل آن فایل نیاز داشت. حالا هر ایالت فایل جدا و کوچک خودش را دارد (میانگین ~۶۰ کیلوبایت برای آمریکا، حداکثر ~۲۱۰ کیلوبایت)، یعنی برای یک پرس‌وجوی تک‌ایالتی معمولاً ۱۵ تا ۵۰ برابر کمتر باید پارس شود. حجم کل داده روی دیسک عملاً همان ~۳۰ مگابایت خام قبلی است (`du` عدد بزرگ‌تری مثل ۴۴ مگابایت نشان می‌دهد چون هزاران فایل کوچک هرکدام حداقل یک بلاک فایل‌سیستم مصرف می‌کنند - این فقط overhead ذخیره‌سازی است، نه حجم واقعی JSON).

## نصب و استفاده (Dart خالص / CLI)

```dart
import 'package:world_cities_geo/world_cities_geo.dart';

final repo = WorldCitiesRepository(
  FileSystemDataLoader(dataDirectory: 'assets/data'),
);

// سبک: فقط فایل کوچک متادیتای کشور خوانده می‌شود، نه شهرهای هیچ استانی.
final states = await repo.states('IR');
final eastAzerbaijan = states.firstWhere((s) => s.name == 'East Azerbaijan');

// فقط همین یک استان بارگذاری می‌شود (یک فایل کوچک)، نه کل ایران.
final tabrizState = await repo.state('IR', eastAzerbaijan.key);
final tabriz = tabrizState.cities.firstWhere((c) => c.name == 'Tabriz');

print(tabriz.qiblaRotation); // 200.33
print(tabriz.elevation);     // 1399
```

اگر واقعاً به همه‌ی شهرهای یک کشور نیاز دارید (مثلاً برای ساخت ایندکس جست‌وجوی آفلاین)، همچنان `repo.country('IR')` موجود است و همه‌ی فایل‌های استان را به‌صورت موازی می‌خواند - اما برای پرس‌وجوی «فقط یک استان»، `state()` را ترجیح دهید.

نمونه کامل‌تر در `example/main.dart`.

## استفاده در Flutter

چون این پکیج به Flutter وابسته نیست، برای بارگذاری داده باید یک `WorldCitiesDataLoader` سفارشی بنویسید. دو روش وجود دارد؛ برای اکثر اپ‌ها **روش ۲ (فشرده‌سازی + استخراج)** را پیشنهاد می‌کنیم چون حجم اپ را به‌طور محسوسی کمتر نگه می‌دارد.

### روش ۱: باندل‌کردن فایل‌های جدا (ساده، بدون وابستگی اضافه)

```dart
import 'package:flutter/services.dart' show rootBundle;
import 'package:world_cities_geo/world_cities_geo.dart';

class FlutterAssetDataLoader implements WorldCitiesDataLoader {
  static const _base = 'assets/data';

  @override
  Future<String> loadIndex() => rootBundle.loadString('$_base/index.json');

  @override
  Future<String> loadCountryIndex(String iso2) => rootBundle
      .loadString('$_base/countries/${iso2.toUpperCase()}/index.json');

  @override
  Future<String> loadState(String iso2, String stateKey) => rootBundle
      .loadString('$_base/countries/${iso2.toUpperCase()}/states/$stateKey.json');
}
```

⚠️ **نکته مهم درباره `pubspec.yaml`:** برخلاف تصور رایج، Flutter زیرپوشه‌ها را به‌صورت خودکار شامل نمی‌کند - یک ورودی مثل `assets/data/` فقط فایل‌های *مستقیم داخل همان پوشه* را باندل می‌کند، نه زیرپوشه‌ها. چون ساختار جدید تودرتوست (`countries/{ISO2}/` و `countries/{ISO2}/states/`)، باید هر پوشه‌ای که مستقیماً فایل دارد را جداگانه در `pubspec.yaml` لیست کنید:

```yaml
flutter:
  assets:
    - assets/data/index.json
    - assets/data/countries/IR/index.json
    - assets/data/countries/IR/states/
    # به ازای هر کشور دیگری که نیاز دارید، همین دو خط را تکرار کنید
```

نوشتن این لیست به‌صورت دستی برای چند کشور مشکلی ندارد، اما برای همه‌ی ۲۲۳ کشور خسته‌کننده است - به همین دلیل `tool/generate_flutter_assets.py` این لیست را برایتان می‌سازد:

```bash
# فقط کشورهایی که نیاز دارید (پیشنهاد می‌شود - حجم اپ را کم نگه می‌دارد):
python3 tool/generate_flutter_assets.py IR US GB

# یا همه‌ی ۲۲۳ کشور:
python3 tool/generate_flutter_assets.py --all
```

خروجی را در `pubspec.yaml` اپ خودتان، زیر `flutter: assets:` جای‌گذاری کنید. چون حالا هر کشور جداگانه است، معمولاً نیازی نیست کل ۳۰ مگابایت را باندل کنید - فقط کشورهایی که واقعاً استفاده می‌کنید.

### روش ۲: فشرده‌سازی + استخراج در اولین اجرا (کمترین حجم APK)

به‌جای باندل‌کردن هزاران فایل کوچک، فقط یک فایل فشرده - `assets/data.zip` (~۷ مگابایت، در برابر ~۳۰ مگابایت خام) - را در اپ باندل کنید. اولین بار که اپ اجرا می‌شود، این فایل یک‌بار در یک پوشه‌ی محلی (مثل `getFilesDir()` در اندروید) استخراج می‌شود؛ از آن به بعد داده مستقیماً از همان پوشه با `FileSystemDataLoader` خوانده می‌شود - نه از باندل اپ، نه با فشرده‌گشایی مجدد.

اول `archive` و `path_provider` را اضافه کنید:

```yaml
dependencies:
  archive: ^3.6.1
  path_provider: ^2.1.0

flutter:
  assets:
    - assets/data.zip   # فقط همین یک خط - نه صدها ورودی پوشه
```

سپس در نقطه‌ی شروع اپ (مثلاً قبل از `runApp`):

```dart
import 'package:flutter/services.dart' show rootBundle;
import 'package:path_provider/path_provider.dart';
import 'package:world_cities_geo/world_cities_geo.dart';

Future<WorldCitiesRepository> setUpWorldCitiesRepository() async {
  final supportDir = await getApplicationSupportDirectory();
  final targetDir = '${supportDir.path}/world_cities_geo';

  // اولین اجرا: چند ثانیه طول می‌کشد (استخراج ~۴۵۰۰ فایل کوچک).
  // اجراهای بعدی: تقریباً فوری (فقط یک فایل نسخه چک می‌شود).
  final dataDir = await BundledDataExtractor.ensureExtracted(
    archiveBytes: (await rootBundle.load('assets/data.zip')).buffer.asUint8List(),
    targetDirectory: targetDir,
  );

  return WorldCitiesRepository(FileSystemDataLoader(dataDirectory: dataDir));
}
```

نکات:
- استخراج اولین‌بار روی گوشی‌های ضعیف چند ثانیه طول می‌کشد (نوشتن ~۴۵۰۰ فایل کوچک روی دیسک) - در UI یک وضعیت «در حال آماده‌سازی...» نشان دهید.
- اگر بعداً محتوای `data.zip` را عوض کردید (مثلاً کشور جدید اضافه کردید)، `BundledDataExtractor.datasetVersion` را در `lib/src/bundled_data_extractor_io.dart` یک واحد افزایش دهید تا نصب‌های قبلی به‌طور خودکار دوباره استخراج کنند.
- `assets/data.zip` را با `python3 tool/pack_data_zip.py` از `assets/data/` می‌سازید (بعد از هر تغییر در داده، این را دوباره اجرا کنید).
- این روش فقط برای پلتفرم‌های دارای `dart:io` (موبایل/دسکتاپ) کار می‌کند؛ در Flutter Web معنایی ندارد (مرورگر چنین فایل‌سیستمی ندارد) - آنجا از روش ۱ استفاده کنید.

## نکات مهم درباره صحت داده (لطفاً بخوانید)

**۱. جهت قبله (`qibla_rotation`)**
جهت قبله با فرمول استاندارد «سمت اولیه‌ی دایره‌ی بزرگ» (great-circle initial bearing) نسبت به کعبه (`21.4225, 39.8262`) محاسبه شده؛ مقدار بر حسب درجه و **نسبت به شمال حقیقی، در جهت عقربه‌های ساعت (۰ تا ۳۶۰ درجه)** است — همان قراردادی که در اکثر اپ‌های قبله‌نما و کتابخانه‌های praytimes استفاده می‌شود.

⚠️ توجه: برای تبریز این فرمول عدد **۲۰۰.۳۳ درجه** می‌دهد (یعنی تقریباً جنوب-جنوب‌غربی)، نه ۴۸.۵ درجه‌ای که در نمونه‌ی اول شما بود. عدد ۲۰۰ درجه با محاسبات قبله‌ی تبریز در منابع دیگر هم‌خوانی دارد. اگر ۴۸.۵ از یک قرارداد متفاوت (مثلاً زاویه نسبت به جنوب، یا رفرنس فرشی خاص یک اپ) می‌آید، به من بگویید تا فرمول را با همان قرارداد تطبیق بدهم.

**۲. ارتفاع (`elevation`)**
ارتفاع دقیق برای تمام ۱۵۳ هزار شهر در هیچ دیتاست رایگان و آفلاینی موجود نیست. کاری که انجام شد:
- مختصات و سلسله‌مراتب کشور/استان/شهر از پروژه‌ی معتبر و به‌روز [`dr5hn/countries-states-cities-database`](https://github.com/dr5hn/countries-states-cities-database) گرفته شد (۱۵۲٬۹۷۰ شهر).
- ارتفاع از دیتاست [`joelacus/world-cities`](https://github.com/joelacus/world-cities) (منبع ارتفاع: Open-Meteo) با نزدیک‌ترین‌همسایه‌ی جغرافیایی (کمتر از ۸ کیلومتر فاصله، هم‌کشور) به هر شهر متصل شد.
- نتیجه: **۱۴۰٬۵۰۷ شهر (~۹۲٪) دارای ارتفاع واقعی**، و ۱۲٬۴۶۳ شهر (~۸٪) که همسایه‌ی نزدیکی در منبع ارتفاع نداشتند، مقدار `elevation: null` دارند.

**۳. فیلد استان (`state`)**
داده‌ی استان از `dr5hn` استفاده شد، نه از `joelacus` — چون در بررسی اولیه، فیلد استان/ایالت دیتاست joelacus برای چندین کشور (مثلاً ژاپن، ترکیه) به‌وضوح اشتباه بود (شهرهای ژاپنی با استان‌هایی مثل «Tuscany» یا «Rajasthan» برچسب خورده بودند — ظاهراً باگ در مرحله‌ی reverse-geocoding آن پروژه). دیتاست dr5hn قابل‌اعتمادتر و جامعه‌محور است.

**۴. نام فارسی**
هرجا ترجمه‌ی فارسی («fa») در منبع dr5hn موجود بود، در فیلد `nativeName` قرار گرفت (برای شهرها، استان‌ها نام بومی محلی و برای کشورها هم `nativeName` و هم `nameFa` جدا نگه داشته شده چون گاهی متفاوتند).

**۵. کشورهای بدون شهر**
۲۷ کشور/قلمرو کوچک (مثل جبل‌الطارق، ماکائو، جزایر فالکلند، واتیکان، جزایر کوچک اقیانوسی، جنوبگان) در منبع dr5hn هیچ رکورد شهری ندارند و بنابراین در خروجی حذف شدند (لیست کامل در `tool/README.md`).

## لایسنس و اتریبیوشن ⚠️

این بسته شامل داده‌های ترکیبی از دو منبع باز است که **لایسنس‌های متفاوت** دارند و باید رعایت شوند:

- ساختار کشور/استان/شهر: از `dr5hn/countries-states-cities-database`, لایسنس **ODbL v1.0** (Open Database License). این لایسنس **share-alike** است: طبق آن، اگر این دیتابیس (یا مشتق‌شده از آن) را توزیع کنید، باید اتریبیوشن بدهید و نسخه‌ی توزیع‌شده هم باید تحت همان لایسنس (یا سازگار) باشد. برای استفاده‌ی تجاری/بسته (closed-source) حتماً متن کامل ODbL را بررسی کنید.
- ارتفاع: از `joelacus/world-cities` (منبع اصلی: GeoNames + Open-Meteo)، لایسنس **CC BY 4.0** — فقط اتریبیوشن لازم است.

پیشنهاد می‌کنم قبل از انتشار عمومی یا تجاری اپ خود، بند ODbL را با یک وکیل یا حداقل با دقت خودتان بررسی کنید؛ من نمی‌توانم مشاوره‌ی حقوقی بدهم.

## بهینه‌سازی‌های سرعت

نسخه‌ی ۰٫۲٫۰ چند مشکل عملکردی و باگ را برطرف کرد:

1. **پارتیشن‌بندی به کشور → استان.** مهم‌ترین تغییر - جزئیات در بخش «ساختار پروژه» بالا. `states()` و پرس‌وجوی یک استان دیگر کل کشور را پارس نمی‌کنند.
2. **کش در حافظه در هر سه سطح.** فهرست جهانی، متادیتای هر کشور، و هر استان جداگانه کش می‌شوند؛ پرس‌وجوی تکراری برای همان داده رایگان است. `clearCache()` برای پاک کردن کامل کش موجود است.
3. **بارگذاری موازی.** وقتی واقعاً به همه‌ی استان‌های یک کشور نیاز است (`country()`, `searchCities()`)، فایل‌های استان به‌جای پشت‌سرهم، موازی خوانده می‌شوند.
4. **جست‌وجوی نزدیک‌ترین شهر با کران پایین.** `findNearestCity` از باندینگ‌باکس هر استان (که در `index.json` هر کشور ذخیره شده) استفاده می‌کند تا استان‌هایی که قطعاً نمی‌توانند نتیجه‌ی نزدیک‌تری داشته باشند را بدون بارگذاری رد کند - برای کشور بزرگ معمولاً فقط چند فایل استان به‌جای همه‌ی آن‌ها خوانده می‌شود.
5. **رفع باگ وب:** `FileSystemDataLoader` قبلاً بدون قید از نقطه ورود اصلی export می‌شد و چون از `dart:io` استفاده می‌کند، هر اپ Flutter Web که این پکیج را import می‌کرد کامپایل نمی‌شد - حتی اگر اصلاً از `FileSystemDataLoader` استفاده نمی‌کرد. الان با export شرطی حل شده (پیاده‌سازی واقعی در پلتفرم‌های دارای `dart:io`، و یک نسخه‌ی جایگزین بدون آن وابستگی در بقیه‌ی پلتفرم‌ها از جمله وب).
6. **رفع باگ dependency:** `example/main.dart` به `package:path` وابسته بود بدون اینکه در `pubspec.yaml` اعلام شده باشد - رفع شد.
7. **فشرده‌سازی برای حجم APK.** `assets/data.zip` (~۷ مگابایت، فشرده‌شده از ~۳۰ مگابایت خام) به‌همراه `BundledDataExtractor` - آن را یک‌بار در اولین اجرای اپ در یک پوشه‌ی محلی استخراج کنید، بعد از آن `FileSystemDataLoader` معمولی و سریع را روی همان پوشه استفاده کنید. جزئیات در «استفاده در Flutter - روش ۲» بالا.

## API خلاصه

```dart
class WorldCitiesRepository {
  Future<List<CountryIndexEntry>> countries();
  Future<CountryIndex> countryIndex(String iso2);
  Future<List<StateIndexEntry>> states(String iso2);   // سبک - بدون شهر
  Future<StateProvince> state(String iso2, String key); // یک فایل کوچک
  Future<List<City>> citiesInState(String iso2, String key);
  Future<Country> country(String iso2);                 // گران - همه چیز
  Future<List<City>> cities(String iso2, {String? stateName});
  Future<List<City>> searchCities(String iso2, String query);
  Future<City?> findNearestCity(String iso2, double lat, double lng);
  double qiblaForCoordinate(double lat, double lng);
  void clearCache();
}
```
