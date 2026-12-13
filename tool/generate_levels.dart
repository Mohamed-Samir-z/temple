import 'dart:convert';
import 'dart:io';

import 'package:temple/core/logic/level_generator.dart';

/// Builds the twenty-level campaign offline and writes it to assets/levels/gen.
///
/// Nothing here runs inside the game: the app only ever reads the JSON files
/// this script produced, so every shipped level is a board that already passed
/// the validator.
///
///   dart run tool/generate_levels.dart
void main() {
  const generator = LevelGenerator();
  final outDir = Directory('assets/levels/gen');
  if (outDir.existsSync()) {
    for (final file in outDir.listSync()) {
      if (file is File && file.path.endsWith('.json')) file.deleteSync();
    }
  }
  outDir.createSync(recursive: true);

  final report = <List<String>>[];
  var failures = 0;

  for (final spec in campaignCurve) {
    final (titleAr, titleEn) = campaignTitles[spec.index - 1];
    final generated = generator.generate(
      spec,
      seed: seedForLevel(spec.index),
      id: 'gen-${spec.index.toString().padLeft(2, '0')}',
      titleAr: titleAr,
      titleEn: titleEn,
    );

    if (generated == null) {
      stderr.writeln('level ${spec.index}: no board matched the spec');
      failures++;
      continue;
    }

    final name = '${spec.index.toString().padLeft(2, '0')}.json';
    File('${outDir.path}/$name').writeAsStringSync(
      '${const JsonEncoder.withIndent('  ').convert(generated.json)}\n',
    );

    report.add([
      '${spec.index}'.padLeft(2),
      titleEn,
      '${generated.taps}',
      '${spec.mirrorCount}',
      '${spec.blockCount}',
      '${spec.laws}',
      '${generated.difficulty}',
      '${generated.seed}',
    ]);
  }

  stdout.writeln('level  name           taps mirrors stones laws score seed');
  for (final row in report) {
    stdout.writeln(row.join('\t'));
  }
  stdout.writeln('\n${report.length} levels written to ${outDir.path}');
  if (failures > 0) {
    stderr.writeln('$failures specs failed');
    exitCode = 1;
  }
}
