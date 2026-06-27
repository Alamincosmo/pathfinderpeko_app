import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pathfinder/screens/widgets/isometric_ocean_painter.dart';

void main() {
  group('IsometricMeshOceanPainter tests', () {
    test('shouldRepaint returns true when properties change', () {
      final painter1 = IsometricMeshOceanPainter(
        cameraOffset: const Offset(0, 0),
        time: 0.0,
      );
      final painter2 = IsometricMeshOceanPainter(
        cameraOffset: const Offset(1, 0),
        time: 0.0,
      );
      final painter3 = IsometricMeshOceanPainter(
        cameraOffset: const Offset(0, 0),
        time: 0.1,
      );
      final painter4 = IsometricMeshOceanPainter(
        cameraOffset: const Offset(0, 0),
        time: 0.0,
      );

      expect(painter1.shouldRepaint(painter2), isTrue, reason: 'cameraOffset changed');
      expect(painter1.shouldRepaint(painter3), isTrue, reason: 'time changed');
      expect(painter1.shouldRepaint(painter4), isFalse, reason: 'no properties changed');
    });

    testWidgets('paints vertices onto canvas without errors', (WidgetTester tester) async {
      final painter = IsometricMeshOceanPainter(
        cameraOffset: const Offset(5, 5),
        time: 1.23,
      );

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: CustomPaint(
              key: const Key('isometric_ocean_paint'),
              size: const Size(400, 800),
              painter: painter,
            ),
          ),
        ),
      );

      // Verify the widget tree compiled and rendered
      expect(find.byKey(const Key('isometric_ocean_paint')), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });
}
