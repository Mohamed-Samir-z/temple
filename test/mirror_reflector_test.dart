import 'package:flutter_test/flutter_test.dart';
import 'package:temple/core/logic/mirror_reflector.dart';
import 'package:temple/core/models/direction.dart';
import 'package:temple/core/models/mirror_state.dart';

void main() {
  group('MirrorReflector covers all eight combinations', () {
    const slash = {
      Direction.north: Direction.east,
      Direction.east: Direction.north,
      Direction.south: Direction.west,
      Direction.west: Direction.south,
    };
    const backslash = {
      Direction.north: Direction.west,
      Direction.west: Direction.north,
      Direction.south: Direction.east,
      Direction.east: Direction.south,
    };

    for (final entry in slash.entries) {
      test("'/' turns ${entry.key.name} into ${entry.value.name}", () {
        expect(MirrorReflector.reflect(entry.key, MirrorState.slash),
            entry.value);
      });
    }

    for (final entry in backslash.entries) {
      test('backslash turns ${entry.key.name} into ${entry.value.name}', () {
        expect(MirrorReflector.reflect(entry.key, MirrorState.backslash),
            entry.value);
      });
    }

    test('reflecting twice through the same mirror undoes nothing', () {
      // A mirror is not a reflector pair: two bounces on one mirror send the
      // ray back the way it came only for opposite entry directions.
      expect(
        MirrorReflector.reflect(
          MirrorReflector.reflect(Direction.east, MirrorState.slash),
          MirrorState.slash,
        ),
        Direction.east,
      );
    });

    test('the opposite direction always maps to the opposite exit', () {
      for (final mirror in MirrorState.values) {
        final forward = MirrorReflector.reflect(Direction.north, mirror);
        final backward = MirrorReflector.reflect(Direction.south, mirror);
        expect(backward, forward.opposite);
      }
    });

    test('a mirror never sends a ray straight back', () {
      for (final mirror in MirrorState.values) {
        for (final d in Direction.values) {
          expect(MirrorReflector.reflect(d, mirror), isNot(d.opposite));
        }
      }
    });
  });

  group('MirrorState', () {
    test('a tap flips between the two states', () {
      expect(MirrorState.slash.toggled, MirrorState.backslash);
      expect(MirrorState.backslash.toggled, MirrorState.slash);
      expect(MirrorState.slash.toggled.toggled, MirrorState.slash);
    });

    test('parses the two glyphs', () {
      expect(MirrorState.tryParse('/'), MirrorState.slash);
      expect(MirrorState.tryParse(r'\'), MirrorState.backslash);
      expect(MirrorState.tryParse('x'), isNull);
    });

    test('direction indices are stable for the loop guard', () {
      expect(Direction.north.index, 0);
      expect(Direction.east.index, 1);
      expect(Direction.south.index, 2);
      expect(Direction.west.index, 3);
    });
  });
}
