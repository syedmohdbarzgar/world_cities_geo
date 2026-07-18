/// Geographic coordinates of a place.
class GeoLocation {
  final double lat;
  final double lng;

  const GeoLocation({required this.lat, required this.lng});

  factory GeoLocation.fromJson(Map<String, dynamic> json) => GeoLocation(
        lat: (json['lat'] as num).toDouble(),
        lng: (json['lng'] as num).toDouble(),
      );

  Map<String, dynamic> toJson() => {'lat': lat, 'lng': lng};

  @override
  String toString() => 'GeoLocation(lat: $lat, lng: $lng)';
}

/// A city / town / locality.
class City {
  /// Numeric identifier (source: countries-states-cities-database).
  final int id;

  /// Latin / local name of the city (e.g. "Tabriz").
  final String name;

  /// Native-script name when available (Persian for Iranian cities, etc.).
  final String? nativeName;

  final GeoLocation location;

  /// Qibla bearing in degrees, measured clockwise from true North (0-360).
  final double qiblaRotation;

  /// Elevation above sea level in metres. Null when no reliable match was
  /// found in the elevation source for this city.
  final int? elevation;

  final int? population;

  final String? timezone;

  const City({
    required this.id,
    required this.name,
    required this.location,
    required this.qiblaRotation,
    this.nativeName,
    this.elevation,
    this.population,
    this.timezone,
  });

  factory City.fromJson(Map<String, dynamic> json) => City(
        id: json['id'] as int,
        name: json['name'] as String,
        nativeName: json['native_name'] as String?,
        location:
            GeoLocation.fromJson(json['location'] as Map<String, dynamic>),
        qiblaRotation: (json['qibla_rotation'] as num).toDouble(),
        elevation: json['elevation'] as int?,
        population: json['population'] as int?,
        timezone: json['timezone'] as String?,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'native_name': nativeName,
        'location': location.toJson(),
        'qibla_rotation': qiblaRotation,
        'elevation': elevation,
        'population': population,
        'timezone': timezone,
      };

  @override
  String toString() => 'City($name, $location)';
}

/// A state / province / region within a country.
class StateProvince {
  /// Numeric identifier, or null for countries without subdivisions.
  final int? id;

  final String? name;

  final String? nativeName;

  final List<City> cities;

  const StateProvince({
    required this.cities,
    this.id,
    this.name,
    this.nativeName,
  });

  factory StateProvince.fromJson(Map<String, dynamic> json) => StateProvince(
        id: json['id'] as int?,
        name: json['name'] as String?,
        nativeName: json['native_name'] as String?,
        cities: (json['cities'] as List<dynamic>)
            .map((e) => City.fromJson(e as Map<String, dynamic>))
            .toList(),
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'native_name': nativeName,
        'cities': cities.map((c) => c.toJson()).toList(),
      };

  @override
  String toString() => 'StateProvince($name, ${cities.length} cities)';
}

/// A country with its states/provinces and cities.
class Country {
  final int id;
  final String iso2;
  final String iso3;
  final String name;
  final String? nativeName;

  /// Persian (fa) translation of the country name, when available.
  final String? nameFa;

  final String? capital;
  final String? region;
  final String? subregion;
  final String? emoji;

  final List<StateProvince> states;

  const Country({
    required this.id,
    required this.iso2,
    required this.iso3,
    required this.name,
    required this.states,
    this.nativeName,
    this.nameFa,
    this.capital,
    this.region,
    this.subregion,
    this.emoji,
  });

  factory Country.fromJson(Map<String, dynamic> json) => Country(
        id: json['id'] as int,
        iso2: json['iso2'] as String,
        iso3: json['iso3'] as String,
        name: json['name'] as String,
        nativeName: json['native_name'] as String?,
        nameFa: json['name_fa'] as String?,
        capital: json['capital'] as String?,
        region: json['region'] as String?,
        subregion: json['subregion'] as String?,
        emoji: json['emoji'] as String?,
        states: (json['states'] as List<dynamic>)
            .map((e) => StateProvince.fromJson(e as Map<String, dynamic>))
            .toList(),
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'iso2': iso2,
        'iso3': iso3,
        'name': name,
        'native_name': nativeName,
        'name_fa': nameFa,
        'capital': capital,
        'region': region,
        'subregion': subregion,
        'emoji': emoji,
        'states': states.map((s) => s.toJson()).toList(),
      };

  /// Flattened list of every city in the country.
  List<City> get allCities => states.expand((s) => s.cities).toList();

  @override
  String toString() => 'Country($name, ${states.length} states)';
}

/// Rough bounding box covering every city within one state/province.
/// Shipped as part of a [StateIndexEntry] so operations like
/// `WorldCitiesRepository.findNearestCity` can skip loading states that
/// can't possibly contain a closer match, without needing to load the
/// state's cities first.
class GeoBoundingBox {
  final double minLat;
  final double maxLat;
  final double minLng;
  final double maxLng;

  const GeoBoundingBox({
    required this.minLat,
    required this.maxLat,
    required this.minLng,
    required this.maxLng,
  });

