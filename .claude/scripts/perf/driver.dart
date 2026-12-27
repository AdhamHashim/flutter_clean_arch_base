// Host side of a performance run: turns the timeline into build/perf.json.
import 'dart:convert';
import 'dart:io';

import 'package:flutter_driver/flutter_driver.dart' as driver;
import 'package:integration_test/integration_test_driver.dart';

Future<void> main() {
  return integrationDriver(
    responseDataCallback: (data) async {
      if (data == null) return;
      final summary = driver.TimelineSummary.summarize(
        driver.Timeline.fromJson(data['screen'] as Map<String, dynamic>),
      ).summaryJson;
      final frames = summary['frame_count'] as int;
      final missed =
          (summary['missed_frame_build_budget_count'] as int) +
          (summary['missed_frame_rasterizer_budget_count'] as int);
      await File('build/perf.json').writeAsString(
        jsonEncode({
          'average_frame_build_time_millis':
              summary['average_frame_build_time_millis'],
          'worst_frame_build_time_millis':
              summary['worst_frame_build_time_millis'],
          'average_frame_rasterizer_time_millis':
              summary['average_frame_rasterizer_time_millis'],
          'worst_frame_rasterizer_time_millis':
              summary['worst_frame_rasterizer_time_millis'],
          'missed_frame_percent': frames == 0 ? 100 : missed * 100 / frames,
          'memory_growth_mb': data['memory_growth_mb'],
        }),
      );
    },
  );
}
