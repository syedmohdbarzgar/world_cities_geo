/// Web/JS stand-in for the real `BundledDataExtractor`. Extracting a zip
/// onto local disk isn't a meaningful operation in a browser, and the real
/// implementation needs `dart:io` - which doesn't exist there. This stub
/// exists purely so `package:world_cities_geo/world_cities_geo.dart`
/// compiles cleanly on web targets even though it exports this utility;
/// calling it there throws a clear error instead of the import failing to
/// resolve at build time.
class BundledDataExtractor {
  static const int datasetVersion = 1;

  static Future<String> ensureExtracted({
    required List<int> archiveBytes,
    required String targetDirectory,
  }) {
    throw UnsupportedError(
      'BundledDataExtractor needs dart:io, which is not available on this '
      'platform (e.g. the web). On Flutter Web, just bundle the individual '
      'JSON assets you need and read them with rootBundle - there is no '
      'APK/IPA size concern there in the first place.',
    );
  }
}
