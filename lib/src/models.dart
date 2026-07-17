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
