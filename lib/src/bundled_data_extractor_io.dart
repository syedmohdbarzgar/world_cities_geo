import 'dart:io';
import 'dart:typed_data';

import 'package:archive/archive.dart';

/// Extracts a shipped, zipped copy of the dataset (built by
/// `tool/pack_data_zip.py` into `assets/data.zip`) into a local directory
/// once, so subsequent app launches read plain small JSON files straight
/// off disk via `FileSystemDataLoader` - no unzip cost on every launch,
/// and no need to bundle ~4,500 loose files into the app package (which
/// bloats APK/IPA size and, on Flutter, requires declaring every leaf
/// folder in `pubspec.yaml` - see `tool/generate_flutter_assets.py`).
///
/// Not available on the web (see the stub used there instead) - there's
/// no equivalent "extract a zip onto local disk" operation in a browser.
class BundledDataExtractor {
  /// Bump this whenever the bundled `data.zip` contents change, so
  /// installs that already extracted an older copy know to re-extract
  /// instead of silently keeping stale data.
  static const int datasetVersion = 1;

  static const _versionFileName = '.world_cities_geo_version';

  /// Ensures the dataset is extracted and up to date under
  /// [targetDirectory], then returns that same path. Safe to call on
  /// every app start - it only actually re-extracts on first run, or
  /// after [datasetVersion] changes; otherwise it returns almost
  /// immediately after a single small file read.
  ///
  /// [archiveBytes] is the raw bytes of `assets/data.zip` - in Flutter,
  /// get these with
  /// `(await rootBundle.load('assets/data.zip')).buffer.asUint8List()`;
  /// in plain Dart, `await File('assets/data.zip').readAsBytes()`.
  ///
  /// [targetDirectory] should be an app-writable, persistent directory -
  /// in Flutter that's typically whatever `path_provider`'s
  /// `getApplicationSupportDirectory()` gives you, with a subfolder
  /// appended (e.g. `'${supportDir.path}/world_cities_geo'`).
  static Future<String> ensureExtracted({
    required List<int> archiveBytes,
    required String targetDirectory,
  }) async {
    final targetDir = Directory(targetDirectory);
    final versionFile = File('$targetDirectory/$_versionFileName');

    if (await versionFile.exists()) {
      final stored = int.tryParse(
        (await versionFile.readAsString()).trim(),
      );
      if (stored == datasetVersion) {
        return targetDirectory; // already extracted and up to date
      }
    }

    // Either never extracted, or an older/unknown version is sitting
    // there - start clean so no stale files from a previous dataset
    // linger alongside the new ones.
    if (await targetDir.exists()) {
      await targetDir.delete(recursive: true);
    }
    await targetDir.create(recursive: true);

    final archive = ZipDecoder().decodeBytes(
      archiveBytes is Uint8List ? archiveBytes : Uint8List.fromList(archiveBytes),
    );

    for (final entry in archive) {
      // Defensive: never let an entry name write outside targetDirectory.
      final name = entry.name;
      if (name.contains('..')) continue;

      final outPath = '$targetDirectory/$name';
      if (entry.isFile) {
        final content = entry.content as List<int>;
        final outFile = File(outPath);
        await outFile.create(recursive: true);
        await outFile.writeAsBytes(content);
      } else {
        await Directory(outPath).create(recursive: true);
      }
    }

    await versionFile.writeAsString(datasetVersion.toString());
    return targetDirectory;
  }
}
