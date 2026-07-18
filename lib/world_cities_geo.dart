/// Country > State/Province > City geographic dataset for (almost) the
/// whole world, with Qibla bearing and elevation for every city.
library world_cities_geo;

export 'src/data_loader.dart';
// `FileSystemDataLoader` needs `dart:io` to read from disk, which isn't
// available on Flutter Web. This conditional export picks the real
// `dart:io`-backed implementation on platforms that support it, and a
// dependency-free stub everywhere else (constructible, but throws a clear
// error if actually used) - so this whole library keeps compiling on web
// regardless of whether your app ever touches `FileSystemDataLoader`.
export 'src/data_loader_stub.dart'
    if (dart.library.io) 'src/data_loader_io.dart';
// Same reasoning for the (optional, opt-in) bundled-zip extraction
// helper - see README "کاهش حجم APK".
export 'src/bundled_data_extractor_stub.dart'
    if (dart.library.io) 'src/bundled_data_extractor_io.dart';
export 'src/models.dart';
export 'src/qibla.dart';
export 'src/repository.dart';
