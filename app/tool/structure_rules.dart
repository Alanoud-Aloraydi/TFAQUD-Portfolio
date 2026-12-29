/// Features that put other features' widgets together on one page
const Set<String> composingFeatures = <String>{
  'home',
  'simplified_mode',
  'onboarding',
  'account',
};

/// Features whose widgets any feature may show
const Set<String> sharedFeatures = <String>{'snoozes'};

const Set<String> _purePackages = <String>{
  'equatable',
  'multiple_result',
  'meta',
  'intl',
  'timezone',
  'hijri',
};

/// What a page may use so a plugin stays behind the data layer or core
const Set<String> _pagePackages = <String>{
  'flutter',
  'flutter_bloc',
  'go_router',
  'easy_localization',
  'equatable',
  'multiple_result',
  'native_glass_navbar',
  'crystal_navigation_bar',
};

const Set<String> _impureLibraries = <String>{
  'dart:ui',
  'dart:io',
  'dart:convert',
};

const int lineLimit = 300;

class Violation {
  Violation(this.rule, this.path, this.message);

  final String rule;
  final String path;
  final String message;
}

/// One file of `lib` as the rules read it
class Source {
  Source(this.path, this.lines)
    : targets = <String>[
        for (final String line in lines)
          if (_import.firstMatch(line)?.group(1) case final String target)
            target,
      ];

  static final RegExp _import = RegExp(r"^(?:import|export)\s+'([^']+)'");
  static const String _own = 'package:app/';

  final String path;
  final List<String> lines;
  final List<String> targets;

  /// The files of the app it imports as paths inside `lib`
  late final List<String> imports = <String>[
    for (final String target in targets)
      if (target.startsWith(_own)) 'lib/${target.substring(_own.length)}',
  ];

  late final List<String> packages = <String>[
    for (final String target in targets)
      if (!target.startsWith(_own)) target,
  ];

  String? get feature => featureOf(path);
  String? get layer => layerOf(path);
}

String? featureOf(String path) =>
    RegExp('^lib/features/([^/]+)/').firstMatch(path)?.group(1);

String? layerOf(String path) =>
    RegExp('^lib/features/[^/]+/([^/]+)/').firstMatch(path)?.group(1);

List<Violation> checkStructure(List<Source> sources) => <Violation>[
  for (final Source source in sources) ...<Violation>[
    ..._size(source),
    ..._comments(source),
    ..._layers(source),
    ..._features(source),
    ..._domainText(source),
    ..._parts(source),
    ..._pageResults(source),
    ..._openCubits(source),
  ],
  ..._impureDomain(sources),
  ..._featureCycles(sources),
  ..._lonelyMixins(sources),
];

Iterable<Violation> _size(Source source) sync* {
  final int length = source.lines.length;
  if (length > lineLimit) {
    yield Violation('size', source.path, '$length lines, limit $lineLimit');
  }
}

Iterable<Violation> _comments(Source source) sync* {
  bool before = false;
  int broken = 0;
  for (final String line in source.lines) {
    final String text = line.trim();
    final bool comment = text.startsWith('//') && !text.startsWith('// ignore');
    final bool wrong = before || text.endsWith('.') || text.contains(',');
    if (comment && wrong) broken++;
    before = comment;
  }
  if (broken > 0) {
    yield Violation(
      'comment',
      source.path,
      '$broken comments longer than one short line without commas',
    );
  }
}

/// What a file of each layer may not import
Iterable<Violation> _layers(Source source) sync* {
  final String? layer = source.layer;
  final bool core = source.path.startsWith('lib/core/');
  for (final String imported in source.imports) {
    final String? target = layerOf(imported);
    final bool wrong = switch (layer) {
      'domain' => target == 'data' || target == 'presentation',
      'data' => target == 'presentation',
      'presentation' =>
        target == 'data' ||
            imported.contains('/domain/repositories/') ||
            imported.startsWith('lib/core/network/'),
      _ => false,
    };
    final bool outward =
        imported.startsWith('lib/app/') && !source.path.startsWith('lib/app/');
    final bool upward = core && imported.startsWith('lib/features/');
    final bool root = imported == 'lib/main.dart';
    if (wrong || (outward && (core || layer != null)) || upward || root) {
      yield Violation(
        'layer',
        source.path,
        '${layer ?? 'core'} imports $imported',
      );
    }
  }
  if (layer != 'presentation') return;
  for (final String package in source.packages) {
    if (package.startsWith('package:') &&
        !_pagePackages.contains(_nameOf(package))) {
      yield Violation('layer', source.path, 'presentation imports $package');
    }
  }
}

/// A feature reaches another one through its domain only
Iterable<Violation> _features(Source source) sync* {
  final String? feature = source.feature;
  if (feature == null) return;
  for (final String imported in source.imports) {
    final String? other = featureOf(imported);
    if (other == null || other == feature) continue;
    final bool shown =
        composingFeatures.contains(feature) || sharedFeatures.contains(other);
    final bool allowed = switch (layerOf(imported)) {
      'domain' => true,
      'presentation' || 'routing' =>
        shown &&
            const <String>{'presentation', 'routing'}.contains(source.layer),
      _ => false,
    };
    if (!allowed) {
      yield Violation('feature', source.path, '$feature imports $imported');
    }
  }
}

