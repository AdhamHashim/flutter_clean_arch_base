import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('assets are declared as existing folders, never single files', () {
    final declared = RegExp(r'^    - (assets/\S*)$', multiLine: true)
        .allMatches(File('pubspec.yaml').readAsStringSync())
        .map((match) => match.group(1)!)
        .toList();

    expect(declared, isNotEmpty);
    expect(
      declared.where((path) => !path.endsWith('/')),
      isEmpty,
      reason: 'Declare the folder, for example assets/lottie/.',
    );
    expect(declared.where((path) => !Directory(path).existsSync()), isEmpty);
  });

  test('Arabic and English translation keys stay aligned', () {
    final arabicKeys = _translationPaths('assets/translations/ar.json');
    final englishKeys = _translationPaths('assets/translations/en.json');

    expect(arabicKeys.difference(englishKeys), isEmpty);
    expect(englishKeys.difference(arabicKeys), isEmpty);
  });
}

Set<String> _translationPaths(String path) {
  final value = jsonDecode(File(path).readAsStringSync());
  expect(value, isA<Map<String, dynamic>>());
  final paths = <String>{};

  void visit(Object? node, String prefix) {
    if (node is! Map<String, dynamic>) return;
    for (final entry in node.entries) {
      final key = prefix.isEmpty ? entry.key : '$prefix.${entry.key}';
      paths.add(key);
      visit(entry.value, key);
    }
  }

  visit(value, '');
  return paths;
}
