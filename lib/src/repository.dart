import 'dart:convert';

import 'data_loader.dart';
import 'models.dart';
import 'qibla.dart';

/// Main entry point for querying the country > state > city dataset.
///
/// Reads are done at the finest granularity a query allows:
/// - [countries] reads one small global index file.
/// - [countryIndex] / [states] read one small per-country index file
///   (metadata + state summaries, no cities).
/// - [state] / [citiesInState] read exactly one small per-state file.
///
/// Only [country] - and anything built on it, like [cities] without a
/// `stateName` filter, or [searchCities] - needs every state of a
/// country, since those inherently mean "give me everything". Prefer
/// [state] / [countryIndex] whenever you only need one province or just
/// the metadata; for a large country that's often 10-50x less data to
/// read and parse.
///
/// Everything is cached in memory after first load, so repeated calls for
/// the same country/state are free.
///
/// Example (plain Dart / CLI):
/// ```dart
/// final repo = WorldCitiesRepository(
///   FileSystemDataLoader(dataDirectory: 'assets/data'),
/// );
/// final states = await repo.states('IR');                 // cheap
/// final tehran = await repo.state('IR', states.first.key); // one file
/// ```
class WorldCitiesRepository {
  final WorldCitiesDataLoader _loader;

  List<CountryIndexEntry>? _globalIndexCache;
  final Map<String, CountryIndex> _countryIndexCache = {};
  final Map<String, StateProvince> _stateCache = {};

  WorldCitiesRepository(this._loader);

  /// Returns the list of all countries with summary counts, without
  /// loading any state/city data (cheap - reads a single small index
  /// file, ~40 KB for the whole world).
  Future<List<CountryIndexEntry>> countries() async {
    final cached = _globalIndexCache;
    if (cached != null) return cached;
    final raw = await _loader.loadIndex();
    final list = jsonDecode(raw) as List<dynamic>;
    final parsed = list
        .map((e) => CountryIndexEntry.fromJson(e as Map<String, dynamic>))
        .toList();
    _globalIndexCache = parsed;
    return parsed;
  }

  /// Loads a country's metadata plus a summary (name, id, city count,
  /// bounding box) of each of its states - but NOT their cities. This is
  /// what [states] uses; call it directly if you also want the country
  /// metadata (capital, region, emoji, ...) without paying for a full
  /// [country] load.
  Future<CountryIndex> countryIndex(String iso2) async {
    final key = iso2.toUpperCase();
    final cached = _countryIndexCache[key];
    if (cached != null) return cached;
    final raw = await _loader.loadCountryIndex(key);
    final idx =
        CountryIndex.fromJson(jsonDecode(raw) as Map<String, dynamic>);
    _countryIndexCache[key] = idx;
    return idx;
  }

  /// Returns the states/provinces of a country as lightweight summaries
  /// (no cities loaded). Use [state] to load a specific one's cities.
  Future<List<StateIndexEntry>> states(String iso2) async {
    final idx = await countryIndex(iso2);
    return idx.states;
  }

  /// Loads a single state/province's cities, given the `key` of a
  /// [StateIndexEntry] (from [states] or [countryIndex]). Reads exactly
  /// one small file - typically tens to a few hundred KB, even for a
  /// populous state of a large country.
  Future<StateProvince> state(String iso2, String key) async {
    final cacheKey = '${iso2.toUpperCase()}:$key';
    final cached = _stateCache[cacheKey];
    if (cached != null) return cached;
    final raw = await _loader.loadState(iso2.toUpperCase(), key);
    final parsed =
        StateProvince.fromJson(jsonDecode(raw) as Map<String, dynamic>);
    _stateCache[cacheKey] = parsed;
    return parsed;
  }

  /// Convenience for loading just the cities of one state, given its
  /// [StateIndexEntry.key] (from [states]). Equivalent to
  /// `(await state(iso2, key)).cities`.
  Future<List<City>> citiesInState(String iso2, String key) async {
    final s = await state(iso2, key);
    return s.cities;
  }

  /// Loads full data (every state, every city) for a single country,
  /// fetching that country's state files in parallel. This is inherently
  /// the most expensive call in the API, since it needs everything -
  /// prefer [state] / [countryIndex] when you only need one province or
  /// just the metadata.
  Future<Country> country(String iso2) async {
    final idx = await countryIndex(iso2);
    final loadedStates = await Future.wait(
      idx.states.map((s) => state(iso2, s.key)),
    );
    return Country(
      id: idx.id,
      iso2: idx.iso2,
      iso3: idx.iso3,
      name: idx.name,
      nativeName: idx.nativeName,
      nameFa: idx.nameFa,
      capital: idx.capital,
      region: idx.region,
      subregion: idx.subregion,
      emoji: idx.emoji,
      states: loadedStates,
    );
  }

