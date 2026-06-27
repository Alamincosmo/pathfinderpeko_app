import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';

class IsometricMeshOceanPainter extends CustomPainter {
  final Offset cameraOffset; // Absolute position in world grid units
  final double time;         // Animating time value (driven by wave controller)

  // Grid Configuration
  static const int columns = 24; // Width of visible viewport grid
  static const int rows = 24;    // Height of visible viewport grid
  static const double tileSize = 60.0; // Size of a grid cell in world units
  static const double tileHeightHalf = tileSize * 0.25;
  static const double tileWidthHalf = tileSize * 0.5;

  // Pre-allocated typed arrays to prevent GC thrashing
  static final Float32List _positions = Float32List((columns + 1) * (rows + 1) * 2);
  static final Int32List _colors = Int32List((columns + 1) * (rows + 1));
  static final Uint16List _indices = _initializeIndices();

  IsometricMeshOceanPainter({
    required this.cameraOffset,
    required this.time,
  });

  // Precompute triangle indices once
  static Uint16List _initializeIndices() {
    final List<int> indicesList = [];
    for (int r = 0; r < rows; r++) {
      for (int c = 0; c < columns; c++) {
        final int tl = r * (columns + 1) + c;
        final int tr = tl + 1;
        final int bl = (r + 1) * (columns + 1) + c;
        final int br = bl + 1;

        // Triangle 1 (TL -> TR -> BL)
        indicesList.addAll([tl, tr, bl]);
        // Triangle 2 (TR -> BR -> BL)
        indicesList.addAll([tr, br, bl]);
      }
    }
    return Uint16List.fromList(indicesList);
  }

  // Wave mathematical function: periodic over t ∈ [0, 2*pi]
  double _getWaveHeight(double x, double y, double t) {
    // Superposition of three directional waves
    final w1 = math.sin(x * 0.05 + t) * 6.0;
    final w2 = math.cos(y * 0.06 - t * 2.0) * 4.0;
    final w3 = math.sin((x + y) * 0.04 + t) * 3.0;
    return w1 + w2 + w3;
  }

  // Shading color calculation based on height
  int _getWaveColor(double height) {
    // Deep blue: #0F3959 (0xFF0F3959)
    // Shallow blue/crests: #1CB0F6 (0xFF1CB0F6)
    // Map wave heights [-13, 13] to [0.0, 1.0]
    final double norm = ((height + 13.0) / 26.0).clamp(0.0, 1.0);
    
    // Linearly interpolate color channels
    final int r = (15 + (13 * norm)).toInt();    // 0x0F (15) to 0x1C (28)
    final int g = (57 + (119 * norm)).toInt();   // 0x39 (57) to 0xB0 (176)
    final int b = (89 + (157 * norm)).toInt();   // 0x59 (89) to 0xF6 (246)
    
    // Return 32-bit ARGB integer (0xFF000000 | R << 16 | G << 8 | B)
    return 0xFF000000 | (r << 16) | (g << 8) | b;
  }

  @override
  void paint(Canvas canvas, Size size) {
    final double centerX = size.width / 2;
    // Align ocean centerY slightly lower (e.g. 70% of screen height) to cover the bottom half
    final double centerY = size.height * 0.70;

    final int camI = cameraOffset.dx.floor();
    final int camJ = cameraOffset.dy.floor();
    final double fx = cameraOffset.dx - camI;
    final double fy = cameraOffset.dy - camJ;

    // Calculate grid vertices in screen space
    int vertexIndex = 0;
    for (int r = 0; r <= rows; r++) {
      for (int c = 0; c <= columns; c++) {
        // Shift grid coordinates relative to camera offset
        final double u = c - (columns / 2);
        final double v = r - (rows / 2);

        // Absolute world coordinates for coherent wave generation
        final double worldX = (camI + u) * tileSize;
        final double worldY = (camJ + v) * tileSize;

        final double height = _getWaveHeight(worldX, worldY, time);

        // Project relative offset into screen coordinates
        final double relX = u - fx;
        final double relY = v - fy;

        final double sx = centerX + (relX - relY) * tileWidthHalf;
        final double sy = centerY + (relX + relY) * tileHeightHalf - height;

        _positions[vertexIndex * 2] = sx;
        _positions[vertexIndex * 2 + 1] = sy;
        _colors[vertexIndex] = _getWaveColor(height);

        vertexIndex++;
      }
    }

    // Build fast raw vertices object
    final ui.Vertices vertices = ui.Vertices.raw(
      ui.VertexMode.triangles,
      _positions,
      colors: _colors,
      indices: _indices,
    );

    final Paint paint = Paint()..style = PaintingStyle.fill;
    canvas.drawVertices(vertices, BlendMode.srcOver, paint);
  }

  @override
  bool shouldRepaint(covariant IsometricMeshOceanPainter oldDelegate) {
    return oldDelegate.cameraOffset != cameraOffset || oldDelegate.time != time;
  }
}
