import 'data_loader.dart';

/// Web/JS stand-in for `FileSystemDataLoader`. The real implementation
/// needs `dart:io`, which doesn't exist on the web - if that file were
/// exported unconditionally from the package's main barrel file, simply
/// running `import 'package:world_cities_geo/world_cities_geo.dart';` in a
/// Flutter Web app would fail to compile, even for code that never
/// touches `FileSystemDataLoader`.
///
/// This stub exists purely so that import compiles cleanly everywhere.
/// Constructing it works fine; actually calling any load method throws a
/// clear [UnsupportedError] instead of a build failure. On Flutter Web (or
/// any platform without disk access) write a [WorldCitiesDataLoader]
/// backed by `rootBundle` / an HTTP fetch instead - see the README.
class FileSystemDataLoader implements WorldCitiesDataLoader {
  final String dataDirectory;

  FileSystemDataLoader({required this.dataDirectory});

  @override
  Future<String> loadIndex() => _unsupported();

  @override
  Future<String> loadCountryIndex(String iso2) => _unsupported();

  @override
  Future<String> loadState(String iso2, String stateKey) => _unsupported();

  Never _unsupported() {
    throw UnsupportedError(
      'FileSystemDataLoader needs dart:io, which is not available on this '
      'platform (e.g. Flutter Web). Provide a WorldCitiesDataLoader backed '
      'by rootBundle or an HTTP fetch instead - see the README.',
    );
  }
}
