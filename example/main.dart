import 'dart:io';

import 'package:world_cities_geo/world_cities_geo.dart';

// Run with: dart run example/main.dart   (from the package root)
// Also works if run with the cwd set to example/ itself.
Future<void> main() async {
  final dataDir =
      Directory('assets/data').existsSync() ? 'assets/data' : '../assets/data';

  final repo = WorldCitiesRepository(
    FileSystemDataLoader(dataDirectory: dataDir),
  );

  // 1. Every country, as lightweight summaries - reads one small file.
  final countries = await repo.countries();
  print('Total countries: ${countries.length}');
  print(countries.firstWhere((c) => c.iso2 == 'IR'));

  // 2. States of a country, still without loading any cities - reads one
  //    small per-country index file, not every city in the country.
  final states = await repo.states('IR');
  print('Iran has ${states.length} states/provinces');
  final eastAzerbaijan = states.firstWhere((s) => s.name == 'East Azerbaijan');

  // 3. Load just that ONE state's cities - reads one small file, not the
  //    whole country.
  final tabrizState = await repo.state('IR', eastAzerbaijan.key);
  final tabriz = tabrizState.cities.firstWhere((c) => c.name == 'Tabriz');
  print(tabriz);
  print('Qibla bearing: ${tabriz.qiblaRotation}°');
  print('Elevation: ${tabriz.elevation} m');

  // 4. Search by name, even in Persian script (loads every state of the
  //    country, since a search inherently has to check every city).
  final results = await repo.searchCities('IR', 'تبریز');
  print('Search results for تبریز: $results');

  // 5. Nearest city to an arbitrary coordinate - uses each state's
  //    bounding box to skip loading states that can't contain a closer
  //    match, so this is usually far cheaper than loading the country.
  final nearest = await repo.findNearestCity('IR', 35.7, 51.4);
  print('Nearest city to (35.7, 51.4): $nearest');

  // 6. Qibla direction for any coordinate, no dataset lookup needed.
  print(
    'Qibla from Tehran city centre: '
    '${repo.qiblaForCoordinate(35.6892, 51.3890)}°',
  );

  // 7. Only reach for the full country (every state, every city) when you
  //    actually need everything - e.g. building an offline search index.
  final iran = await repo.country('IR');
  print('Loaded all ${iran.allCities.length} cities of Iran');
}
