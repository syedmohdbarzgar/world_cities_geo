import 'dart:io';

import 'data_loader.dart';

/// Reads data straight off disk using `dart:io`. Works on the Dart VM,
/// Flutter mobile, and Flutter desktop - NOT Flutter Web (`dart:io` isn't
/// available there; see `data_loader_stub.dart`, which is what actually
/// gets compiled in on web targets instead of this file).
///
/// [dataDirectory] should point at the package's `assets/data` folder (or
/// wherever you've copied it to), containing `index.json` and a
/// `countries/` subfolder.
class FileSystemDataLoader implements WorldCitiesDataLoader {
  final String dataDirectory;

  FileSystemDataLoader({required this.dataDirectory});

  @override
  Future<String> loadIndex() =>
      File('$dataDirectory/index.json').readAsString();

  @override
  Future<String> loadCountryIndex(String iso2) => File(
        '$dataDirectory/countries/${iso2.toUpperCase()}/index.json',
      ).readAsString();

  @override
  Future<String> loadState(String iso2, String stateKey) => File(
        '$dataDirectory/countries/${iso2.toUpperCase()}/states/$stateKey.json',
      ).readAsString();
}
