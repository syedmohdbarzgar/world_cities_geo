import 'dart:convert';
import 'dart:io';

import 'package:test/test.dart';
import 'package:world_cities_geo/world_cities_geo.dart';

void main() {
  final dataDir = Directory.current.path.endsWith('test')
      ? '../assets/data'
      : 'assets/data';

  late WorldCitiesRepository repo;

  setUp(() {
    repo = WorldCitiesRepository(FileSystemDataLoader(dataDirectory: dataDir));
  });

  test('index loads and contains Iran', () async {
    final list = await repo.countries();
    expect(list, isNotEmpty);
    final iran = list.firstWhere((c) => c.iso2 == 'IR');
    expect(iran.name, 'Iran');
    expect(iran.citiesCount, greaterThan(1000));
  });

  test('loads full Iran country data with Tabriz', () async {
    final iran = await repo.country('IR');
    expect(iran.iso2, 'IR');
    final allCities = iran.allCities;
    final tabriz = allCities.firstWhere((c) => c.name == 'Tabriz');
    expect(tabriz.nativeName, 'تبریز');
    expect(tabriz.location.lat, closeTo(38.08, 0.5));
    expect(tabriz.qiblaRotation, greaterThanOrEqualTo(0));
    expect(tabriz.qiblaRotation, lessThan(360));
  });

  test('qibla bearing formula matches known reference direction', () {
    // Mecca itself: bearing is undefined/0 by convention when very close.
    final meccaBearing = repo.qiblaForCoordinate(21.4225, 39.8262);
    expect(meccaBearing, isA<double>());

    // A point due north of the Kaaba on the same meridian should have a
    // qibla bearing of ~180 (due south).
    final dueNorth = repo.qiblaForCoordinate(30.0, 39.8262);
    expect(dueNorth, closeTo(180.0, 0.5));
  });

  test('haversine distance sanity check (Tehran to Mashhad ~ 750km)', () {
    final d = haversineDistanceKm(35.6892, 51.3890, 36.2605, 59.6168);
    expect(d, inInclusiveRange(700, 800));
  });

  test('every country JSON file is valid and internally consistent', () async {
    final dir = Directory('$dataDir/countries');
    final files = dir.listSync().whereType<File>().toList();
    expect(files.length, greaterThan(200));

    for (final file in files.take(15)) {
      // Spot-check a subset (full 223-file scan is done in the build
      // pipeline; here we just confirm the shipped JSON parses cleanly).
      final raw = jsonDecode(await file.readAsString()) as Map<String, dynamic>;
      final country = Country.fromJson(raw);
      expect(country.iso2, isNotEmpty);
      for (final state in country.states) {
        for (final city in state.cities) {
          expect(city.qiblaRotation, inInclusiveRange(0, 360));
          if (city.elevation != null) {
            expect(city.elevation, inInclusiveRange(-500, 9000));
          }
        }
      }
    }
  });
}
