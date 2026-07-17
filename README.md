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
      models.dart                کلاس‌های Country / StateProvince / City
      qibla.dart                 محاسبه جهت قبله + فاصله هاورساین
      data_loader.dart           اینترفیس بارگذاری داده + پیاده‌سازی FileSystem
      repository.dart            کلاس اصلی پرس‌وجو (WorldCitiesRepository)
  assets/
    data/
      index.json                 فهرست خلاصه‌ی همه‌ی کشورها
      countries/
        IR.json, US.json, ...    داده کامل هر کشور (۲۲۳ فایل)
  example/main.dart
```

هر کشور به‌صورت یک فایل JSON جداگانه ذخیره شده (نه یک فایل غول‌پیکر) تا در اپ‌های موبایل فقط داده‌ی کشور مورد نیاز بارگذاری شود.

## نصب و استفاده (Dart خالص / CLI)

```dart
import 'package:world_cities_geo/world_cities_geo.dart';

final repo = WorldCitiesRepository(
  FileSystemDataLoader(dataDirectory: 'assets/data'),
);

final iran = await repo.country('IR');
final tabriz = iran.states
    .firstWhere((s) => s.name == 'East Azerbaijan')
    .cities
    .firstWhere((c) => c.name == 'Tabriz');

print(tabriz.qiblaRotation); // 200.33
print(tabriz.elevation);     // 1399
```

نمونه کامل‌تر در `example/main.dart`.

## استفاده در Flutter

چون این پکیج به Flutter وابسته نیست، برای بارگذاری داده در اپ Flutter باید یک `WorldCitiesDataLoader` سفارشی با `rootBundle` بنویسید:

```dart
import 'package:flutter/services.dart' show rootBundle;
import 'package:world_cities_geo/world_cities_geo.dart';

class FlutterAssetDataLoader implements WorldCitiesDataLoader {
  @override
  Future<String> loadIndex() =>
      rootBundle.loadString('packages/world_cities_geo/assets/data/index.json');

  @override
  Future<String> loadCountry(String iso2) => rootBundle.loadString(
      'packages/world_cities_geo/assets/data/countries/${iso2.toUpperCase()}.json');
}
```

و در `pubspec.yaml` اپ خودتان:

```yaml
flutter:
  assets:
    - assets/data/           # کل پوشه به‌صورت خودکار شامل می‌شود (Flutter جدید)
```

اگر حجم ۳۰ مگابایت برای اپ شما زیاد است، پیشنهاد می‌شود فقط فایل‌های کشورهایی که واقعاً نیاز دارید (مثلاً فقط `IR.json`) را در اپ باندل کنید، نه کل پوشه‌ی `countries/`.

**۵. کشورهای بدون شهر**
۲۷ کشور/قلمرو کوچک (مثل جبل‌الطارق، ماکائو، جزایر فالکلند، واتیکان، جزایر کوچک اقیانوسی، جنوبگان) در منبع dr5hn هیچ رکورد شهری ندارند و بنابراین در خروجی حذف شدند (لیست کامل در `tool/README.md`).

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

## لایسنس و اتریبیوشن ⚠️

این بسته شامل داده‌های ترکیبی از دو منبع باز است که **لایسنس‌های متفاوت** دارند و باید رعایت شوند:

- ساختار کشور/استان/شهر: از `dr5hn/countries-states-cities-database`, لایسنس **ODbL v1.0** (Open Database License). این لایسنس **share-alike** است: طبق آن، اگر این دیتابیس (یا مشتق‌شده از آن) را توزیع کنید، باید اتریبیوشن بدهید و نسخه‌ی توزیع‌شده هم باید تحت همان لایسنس (یا سازگار) باشد. برای استفاده‌ی تجاری/بسته (closed-source) حتماً متن کامل ODbL را بررسی کنید.
- ارتفاع: از `joelacus/world-cities` (منبع اصلی: GeoNames + Open-Meteo)، لایسنس **CC BY 4.0** — فقط اتریبیوشن لازم است.

پیشنهاد می‌کنم قبل از انتشار عمومی یا تجاری اپ خود، بند ODbL را با یک وکیل یا حداقل با دقت خودتان بررسی کنید؛ من نمی‌توانم مشاوره‌ی حقوقی بدهم.

## API خلاصه

```dart
class WorldCitiesRepository {
  Future<List<CountryIndexEntry>> countries();
  Future<Country> country(String iso2);
  Future<List<StateProvince>> states(String iso2);
  Future<List<City>> cities(String iso2, {String? stateName});
  Future<List<City>> searchCities(String iso2, String query);
  Future<City?> findNearestCity(String iso2, double lat, double lng);
  double qiblaForCoordinate(double lat, double lng);
}
```
