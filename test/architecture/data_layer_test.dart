import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  final features = Directory('lib/src/features')
      .listSync()
      .whereType<Directory>();

  List<String> dartFiles(Directory directory) => directory
      .listSync(recursive: true)
      .whereType<File>()
      .map((file) => file.path)
      .where((path) => path.endsWith('.dart'))
      .toList();

  test('every feature with a remote data source has a local one', () {
    for (final feature in features) {
      final names = dartFiles(feature).map((path) => path.split('/').last);
      if (!names.any((name) => name.contains('remote_data_source'))) continue;
      expect(
        names.any((name) => name.contains('local_data_source_impl')),
        isTrue,
        reason: '${feature.path} must store what it shows on the device.',
      );
    }
  });

  test('screens get pull-to-refresh from the core widgets', () {
    for (final feature in features) {
      for (final path in dartFiles(feature)) {
        expect(
          File(path).readAsStringSync(),
          isNot(contains('RefreshIndicator(')),
          reason:
              '$path bypasses the throttled refresh of AsyncBlocBuilder and '
              'PaginatedListWidget.',
        );
      }
    }
  });
}
