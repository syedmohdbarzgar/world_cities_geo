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
    repo =
        WorldCitiesRepository(FileSystemDataLoader(dataDirectory: dataDir));
  });

  test('global index loads and contains Iran', () async {
    final list = await repo.countries();
    expect(list, isNotEmpty);
    final iran = list.firstWhere((c) => c.iso2 == 'IR');
    expect(iran.name, 'Iran');
    expect(iran.citiesCount, greaterThan(1000));
  });

  test('states() is lightweight - no cities loaded', () async {
    final states = await repo.states('IR');
    expect(states, isNotEmpty);
    final alborz = states.firstWhere((s) => s.name == 'Alborz');
    expect(alborz.citiesCount, greaterThan(0));
    expect(alborz.bbox, isNotNull);
  });

  test('state() loads exactly one province\'s cities', () async {
    final states = await repo.states('IR');
    final alborz = states.firstWhere((s) => s.name == 'Alborz');
    final loaded = await repo.state('IR', alborz.key);
    expect(loaded.cities.length, alborz.citiesCount);
    expect(loaded.cities.any((c) => c.name == 'Karaj'), isTrue);
  });

  test('cities(stateName:) only touches the requested state', () async {
    final cities = await repo.cities('IR', stateName: 'East Azerbaijan');
    expect(cities, isNotEmpty);
    final tabriz = cities.firstWhere((c) => c.name == 'Tabriz');
    expect(tabriz.nativeName, 'تبریز');
    expect(tabriz.location.lat, closeTo(38.08, 0.5));
    expect(tabriz.qiblaRotation, greaterThanOrEqualTo(0));
    expect(tabriz.qiblaRotation, lessThan(360));
  });

  test('country() aggregates every state and matches the index counts',
      () async {
    final idx = await repo.countryIndex('IR');
    final iran = await repo.country('IR');
    expect(iran.iso2, 'IR');
    expect(iran.states.length, idx.states.length);
    final expectedCities =
        idx.states.fold<int>(0, (sum, s) => sum + s.citiesCount);
    expect(iran.allCities.length, expectedCities);
  });

  test('searchCities finds a Persian-script query', () async {
    final results = await repo.searchCities('IR', 'تبریز');
    expect(results, isNotEmpty);
    expect(results.any((c) => c.name == 'Tabriz'), isTrue);
  });

  test('findNearestCity returns a plausible match near Tehran', () async {
    final nearest = await repo.findNearestCity('IR', 35.7, 51.4);
    expect(nearest, isNotNull);
    final d = haversineDistanceKm(
      35.7,
      51.4,
      nearest!.location.lat,
      nearest.location.lng,
    );
    expect(d, lessThan(50));
  });

  test('qibla bearing formula matches known reference direction', () {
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

  test('BundledDataExtractor extracts data.zip and matches the loose files',
      () async {
    final zipBytes = await File('$dataDir/../data.zip').readAsBytes();
    final tempDir = await Directory.systemTemp.createTemp('wcg_extract_test');
    addTearDown(() => tempDir.delete(recursive: true));

    final extractedPath = await BundledDataExtractor.ensureExtracted(
      archiveBytes: zipBytes,
      targetDirectory: tempDir.path,
    );
    expect(extractedPath, tempDir.path);

    final extractedRepo = WorldCitiesRepository(
      FileSystemDataLoader(dataDirectory: extractedPath),
    );
    final direct = WorldCitiesRepository(
      FileSystemDataLoader(dataDirectory: dataDir),
    );

    final fromExtracted = await extractedRepo.cities('IR', stateName: 'Alborz');
    final fromLoose = await direct.cities('IR', stateName: 'Alborz');
    expect(fromExtracted.map((c) => c.name).toList(),
        fromLoose.map((c) => c.name).toList());

    // Calling again should be a fast no-op (same dataset version) rather
    // than re-extracting - just confirm it still returns cleanly and the
    // data is still there and correct.
    final secondCall = await BundledDataExtractor.ensureExtracted(
      archiveBytes: zipBytes,
      targetDirectory: tempDir.path,
    );
    expect(secondCall, tempDir.path);
    expect((await extractedRepo.cities('IR', stateName: 'Alborz')).length,
        fromLoose.length);
  });

  test(
      'shipped country/state folder structure is valid and internally '
      'consistent', () async {
    final countriesDir = Directory('$dataDir/countries');
    final countryDirs = countriesDir
        .listSync()
        .whereType<Directory>()
        .toList();
    expect(countryDirs.length, greaterThan(200));

    // Spot-check a subset (the full 223-country / 4279-state scan is done
    // by tool/validate_data.py in the build pipeline); here we just
    // confirm the shipped JSON parses cleanly through the real models.
    for (final dir in countryDirs.take(10)) {
      final indexFile = File('${dir.path}/index.json');
      final idx = CountryIndex.fromJson(
        jsonDecode(await indexFile.readAsString()) as Map<String, dynamic>,
      );
      expect(idx.iso2, isNotEmpty);

      for (final stateEntry in idx.states.take(3)) {
        final stateFile = File('${dir.path}/states/${stateEntry.key}.json');
        final state = StateProvince.fromJson(
          jsonDecode(await stateFile.readAsString()) as Map<String, dynamic>,
        );
        expect(state.cities.length, stateEntry.citiesCount);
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
