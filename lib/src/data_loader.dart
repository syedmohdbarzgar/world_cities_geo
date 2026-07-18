import 'dart:convert';

/// Abstraction over how the bundled JSON data files are read.
///
/// Data is shipped in three tiers, from cheapest to most expensive:
/// 1. [loadIndex] - the whole world's country list (~40 KB total).
/// 2. [loadCountryIndex] - one country's metadata + state summaries, no
///    cities (a few KB to a few dozen KB).
/// 3. [loadState] - one state/province's cities (typically tens to a few
///    hundred KB, even for a populous state of a large country).
///
/// This tiered shape is what lets `WorldCitiesRepository` avoid loading a
/// whole country just to answer a question about a single province.
///
/// This file intentionally has no `dart:io` import so it's safe to import
/// on every platform, including Flutter Web. The default on-disk
/// implementation, `FileSystemDataLoader`, lives in a separate file for
/// that reason - see the README for how to load data on Flutter (any
/// platform, via `rootBundle`) or plain Dart (VM/desktop/CLI, via
/// `FileSystemDataLoader`).
abstract class WorldCitiesDataLoader {
  /// Loads the raw JSON string for the global country index.
  Future<String> loadIndex();

  /// Loads the raw JSON string for a single country's index: its metadata
  /// plus a summary of each state/province (name, city count, bounding
  /// box) - but NOT the cities themselves. Given its ISO2 code (e.g.
  /// "IR", "US").
  Future<String> loadCountryIndex(String iso2);

  /// Loads the raw JSON string for a single state/province's cities,
  /// given its country's ISO2 code and the state's `key` (from a
  /// `StateIndexEntry`, obtained via [loadCountryIndex]).
  Future<String> loadState(String iso2, String stateKey);
}

/// A loader that reads from in-memory maps of already-decoded JSON
/// strings. Handy for tests, or for pre-bundling data another way (e.g.
/// compiled into a Flutter asset bundle and read once at startup).
class InMemoryDataLoader implements WorldCitiesDataLoader {
  final String indexJson;

  /// Country index JSON, keyed by uppercase ISO2 code.
  final Map<String, String> countryIndexJsonByIso2;

  /// State JSON, keyed by `"ISO2:stateKey"` (uppercase ISO2).
  final Map<String, String> stateJsonByKey;

  InMemoryDataLoader({
    required this.indexJson,
    required this.countryIndexJsonByIso2,
    required this.stateJsonByKey,
  });

  @override
  Future<String> loadIndex() async => indexJson;

  @override
  Future<String> loadCountryIndex(String iso2) async {
    final json = countryIndexJsonByIso2[iso2.toUpperCase()];
    if (json == null) {
      throw StateError('No index bundled for country "$iso2"');
    }
    return json;
  }

  @override
  Future<String> loadState(String iso2, String stateKey) async {
    final json = stateJsonByKey['${iso2.toUpperCase()}:$stateKey'];
    if (json == null) {
      throw StateError('No data bundled for state "$stateKey" in "$iso2"');
    }
    return json;
  }
}

/// Convenience: decode a JSON string list/map. Exposed so custom loaders
/// (e.g. Flutter's rootBundle-based one) can reuse the same decoding path.
dynamic decodeJson(String source) => jsonDecode(source);
