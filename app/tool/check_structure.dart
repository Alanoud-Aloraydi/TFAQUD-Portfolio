import 'dart:io';

import 'structure_rules.dart';

bool isGenerated(String path) =>
    path.endsWith('.g.dart') ||
    path.endsWith('.freezed.dart') ||
    path.endsWith('.config.dart');

void main() {
  final Directory lib = Directory('lib');
  if (!lib.existsSync()) {
    stderr.writeln('Run this from the app folder.');
    exit(2);
  }

  final List<Source> sources = <Source>[
    for (final File file in lib.listSync(recursive: true).whereType<File>())
      if (file.path.replaceAll(r'\', '/') case final String path
          when path.endsWith('.dart') && !isGenerated(path))
        Source(path, file.readAsLinesSync()),
  ]..sort((Source a, Source b) => a.path.compareTo(b.path));

  final List<Violation> violations = checkStructure(sources);
  for (final Violation violation in violations) {
    stdout.writeln(
      '${violation.rule}: ${violation.path}: ${violation.message}',
    );
  }
  stdout.writeln('${sources.length} files, ${violations.length} violations.');
  if (violations.isNotEmpty) exit(1);
}
