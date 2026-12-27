import 'package:flutter_base/src/config/res/breakpoints.dart';
import 'package:flutter_base/src/config/themes/app_theme.dart';
import 'package:flutter_base/src/core/widgets/dialogs/success_dialog.dart';
import 'package:flutter_base/src/core/widgets/dialogs/visitor_pop_up.dart';
import 'package:flutter_base/src/core/widgets/pickers/custom_dialog.dart';
import 'package:flutter_base/src/core/widgets/responsive/app_screen_scale.dart';
import 'package:flutter_base/src/core/widgets/scaffolds/app_page_shell.dart';
import 'package:flutter_base/src/core/widgets/unauthenticated/show_modal_bottom_sheet.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'device_matrix.dart';

const _key = ValueKey('content');
const _probe = SizedBox(key: _key, height: 40, width: double.infinity);

/// Content each overlay shows, with the widest it may be.
final Map<String, (double, void Function(BuildContext))> _overlays = {
  'custom dialog': (
    AppBreakpoints.dialogMaxWidth,
    (context) => showCustomDialog<void>(context, child: _probe),
  ),
  'alert dialog': (
    AppBreakpoints.dialogMaxWidth,
    (context) => showDialog<void>(
      context: context,
      builder: (_) => const AlertDialog(content: _probe),
    ),
  ),
  'bottom sheet': (
    AppBreakpoints.contentMaxWidth,
    (context) => showAppModalBottomSheet<void>(context: context, child: _probe),
  ),
  'top sheet': (
    AppBreakpoints.contentMaxWidth,
    (context) =>
        showAppTopModalSheet<void>(context: context, children: [_probe]),
  ),
};

Future<BuildContext> _pumpShell(WidgetTester tester, Size size) async {
  useWindow(tester, size);
  await tester.pumpWidget(
    AppScreenScale(
      builder: (_) => MaterialApp(
        theme: AppTheme.light,
        home: const AppPageShell(title: Text('Title'), body: _probe),
      ),
    ),
  );
  await tester.pumpAndSettle();
  return tester.element(find.byKey(_key));
}

void main() {
  for (final device in deviceMatrix.entries) {
    testWidgets('page content is bounded on ${device.key}', (tester) async {
      await _pumpShell(tester, device.value);

      final width = tester.getSize(find.byKey(_key)).width;
      final window = device.value.width;
      expect(
        width,
        window < AppBreakpoints.contentMaxWidth
            ? window
            : AppBreakpoints.contentMaxWidth,
      );
      expect(tester.getCenter(find.byKey(_key)).dx, window / 2);
    });

    for (final overlay in _overlays.entries) {
      testWidgets('${overlay.key} fits ${device.key}', (tester) async {
        final (maxWidth, open) = overlay.value;
        open(await _pumpShell(tester, device.value));
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
        expect(
          tester.getSize(find.byKey(_key).last).width,
          lessThanOrEqualTo(maxWidth),
        );
      });
    }

    testWidgets('built-in dialogs fit ${device.key}', (tester) async {
      final context = await _pumpShell(tester, device.value);
      successDialog(
        context: context,
        title: 'Done',
        desc: 'Saved',
        activeTimer: false,
      );
      await tester.pump(const Duration(seconds: 1));
      expect(tester.takeException(), isNull);
      Navigator.of(context).pop();
      await tester.pump(const Duration(seconds: 1));

      visitorDialog(context, 'Sign in first', onLogin: () {});
      await tester.pump(const Duration(seconds: 1));
      expect(tester.takeException(), isNull);
    });
  }
}
