## 0.3.0

- Added `assets/data.zip`: the whole dataset compressed into one file
  (~7 MB vs. ~30 MB raw - JSON compresses well). Built from `assets/data`
  by the new `tool/pack_data_zip.py`.
- Added `BundledDataExtractor.ensureExtracted()`: extracts that zip into a
  local, app-writable directory once (checked via a small version marker
  file, so repeat launches are a no-op), so a Flutter app can bundle just
  the ~7 MB zip instead of ~4,500 loose JSON files - directly reducing
  APK/IPA size - and, from the extraction directory onward, read data
  with the normal fast `FileSystemDataLoader`, no unzip cost on every
  launch and no per-country/per-state asset declarations needed in
  `pubspec.yaml`.
- New dependency: `archive` (pure Dart, no native code), used only by
  `BundledDataExtractor`. Like `FileSystemDataLoader`, it's exported
  conditionally so it (and its `dart:io` usage) compiles out cleanly on
  web - unused code is tree-shaken from your app regardless.
- See README "استفاده در Flutter - روش ۲" for the full setup.

## 0.2.0

**Data layout (breaking):** each country's data is no longer one flat
`countries/{ISO2}.json` file. It's now `countries/{ISO2}/index.json`
(metadata + per-state summary, no cities) plus one small file per
state/province under `countries/{ISO2}/states/{key}.json`. Loading a
single province now reads one small file instead of parsing that whole
country - for a large country (e.g. the US, ~50 states) that's roughly a
50x reduction in bytes parsed for a single-state query. Total on-disk
JSON size is essentially unchanged (~30 MB); it's just partitioned
differently.

- `WorldCitiesDataLoader.loadCountry` replaced by `loadCountryIndex` +
  `loadState`.
- `WorldCitiesRepository.states()` now returns lightweight
  `StateIndexEntry` summaries (no cities) instead of full `StateProvince`
  objects with all cities preloaded. Use the new `state()` /
  `citiesInState()` to load one province's cities.
- New `WorldCitiesRepository.countryIndex()` for country metadata without
  loading any cities.
- `findNearestCity` now uses each state's bounding box (shipped in the
  new country index) to skip loading states that can't contain a closer
  match, instead of always loading the whole country.
- `country()` is unchanged in what it returns (a full `Country`), but now
  fetches that country's state files in parallel instead of parsing one
  large blob.
- Fixed: `FileSystemDataLoader` (needs `dart:io`) was exported
  unconditionally from the main library, which broke compilation on
  Flutter Web even for code that never used it. It's now resolved via a
  conditional export - the real implementation on platforms with
  `dart:io`, and a dependency-free stub (throws a clear error if used)
  everywhere else, including web.
- Fixed: `example/main.dart` imported `package:path`, which was never a
  declared dependency and would fail to resolve. Rewritten without it.
- Added `tool/resplit_by_state.py` to re-partition old flat per-country
  data into the new layout without re-running the full source-download +
  elevation-matching pipeline.
- Added `tool/validate_data.py` to check the shipped JSON structurally
  matches what the Dart models expect (types, required fields, file
  cross-references, counts).
- Added `tool/generate_flutter_assets.py`: Flutter does not bundle
  subfolders automatically, so a nested per-state layout needs every leaf
  folder listed explicitly in `pubspec.yaml`. This generates that list for
  the countries you actually need.

## 0.1.0

- Initial release.
- 223 countries, ~4,280 states/provinces, ~152,970 cities.
- Qibla bearing computed for every city (great-circle bearing to the Kaaba).
- Elevation matched for ~92% of cities from an Open-Meteo-sourced dataset.
- Persian ("fa") native names included where available from source translations.
