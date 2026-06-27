import 'dart:math';
import 'package:flutter/material.dart';

class OceanWavesPainter extends CustomPainter {
  final double time; // 0.0 to 1.0 driving the animation

  OceanWavesPainter(this.time);

  // Use pre-allocated paint objects to avoid garbage collection hitches
  final Paint _deepWaterPaint = Paint()..style = PaintingStyle.fill;
  final Paint _midWaterPaint = Paint()..style = PaintingStyle.fill;
  final Paint _shallowWaterPaint = Paint()..style = PaintingStyle.fill;

  final Path _path = Path();

  @override
  void paint(Canvas canvas, Size size) {
    // Add realistic gradients to the waves
    _deepWaterPaint.shader = const LinearGradient(
      begin: Alignment.topCenter, end: Alignment.bottomCenter,
      colors: [Color(0xFF0F3959), Color(0xFF061B2E)],
    ).createShader(Rect.fromLTWH(0, size.height * 0.4, size.width, size.height * 0.6));

    _midWaterPaint.shader = const LinearGradient(
      begin: Alignment.topCenter, end: Alignment.bottomCenter,
      colors: [Color(0xCC145480), Color(0xCC0F3959)], // 0xCC = 80% opacity
    ).createShader(Rect.fromLTWH(0, size.height * 0.45, size.width, size.height * 0.55));

    _shallowWaterPaint.shader = const LinearGradient(
      begin: Alignment.topCenter, end: Alignment.bottomCenter,
      colors: [Color(0x991CB0F6), Color(0x99145480)], // 0x99 = 60% opacity
    ).createShader(Rect.fromLTWH(0, size.height * 0.55, size.width, size.height * 0.45));
    // We draw 3 layers of waves for a parallax/depth effect
    
    // Layer 1: Deep water (slowest, back)
    _drawWave(canvas, size, _deepWaterPaint, 
      heightOffset: size.height * 0.40, 
      amplitude1: 15, amplitude2: 6, 
      frequency1: 2, frequency2: 3, 
      speedMulti: 1.0, 
      phase: 0
    );

    // Layer 2: Mid water
    _drawWave(canvas, size, _midWaterPaint, 
      heightOffset: size.height * 0.45, 
      amplitude1: 18, amplitude2: 8, 
      frequency1: 2.5, frequency2: 4, 
      speedMulti: 1.5, 
      phase: pi / 4
    );

    // Layer 3: Shallow water (fastest, front)
    _drawWave(canvas, size, _shallowWaterPaint, 
      heightOffset: size.height * 0.55, 
      amplitude1: 25, amplitude2: 15, 
      frequency1: 1.5, frequency2: 3.5, 
      speedMulti: 2.0, 
      phase: pi / 2
    );
  }

  void _drawWave(Canvas canvas, Size size, Paint paint, {
    required double heightOffset,
    required double amplitude1,
    required double amplitude2,
    required double frequency1,
    required double frequency2,
    required double speedMulti,
    required double phase,
  }) {
    _path.reset();
    _path.moveTo(0, size.height);
    _path.lineTo(0, heightOffset);

    // Create realistic double sine wave
    for (double x = 0; x <= size.width; x += 4) { // Step size 4 for performance vs smoothness
      double normalizedX = x / size.width;
      
      // wave 1
      double y1 = sin((normalizedX * frequency1 * 2 * pi) + (time * speedMulti * 2 * pi) + phase) * amplitude1;
      // wave 2
      double y2 = sin((normalizedX * frequency2 * 2 * pi) - (time * speedMulti * 3 * pi) + phase) * amplitude2;
      
      _path.lineTo(x, heightOffset + y1 + y2);
    }

    _path.lineTo(size.width, size.height);
    _path.close();
    canvas.drawPath(_path, paint);
  }

  @override
  bool shouldRepaint(covariant OceanWavesPainter oldDelegate) {
    return oldDelegate.time != time;
  }
}