  /// Returns cities of a country. If [stateName] is given, only that
  /// state's file is loaded (fast, one small file). Without it, every
  /// state is loaded (same cost as [country]).
  Future<List<City>> cities(String iso2, {String? stateName}) async {
    if (stateName != null) {
      final entry = await _findStateByName(iso2, stateName);
      if (entry == null) return [];
      final s = await state(iso2, entry.key);
      return s.cities;
    }
    final c = await country(iso2);
    return c.allCities;
  }

  Future<StateIndexEntry?> _findStateByName(String iso2, String name) async {
    final idx = await countryIndex(iso2);
    final q = name.toLowerCase();
    for (final s in idx.states) {
      if (s.name?.toLowerCase() == q) return s;
    }
    return null;
  }

  /// Case-insensitive search by city name (Latin or native script) within
  /// a country. Necessarily touches every city, so it loads every state
  /// of that country - fetched in parallel.
  Future<List<City>> searchCities(String iso2, String query) async {
    final idx = await countryIndex(iso2);
    final q = query.toLowerCase();
    final loadedStates = await Future.wait(
      idx.states.map((s) => state(iso2, s.key)),
    );
    final results = <City>[];
    for (final s in loadedStates) {
      for (final city in s.cities) {
        if (city.name.toLowerCase().contains(q) ||
            (city.nativeName?.toLowerCase().contains(q) ?? false)) {
          results.add(city);
        }
      }
    }
    return results;
  }

  /// Finds the closest city (great-circle distance) to a coordinate,
  /// within a single country's data.
  ///
  /// Uses each state's bounding box (shipped in the country index) to
  /// skip loading states that can't possibly contain a closer city than
  /// the best match found so far. For a large, many-state country this
  /// typically loads only a handful of state files instead of all of
  /// them.
  Future<City?> findNearestCity(String iso2, double lat, double lng) async {
    final idx = await countryIndex(iso2);
    if (idx.states.isEmpty) return null;

    final candidates = idx.states.toList()
      ..sort(
        (a, b) => _bboxDistanceKm(lat, lng, a)
            .compareTo(_bboxDistanceKm(lat, lng, b)),
      );

    City? best;
    var bestDist = double.infinity;

    for (final entry in candidates) {
      final bboxDist = _bboxDistanceKm(lat, lng, entry);
      // Candidates are sorted ascending by this lower bound, so once even
      // the closest possible point of the current one can't beat our best
      // match so far, none of the remaining (farther) candidates can
      // either - safe to stop.
      if (bboxDist > bestDist) break;

      final s = await state(iso2, entry.key);
      for (final city in s.cities) {
        final d = haversineDistanceKm(
          lat,
          lng,
          city.location.lat,
          city.location.lng,
        );
        if (d < bestDist) {
          bestDist = d;
          best = city;
        }
      }
    }
    return best;
  }

  /// Lower-bound great-circle distance from (lat, lng) to a state's
  /// bounding box: zero if the point is inside it, otherwise the distance
  /// to the nearest edge/corner. Never overestimates, so it's safe to use
  /// for pruning - if a bbox has no info, treat it as distance 0 (can't
  /// rule it out).
  double _bboxDistanceKm(double lat, double lng, StateIndexEntry entry) {
    final bbox = entry.bbox;
    if (bbox == null) return 0;
    final clampedLat = _clamp(lat, bbox.minLat, bbox.maxLat);
    final clampedLng = _clamp(lng, bbox.minLng, bbox.maxLng);
    return haversineDistanceKm(lat, lng, clampedLat, clampedLng);
  }

  double _clamp(double value, double min, double max) {
    if (value < min) return min;
    if (value > max) return max;
    return value;
  }

  /// Computes the Qibla bearing (degrees clockwise from true North) for an
  /// arbitrary coordinate, not limited to cities in the dataset.
  double qiblaForCoordinate(double lat, double lng) =>
      calculateQiblaBearing(lat, lng);

  /// Clears all in-memory caches (global index + country indexes +
  /// states).
  void clearCache() {
    _globalIndexCache = null;
    _countryIndexCache.clear();
    _stateCache.clear();
  }
}
