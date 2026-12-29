import 'package:flutter_test/flutter_test.dart';

import '../../tool/structure_rules.dart';

List<String> rulesOf(Map<String, String> files) => <String>[
  for (final Violation violation in checkStructure(<Source>[
    for (final MapEntry<String, String> file in files.entries)
      Source(file.key, file.value.split('\n')),
  ]))
    violation.rule,
];

String import(String path) => "import 'package:app/$path';";

void main() {
  group('the structure rules', () {
    test('accept each layer knowing only the one below it', () {
      expect(
        rulesOf(<String, String>{
          'lib/features/a/presentation/a_cubit.dart': import(
            'features/a/domain/use_a.dart',
          ),
          'lib/features/a/data/a_impl.dart':
              "${import('features/a/domain/use_a.dart')}\n"
              "import 'package:dio/dio.dart';",
          'lib/features/a/domain/use_a.dart':
              "import 'package:equatable/equatable.dart';",
        }),
        isEmpty,
      );
    });

    for (final (String from, String target) in <(String, String)>[
      ('features/a/domain/x.dart', 'features/a/data/y.dart'),
      ('features/a/domain/x.dart', 'features/a/presentation/y.dart'),
      ('features/a/data/x.dart', 'features/a/presentation/y.dart'),
      ('features/a/presentation/x.dart', 'features/a/data/y.dart'),
      ('features/a/presentation/x.dart', 'core/network/y.dart'),
      (
        'features/a/presentation/x.dart',
        'features/a/domain/repositories/y.dart',
      ),
      ('features/a/data/x.dart', 'app/bootstrap.dart'),
      ('core/x.dart', 'features/a/domain/y.dart'),
      ('core/x.dart', 'app/bootstrap.dart'),
    ]) {
      test('refuse $from knowing $target', () {
        expect(rulesOf(<String, String>{'lib/$from': import(target)}), <String>[
          'layer',
        ]);
      });
    }

    for (final String package in <String>[
      'dio/dio',
      'get_it/get_it',
      'printing/printing',
    ]) {
      test('refuse $package in a page', () {
        expect(
          rulesOf(<String, String>{
            'lib/features/a/presentation/x.dart':
                "import 'package:$package.dart';",
          }),
          <String>['layer'],
        );
      });
    }

    test('find Flutter behind a core file the domain reads', () {
      expect(
        rulesOf(<String, String>{
          'lib/features/a/domain/x.dart': import('core/words.dart'),
          'lib/core/words.dart': import('core/colors.dart'),
          'lib/core/colors.dart': "import 'package:flutter/material.dart';",
        }),
        <String>['pure'],
      );
    });

    test('refuse JSON translation and catching in the domain', () {
      expect(
        rulesOf(<String, String>{
          'lib/features/a/domain/x.dart': 'X.fromJson(Object json);',
          'lib/features/a/domain/y.dart': "final word = context.tr('x');",
          'lib/features/a/domain/z.dart': '} on Exception {',
        }),
        <String>['domain', 'domain', 'domain'],
      );
    });

    test('let a feature use only the domain of another', () {
      expect(
        rulesOf(<String, String>{
          'lib/features/a/data/x.dart': import('features/b/domain/y.dart'),
        }),
        isEmpty,
      );
      expect(
        rulesOf(<String, String>{
          'lib/features/a/data/x.dart': import('features/b/data/y.dart'),
          'lib/features/a/presentation/x.dart': import(
            'features/b/presentation/y.dart',
          ),
        }),
        <String>['feature', 'feature'],
      );
    });

    test('let only a page that puts features together show their widgets', () {
      expect(
        rulesOf(<String, String>{
          'lib/features/home/presentation/x.dart': import(
            'features/b/presentation/y.dart',
          ),
        }),
        isEmpty,
      );
      expect(
        rulesOf(<String, String>{
          'lib/features/home/domain/x.dart': import(
            'features/b/routing/y.dart',
          ),
        }),
        <String>['feature'],
      );
    });

    test('refuse features that depend on each other', () {
      expect(
        rulesOf(<String, String>{
          'lib/features/a/domain/x.dart': import('features/b/domain/y.dart'),
          'lib/features/b/domain/y.dart': import('features/c/domain/z.dart'),
          'lib/features/c/domain/z.dart': import('features/a/domain/x.dart'),
        }),
        <String>['cycle', 'cycle', 'cycle'],
      );
    });

    test('refuse a mixin of one class', () {
      expect(
        rulesOf(<String, String>{
          'lib/core/one.dart': 'mixin One {}\nclass A with One {}',
          'lib/core/two.dart':
              'mixin Two {}\nclass B with Two {}\nclass C\n    with Two {}',
        }),
        <String>['mixin'],
      );
    });

    test('refuse a class split over part files', () {
      expect(
        rulesOf(<String, String>{'lib/core/a.dart': "part 'b.dart';"}),
        <String>['part'],
      );
    });

    test('leave success and failure to the cubit', () {
      const String line = '    if (result.isSuccess()) return;';
      expect(
        rulesOf(<String, String>{
          'lib/features/a/presentation/cubit/x.dart': line,
          'lib/features/a/presentation/widgets/x.dart': line,
        }),
        <String>['page'],
      );
    });

    test('refuse open fields in a cubit', () {
      expect(
        rulesOf(<String, String>{
          'lib/core/x.dart':
              'class X extends Cubit<int> {\n'
              '  final XUseCase useCase;\n'
              '  String? circleId;\n'
              '  int _revision = 0;\n'
              '  final String id;\n'
              '}',
        }),
        <String>['open', 'open'],
      );
    });

    test('refuse long comments and long files', () {
      expect(
        rulesOf(<String, String>{
          'lib/core/a.dart': '// One line\n// and another',
          'lib/core/c.dart': '// One, two',
          'lib/core/b.dart': '\n' * lineLimit,
        }),
        <String>['comment', 'comment', 'size'],
      );
    });
  });
}
