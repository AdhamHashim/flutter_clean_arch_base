import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

/// Logical window sizes every screen has to survive.
const Map<String, Size> deviceMatrix = {
  'small phone': Size(360, 640),
  'phone': Size(390, 844),
  'large phone': Size(440, 956),
  'iPad split view': Size(320, 1024),
  'small tablet portrait': Size(600, 960),
  'iPad mini portrait': Size(744, 1133),
  'iPad 11 landscape': Size(1194, 834),
  'iPad 13 portrait': Size(1024, 1366),
  'iPad 13 landscape': Size(1366, 1024),
};

void useWindow(WidgetTester tester, Size size) {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = size;
  addTearDown(tester.view.reset);
}
