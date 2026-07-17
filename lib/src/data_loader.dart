import 'dart:convert';
import 'dart:io';

/// Abstraction over how the bundled JSON data files are read.
///
/// This keeps the package usable both in plain Dart (VM, server, CLI) via
/// [FileSystemDataLoader], and in Flutter apps by implementing this
/// interface with `rootBundle.loadString` (see README for an example -
/// this package intentionally has no `flutter` dependency so it can be
/// used outside Flutter too).
abstract class WorldCitiesDataLoader {
  /// Loads the raw JSON string for the global country index.
  Future<String> loadIndex();

  /// Loads the raw JSON string for a single country, given its ISO2 code
  /// (e.g. "IR", "US").
  Future<String> loadCountry(String iso2);
}

/// Reads the bundled data files straight from disk. Works in the Dart VM,
/// Flutter desktop/mobile (with the package available on disk), and CLI
/// tools. Not usable on Flutter web (use a Flutter-asset based loader
/// there instead, see README).
class FileSystemDataLoader implements WorldCitiesDataLoader {
  /// Path to the `assets/data` directory shipped with this package.
  final String dataDirectory;

  FileSystemDataLoader({required this.dataDirectory});

  @override
  Future<String> loadIndex() {
    return File('$dataDirectory/index.json').readAsString();
  }

  @override
  Future<String> loadCountry(String iso2) {
    return File('$dataDirectory/countries/${iso2.toUpperCase()}.json')
        .readAsString();
  }
}

/// A loader that reads from any in-memory map of already-decoded JSON
/// strings. Handy for tests, or for pre-bundling data another way
/// (e.g. compiled into a Flutter asset bundle and read once at startup).
class InMemoryDataLoader implements WorldCitiesDataLoader {
  final String indexJson;
  final Map<String, String> countryJsonByIso2;

  InMemoryDataLoader(
      {required this.indexJson, required this.countryJsonByIso2});

  @override
  Future<String> loadIndex() async => indexJson;

  @override
  Future<String> loadCountry(String iso2) async {
    final json = countryJsonByIso2[iso2.toUpperCase()];
    if (json == null) {
      throw StateError('No data bundled for country "$iso2"');
    }
    return json;
  }
}

/// Convenience: decode a JSON string list/map. Exposed so custom loaders
/// (e.g. Flutter's rootBundle-based one) can reuse the same decoding path.
dynamic decodeJson(String source) => jsonDecode(source);