final RegExp _json = RegExp(
  r'\b(?:fromJson|toJson)\b|\.tr\(|\bcatch \(|\} on \w+',
);

Iterable<Violation> _domainText(Source source) sync* {
  if (source.layer != 'domain') return;
  final int found = source.lines.where(_json.hasMatch).length;
  if (found > 0) {
    yield Violation(
      'domain',
      source.path,
      '$found lines of JSON or translation or catching in the domain',
    );
  }
}

/// Parts share private fields so they hide one large class
Iterable<Violation> _parts(Source source) sync* {
  if (source.lines.any((String line) => line.startsWith('part '))) {
    yield Violation('part', source.path, 'a class split over part files');
  }
}

final RegExp _result = RegExp(
  r'\bResult<|\btryGet(?:Success|Error)\b|\bis(?:Success|Error)\(\)',
);

/// A widget reads a state and leaves success and failure to its cubit
Iterable<Violation> _pageResults(Source source) sync* {
  if (source.layer != 'presentation' || source.path.contains('/cubit/')) {
    return;
  }
  final int found = source.lines.where(_result.hasMatch).length;
  if (found > 0) {
    yield Violation('page', source.path, '$found results in a widget');
  }
}

final RegExp _cubit = RegExp(r'^class \w+ extends (?:Cubit|Bloc)<');
final RegExp _openField = RegExp(
  r'^  (?:late )?(?!final |static |late |return )[A-Za-z][\w<>?, ]* [a-z]\w*(?: =(?!>).*)?;$',
);
final RegExp _openUseCase = RegExp(r'^  final \w+UseCase [a-z]\w*;');

/// What a cubit remembers changes only through its own methods
Iterable<Violation> _openCubits(Source source) sync* {
  bool inside = false;
  for (final String line in source.lines) {
    if (_cubit.hasMatch(line)) inside = true;
    if (line.startsWith('}')) inside = false;
    if (inside && (_openField.hasMatch(line) || _openUseCase.hasMatch(line))) {
      yield Violation('open', source.path, 'open field: ${line.trim()}');
    }
  }
}

/// Follows the imports so an impure file behind a pure one is found too
Iterable<Violation> _impureDomain(List<Source> sources) sync* {
  final Map<String, Source> byPath = <String, Source>{
    for (final Source source in sources) source.path: source,
  };
  for (final Source source in sources) {
    if (source.layer != 'domain') continue;
    final Set<String> seen = <String>{source.path};
    final List<Source> waiting = <Source>[source];
    while (waiting.isNotEmpty) {
      final Source next = waiting.removeLast();
      final String? impure = next.packages.where(_isImpure).firstOrNull;
      if (impure != null) {
        yield Violation(
          'pure',
          source.path,
          'domain reaches $impure through ${next.path}',
        );
        break;
      }
      for (final String imported in next.imports) {
        final Source? found = byPath[imported];
        if (found != null && seen.add(imported)) waiting.add(found);
      }
    }
  }
}

bool _isImpure(String target) {
  if (target.startsWith('dart:')) return _impureLibraries.contains(target);
  if (!target.startsWith('package:')) return false;
  return !_purePackages.contains(_nameOf(target));
}

String _nameOf(String package) =>
    package.substring('package:'.length).split('/').first;

Iterable<Violation> _featureCycles(List<Source> sources) sync* {
  final Map<String, Set<String>> uses = <String, Set<String>>{};
  for (final Source source in sources) {
    final String? feature = source.feature;
    if (feature == null) continue;
    uses.putIfAbsent(feature, () => <String>{}).addAll(<String>{
      for (final String imported in source.imports)
        if (featureOf(imported) case final String other)
          if (other != feature) other,
    });
  }
  for (final String feature in uses.keys) {
    final Set<String> reached = <String>{};
    final List<String> waiting = <String>[...?uses[feature]];
    while (waiting.isNotEmpty) {
      final String next = waiting.removeLast();
      if (reached.add(next)) waiting.addAll(uses[next] ?? const <String>{});
    }
    if (reached.contains(feature)) {
      yield Violation(
        'cycle',
        'lib/features/$feature',
        '$feature depends on itself through other features',
      );
    }
  }
}

/// A mixin of one class only hides a part of that class
Iterable<Violation> _lonelyMixins(List<Source> sources) sync* {
  final RegExp declared = RegExp(r'^(?:base )?mixin (\w+)');
  final String all = sources
      .map((Source source) => source.lines.join('\n'))
      .join('\n');
  for (final Source source in sources) {
    for (final String line in source.lines) {
      final String? name = declared.firstMatch(line)?.group(1);
      if (name == null) continue;
      final int users = RegExp('\\bwith\\b[^{;]*\\b$name\\b')
          .allMatches(all)
          .length;
      if (users < 2) {
        yield Violation(
          'mixin',
          source.path,
          '$name is mixed into $users class',
        );
      }
    }
  }
}
