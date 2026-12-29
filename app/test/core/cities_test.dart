import 'package:app/core/constants/cities/cities.dart';
import 'package:app/core/utils/time_zones.dart';
import 'package:flutter_test/flutter_test.dart';

List<String> _names(String query) => <String>[
  for (final City city in Cities.search(query)) city.name,
];

void main() {
  group('Cities', () {
    test('an empty search gives every city', () {
      expect(Cities.search(''), Cities.all);
      expect(Cities.search('   '), Cities.all);
    });

    test('a search finds the part of a name', () {
      expect(_names('رياض'), <String>['الرياض']);
    });

    test('another way of writing a letter finds the same city', () {
      expect(_names('ابها'), <String>['أبها']);
      expect(_names('مكه'), <String>['مكة المكرمة']);
      expect(Cities.find(' القاهره ')?.name, 'القاهرة');
      expect(Cities.find('عمان')?.name, 'عمّان');
    });

    test('the name of a country finds its cities after the named ones', () {
      final List<String> names = _names('تونس');

      expect(names.first, 'تونس العاصمة');
      expect(names, containsAll(<String>['صفاقس', 'سوسة']));
      expect(names, isNot(contains('الرياض')));
    });

    test('two cities of one name are told apart by their country', () {
      expect(_names('طرابلس'), hasLength(2));
      expect(Cities.zoneOf('طرابلس (ليبيا)'), 'Africa/Tripoli');
      expect(Cities.zoneOf('طرابلس (لبنان)'), 'Asia/Beirut');
    });

    test('a listed city has its own zone and a typed one has none', () {
      expect(Cities.zoneOf('جدة'), 'Asia/Riyadh');
      expect(Cities.zoneOf('دبي'), 'Asia/Dubai');
      expect(Cities.zoneOf('القاهرة'), 'Africa/Cairo');
      expect(Cities.zoneOf('لندن'), isNull);
      expect(Cities.zoneOf(null), isNull);
    });

    test('no city is written twice', () {
      expect(
        Cities.all.map((City city) => Cities.find(city.name)).toSet().length,
        Cities.all.length,
      );
    });

    test('the phone knows the zone of every city', () {
      final Set<String> known = knownTimeZones().toSet();

      expect(
        Cities.all.map((City city) => city.zone).toSet().difference(known),
        isEmpty,
      );
    });
  });
}