  factory GeoBoundingBox.fromJson(Map<String, dynamic> json) =>
      GeoBoundingBox(
        minLat: (json['min_lat'] as num).toDouble(),
        maxLat: (json['max_lat'] as num).toDouble(),
        minLng: (json['min_lng'] as num).toDouble(),
        maxLng: (json['max_lng'] as num).toDouble(),
      );

  Map<String, dynamic> toJson() => {
        'min_lat': minLat,
        'max_lat': maxLat,
        'min_lng': minLng,
        'max_lng': maxLng,
      };
}

/// Lightweight summary of one state/province within a [CountryIndex].
/// Does NOT include the list of cities - use [key] with
/// `WorldCitiesRepository.state` (or `WorldCitiesDataLoader.loadState`) to
/// load those on demand, one small file at a time.
class StateIndexEntry {
  /// Storage key for this state. Stable, but treat as opaque - it's
  /// usually the state [id] as a string, or `"_none"` for cities that
  /// aren't assigned to any state/province.
  final String key;

  final int? id;
  final String? name;
  final String? nativeName;
  final int citiesCount;

  /// Bounding box of every city in this state, if it has any (it always
  /// will, in the shipped dataset). Used for fast nearest-city pruning.
  final GeoBoundingBox? bbox;

  const StateIndexEntry({
    required this.key,
    required this.citiesCount,
    this.id,
    this.name,
    this.nativeName,
    this.bbox,
  });

  factory StateIndexEntry.fromJson(Map<String, dynamic> json) =>
      StateIndexEntry(
        key: json['key'] as String,
        id: json['id'] as int?,
        name: json['name'] as String?,
        nativeName: json['native_name'] as String?,
        citiesCount: json['cities_count'] as int,
        bbox: json['bbox'] == null
            ? null
            : GeoBoundingBox.fromJson(json['bbox'] as Map<String, dynamic>),
      );

  Map<String, dynamic> toJson() => {
        'key': key,
        'id': id,
        'name': name,
        'native_name': nativeName,
        'cities_count': citiesCount,
        if (bbox != null) 'bbox': bbox!.toJson(),
      };

  @override
  String toString() => 'StateIndexEntry($name, $citiesCount cities)';
}

/// Lightweight metadata for a country: everything [Country] has EXCEPT the
/// actual city lists, which are loaded per-state on demand via
/// `WorldCitiesRepository.states` + `WorldCitiesRepository.state`.
/// Returned by `WorldCitiesRepository.countryIndex` - cheap to load (a few
/// KB, even for a country with dozens of states), unlike loading every
/// city.
class CountryIndex {
  final int id;
  final String iso2;
  final String iso3;
  final String name;
  final String? nativeName;
  final String? nameFa;
  final String? capital;
  final String? region;
  final String? subregion;
  final String? emoji;

  final List<StateIndexEntry> states;

  const CountryIndex({
    required this.id,
    required this.iso2,
    required this.iso3,
    required this.name,
    required this.states,
    this.nativeName,
    this.nameFa,
    this.capital,
    this.region,
    this.subregion,
    this.emoji,
  });

  factory CountryIndex.fromJson(Map<String, dynamic> json) => CountryIndex(
        id: json['id'] as int,
        iso2: json['iso2'] as String,
        iso3: json['iso3'] as String,
        name: json['name'] as String,
        nativeName: json['native_name'] as String?,
        nameFa: json['name_fa'] as String?,
        capital: json['capital'] as String?,
        region: json['region'] as String?,
        subregion: json['subregion'] as String?,
        emoji: json['emoji'] as String?,
        states: (json['states'] as List<dynamic>)
            .map((e) => StateIndexEntry.fromJson(e as Map<String, dynamic>))
            .toList(),
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'iso2': iso2,
        'iso3': iso3,
        'name': name,
        'native_name': nativeName,
        'name_fa': nameFa,
        'capital': capital,
        'region': region,
        'subregion': subregion,
        'emoji': emoji,
        'states': states.map((s) => s.toJson()).toList(),
      };

  @override
  String toString() => 'CountryIndex($name, ${states.length} states)';
}

/// Lightweight summary entry from the global index (no cities loaded).
class CountryIndexEntry {
  final String iso2;
  final String iso3;
  final String name;
  final String? nativeName;
  final String? nameFa;
  final String? region;
  final String? emoji;
  final int statesCount;
  final int citiesCount;

  const CountryIndexEntry({
    required this.iso2,
    required this.iso3,
    required this.name,
    required this.statesCount,
    required this.citiesCount,
    this.nativeName,
    this.nameFa,
    this.region,
    this.emoji,
  });

  factory CountryIndexEntry.fromJson(Map<String, dynamic> json) =>
      CountryIndexEntry(
        iso2: json['iso2'] as String,
        iso3: json['iso3'] as String,
        name: json['name'] as String,
        nativeName: json['native_name'] as String?,
        nameFa: json['name_fa'] as String?,
        region: json['region'] as String?,
        emoji: json['emoji'] as String?,
        statesCount: json['states_count'] as int,
        citiesCount: json['cities_count'] as int,
      );

  @override
  String toString() => '$emoji $name ($iso2): $citiesCount cities';
}
