/// The listed cities of one country that share a time zone
class CityGroup {
  const CityGroup(this.country, this.zone, this.cities);

  final String country;
  final String zone;
  final List<String> cities;
}
