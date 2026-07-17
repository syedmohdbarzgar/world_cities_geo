import 'dart:convert';

import 'data_loader.dart';
import 'models.dart';
import 'qibla.dart';

/// Main entry point for querying the country > state > city dataset.
///
/// Example (plain Dart / CLI, reading data straight from the package
/// folder on disk):
/// ```dart
/// final repo = WorldCitiesRepository(
///   FileSystemDataLoader(dataDirectory: 'assets/data'),
/// );
/// final iran = await repo.country('IR');
/// print(iran.states.first.cities.first);
/// ```
class WorldCitiesRepository {
  final WorldCitiesDataLoader _loader;

  List<CountryIndexEntry>? _indexCache;
  final Map<String, Country> _countryCache = {};

  WorldCitiesRepository(this._loader);

  /// Returns the list of all countries with summary counts, without
  /// loading their full state/city data (cheap - reads a single small
  /// index file).
  Future<List<CountryIndexEntry>> countries() async {
    if (_indexCache != null) return _indexCache!;
    final raw = await _loader.loadIndex();
    final list = jsonDecode(raw) as List<dynamic>;
    _indexCache = list
        .map((e) => CountryIndexEntry.fromJson(e as Map<String, dynamic>))
        .toList();
    return _indexCache!;
  }

  /// Loads full data (states + cities) for a single country by ISO2 code
  /// (e.g. "IR", "US", "DE"). Result is cached in memory after first load.
  Future<Country> country(String iso2) async {
    final key = iso2.toUpperCase();
    final cached = _countryCache[key];
    if (cached != null) return cached;
    final raw = await _loader.loadCountry(key);
    final country = Country.fromJson(jsonDecode(raw) as Map<String, dynamic>);
    _countryCache[key] = country;
    return country;
  }

  /// Returns the states/provinces of a country (loads the country if not
  /// already cached).
  Future<List<StateProvince>> states(String iso2) async {
    final c = await country(iso2);
    return c.states;
  }

  /// Returns all cities of a country, optionally filtered to a single
  /// state/province by name.
  Future<List<City>> cities(String iso2, {String? stateName}) async {
    final c = await country(iso2);
    if (stateName == null) return c.allCities;
    return c.states
        .where((s) => s.name?.toLowerCase() == stateName.toLowerCase())
        .expand((s) => s.cities)
        .toList();
  }

  /// Case-insensitive search by city name (Latin or native script) within
  /// a country's already-loaded data.
  Future<List<City>> searchCities(String iso2, String query) async {
    final c = await country(iso2);
    final q = query.toLowerCase();
    return c.allCities
        .where((city) =>
            city.name.toLowerCase().contains(q) ||
            (city.nativeName?.contains(query) ?? false))
        .toList();
  }

  /// Finds the closest city (by great-circle distance) to a coordinate,
  /// searching within a single country's data.
  Future<City?> findNearestCity(
    String iso2,
    double lat,
    double lng,
  ) async {
    final all = await cities(iso2);
    City? best;
    double bestDist = double.infinity;
    for (final city in all) {
      final d =
          haversineDistanceKm(lat, lng, city.location.lat, city.location.lng);
      if (d < bestDist) {
        bestDist = d;
        best = city;
      }
    }
    return best;
  }

  /// Computes the Qibla bearing (degrees clockwise from true North) for an
  /// arbitrary coordinate, not limited to cities in the dataset.
  double qiblaForCoordinate(double lat, double lng) =>
      calculateQiblaBearing(lat, lng);

  /// Clears all cached data (index + loaded countries).
  void clearCache() {
    _indexCache = null;
    _countryCache.clear();
  }
}
