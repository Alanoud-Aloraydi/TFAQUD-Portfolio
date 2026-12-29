import 'package:app/core/constants/cities/african_cities.dart';
import 'package:app/core/constants/cities/asian_cities.dart';
import 'package:app/core/constants/cities/city_group.dart';

class City {
  const City(this.name, this.country, this.zone);

  final String name;
  final String country;
  final String zone;
}

/// The cities whose place the server knows
abstract class Cities {
  Cities._();

  static final List<City> all = List<City>.unmodifiable(<City>[
    for (final CityGroup group in <CityGroup>[...asianCities, ...africanCities])
      for (final String name in group.cities)
        City(name, group.country, group.zone),
  ]);

  static final Map<String, City> _byName = <String, City>{
    for (final City city in all) _normalize(city.name): city,
  };

  static City? find(String? name) =>
      name == null ? null : _byName[_normalize(name)];

  static String? zoneOf(String? name) => find(name)?.zone;

  /// The cities whose name or country has the typed words
  static List<City> search(String query) {
    final String wanted = _normalize(query);
    if (wanted.isEmpty) return all;
    return <City>[
      for (final MapEntry(:key, :value) in _byName.entries)
        if (key.contains(wanted)) value,
      for (final MapEntry(:key, :value) in _byName.entries)
        if (!key.contains(wanted) && _inCountry(value, wanted)) value,
    ];
  }

  static final Map<String, String> _countries = <String, String>{
    for (final City city in all) city.country: _normalize(city.country),
  };

  static bool _inCountry(City city, String wanted) =>
      _countries[city.country]!.contains(wanted);

  static String _normalize(String text) {
    return text
        .trim()
        .replaceAll(RegExp('[\u064B-\u0652]'), '')
        .replaceAll(RegExp('[أإآ]'), 'ا')
        .replaceAll('ة', 'ه')
        .replaceAll('ى', 'ي')
        .replaceAll(RegExp('\\s+'), ' ');
  }
}
