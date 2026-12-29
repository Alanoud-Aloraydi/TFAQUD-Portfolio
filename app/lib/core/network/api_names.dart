// The server spells every name in snake case
extension ApiName on Enum {
  String get apiName => name.replaceAllMapped(
    RegExp('[A-Z]'),
    (letter) => '_${letter[0]!.toLowerCase()}',
  );
}

extension ApiNames<T extends Enum> on List<T> {
  T? byApiName(Object? name) =>
      where((value) => value.apiName == name).firstOrNull;

  // A name newer than this app reads as the given one
  T? optionalByApiName(Object? name, {required T unknown}) =>
      name == null ? null : byApiName(name) ?? unknown;
}
