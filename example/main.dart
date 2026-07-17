import 'dart:io';
import 'package:path/path.dart' as p;
import 'package:world_cities_geo/world_cities_geo.dart';

Future<void> main() async {
  // ---------- اصلاح مسیر داده ----------
  // مسیر دایرکتوری که فایل main.dart در آن قرار دارد (example/)
  final scriptDir = p.dirname(Platform.script.toFilePath());
  // ساخت مسیر مطلق به پوشه assets/data که یک سطح بالاتر از example است
  final dataDir = p.normalize(p.join(scriptDir, '..', 'assets', 'data'));

  // بارگذاری ریپازیتوری با مسیر اصلاح‌شده
  final repo = WorldCitiesRepository(
    FileSystemDataLoader(dataDirectory: dataDir),
  );

  // ---------- بدنه اصلی برنامه (همان کد قبلی) ----------
  // 1. لیست همه کشورها (سبک – فقط فایل ایندکس خوانده می‌شود)
  final countries = await repo.countries();
  print('Total countries: ${countries.length}');
  print(countries.firstWhere((c) => c.iso2 == 'IR'));

  // 2. بارگذاری کامل یک کشور (ایالت‌ها و شهرها)
  final iran = await repo.country('IR');
  final tabrizState =
      iran.states.firstWhere((s) => s.name == 'East Azerbaijan');
  final tabriz = tabrizState.cities.firstWhere((c) => c.name == 'Tabriz');
  print(tabriz);
  print('Qibla bearing: ${tabriz.qiblaRotation}°');
  print('Elevation: ${tabriz.elevation} m');

  // 3. جستجو بر اساس نام (حتی با خط فارسی)
  final results = await repo.searchCities('IR', 'تبریز');
  print('Search results for تبریز: $results');

  // 4. نزدیک‌ترین شهر به یک مختصات دلخواه
  final nearest = await repo.findNearestCity('IR', 35.7, 51.4);
  print('Nearest city to (35.7, 51.4): $nearest');

  // 5. جهت قبله برای هر مختصات (بدون نیاز به دیتاست)
  print(
      'Qibla from Tehran city centre: ${repo.qiblaForCoordinate(35.6892, 51.3890)}°');
}