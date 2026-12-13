import 'dart:convert';
import 'dart:io';

import 'package:temple/core/logic/level_validator.dart';
import 'package:temple/core/models/level_data.dart';

/// Prints the optimal taps for every level file, as JSON, for the screenshot
/// tool: {"gen-01": [[2,3]], ...} with row/col pairs to tap in order.
void main() {
  final paths = <String>[
    for (var i = 1; i <= 20; i++)
      'assets/levels/gen/${i.toString().padLeft(2, '0')}.json',
    for (final f in Directory('assets/levels').listSync())
      if (f is File && f.path.endsWith('.json')) f.path,
  ];
  final out = <String, List<List<int>>>{};
  for (final path in paths) {
    final level = LevelData.fromJson(
      jsonDecode(File(path).readAsStringSync()) as Map<String, dynamic>,
    );
    final report = LevelValidator(level).validate();
    final answer = report.shortestSolution;
    if (answer == null) continue;
    final taps = <List<int>>[];
    for (var i = 0; i < answer.length; i++) {
      if (answer[i] != level.initialMirrors[i]) {
        final p = level.rotatables[i];
        taps.add([p.row, p.col]);
      }
    }
    out[level.id] = taps;
  }
  File('/tmp/solutions.json').writeAsStringSync(jsonEncode(out));
  stdout.writeln(jsonEncode(out));
}
