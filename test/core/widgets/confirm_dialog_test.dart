import 'dart:async';

import 'package:flutter_base/src/core/widgets/buttons/app_button.dart';
import 'package:flutter_base/src/core/widgets/dialogs/confirm_dialog.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'localized_widget_harness.dart';

void main() {
  setUpAll(ensureLocalizedTests);

  testWidgets('loads until the request ends and closes only on success', (
    tester,
  ) async {
    var request = Completer<bool>();
    var calls = 0;
    bool? result;
    await pumpLocalized(
      tester,
      Builder(
        builder: (context) => TextButton(
          onPressed: () async => result = await showConfirmDialog(
            context,
            title: 'Delete?',
            onConfirm: () {
              calls++;
              return request.future;
            },
          ),
          child: const Text('open'),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(AppButton).first);
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.byType(CircularProgressIndicator), findsOneWidget);

    await tester.tap(find.byType(AppButton).first);
    await tester.tap(find.byType(AppButton).last);
    await tester.binding.handlePopRoute();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('Delete?'), findsOneWidget);
    expect(calls, 1);

    request.complete(false); // the request failed
    await tester.pumpAndSettle();
    expect(find.text('Delete?'), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsNothing);

    request = Completer<bool>()..complete(true);
    await tester.tap(find.byType(AppButton).first);
    await tester.pumpAndSettle();
    expect(find.text('Delete?'), findsNothing);
    expect(result, isTrue);
  });
}
