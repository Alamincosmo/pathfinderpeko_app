# Performant Top-Down Isometric 2D Ocean Rendering in Flutter

## 1. Analysis of Existing Code

The current codebase contains two relevant files:
- **`lib/screens/widgets/ocean_waves_painter.dart`**:
  - Implements `OceanWavesPainter` (a `CustomPainter`) that draws a 2D side-view water layer.
  - It uses three layered `Path` structures (deep, mid, shallow) defined by a combination of two sine waves:
    $$y = \text{heightOffset} + A_1 \sin(f_1 x + s_1 t + \phi_1) + A_2 \sin(f_2 x - s_2 t + \phi_2)$$
  - It uses `LinearGradient` shaders for depth shading.
  - This is designed for a flat, horizontal side-scrolling profile (like a 2D platformer water line) and is completely incompatible with a top-down isometric game view.
- **`lib/screens/ocean_race_screen.dart`**:
  - Sets up a full screen with a parallax background (sunset gradient, island image) and overlays the `OceanWavesPainter` on top.
  - Ships are placed as independent `Positioned` widgets that bob up and down via an `AnimationController` driving rotation and translation.
  - While it creates a basic 2D depth effect, it does not support camera movement, tiling, or isometric projection.

To build a **Boom Beach-style infinitely scrolling top-down isometric 2D ocean**, we must construct a system that projects a flat plane into isometric space and allows infinite scrolling with 60fps performance on low-end devices.

---

## 2. Proposed Architecture & Performance Comparison

We analyze two main approaches for rendering the isometric ocean:

### Approach A: Canvas-Transformed Seamless Repeating Tile (Highest Performance)
* **Concept**: Load a small, seamless 2D water texture (e.g., $128 \times 128$ or $256 \times 256$ pixels). Create an `ImageShader` with `TileMode.repeated`. Apply an isometric transformation matrix to the canvas, then draw a single fullscreen rectangle.
* **Pros**:
  - Extremely fast. The GPU handles the tiling and isometric projection in a single draw call.
  - Low CPU usage; no vertices need to be calculated on the CPU.
  - Easy to animate by applying a translation matrix to the shader.
* **Cons**:
  - Flat appearance. The waves cannot have independent vertical height ($z$-axis displacement) or dynamic shadow shading.
  - Difficult to integrate dynamic shorelines or custom wave crests directly in the paint pass (requires masking or multiple layers).

### Approach B: Custom Canvas Perturbed Mesh Grid (Highest Fidelity)
* **Concept**: Model the ocean as a grid of vertices in 3D world space. Use a superposition of sine waves to compute the height ($z$) of each vertex over time. Project these vertices into 2D isometric coordinates and render them as a single connected mesh using `canvas.drawVertices`.
* **Pros**:
  - True 3D-like volumetric waves with vertices bobbing up and down.
  - Dynamic shading (vertex colors can be interpolated based on wave height, e.g., lighter colors at peaks and darker colors in troughs).
  - Can easily implement shorelines by fading the height/color of vertices near land.
* **Cons**:
  - Higher CPU overhead due to vertex calculation.
  - Can cause GC (garbage collection) stuttering if lists are allocated every frame.
  *Optimization*: We can completely eliminate GC stuttering by using **pre-allocated typed arrays** (`Float32List`, `Int32List`, `Uint16List`) and `Vertices.raw()`.

---

## 3. Mathematical Formulation

### A. Isometric Projection Mapping
Let $(x, y, z)$ be a point in world space, where $x, y$ are the horizontal coordinates on the grid, and $z$ is the wave displacement (height).
For a standard 2:1 isometric projection:
* The tile width on screen is $W$, and the tile height is $H = W/2$.
* The projection mapping to screen coordinates $(sx, sy)$ is defined by:
  $$sx = (x - y) \cdot \frac{W}{2}$$
  $$sy = (x + y) \cdot \frac{H}{2} - z = (x + y) \cdot \frac{W}{4} - z$$

### B. Inverse Mapping (Screen-to-World)
To map a screen pixel $(sx, sy)$ back to flat world coordinates $(x, y, 0)$ for culling and camera tracking:
$$x - y = \frac{2 \cdot sx}{W}$$
$$x + y = \frac{4 \cdot sy}{W}$$
Solving for $x$ and $y$:
$$x = \frac{2 \cdot sy + sx}{W}$$
$$y = \frac{2 \cdot sy - sx}{W}$$

### C. Wave Height Displacement (Perturbation)
The height $z$ at grid position $(x, y)$ and time $t$ can be calculated using a sum of directional sine/cosine waves:
$$z(x, y, t) = \sum_{i=1}^{K} A_i \cos(\vec{k}_i \cdot (x, y) - \omega_i t + \phi_i)$$
To balance realism and performance, a sum of three waves is recommended:
$$z(x, y, t) = A_1 \sin(f_1 x + s_1 t) + A_2 \cos(f_2 y + s_2 t) + A_3 \sin(f_3 (x + y) - s_3 t)$$
Where:
- $A_n$ is the amplitude of wave $n$.
- $f_n$ is the spatial frequency.
- $s_n$ is the speed of wave movement.

### D. Infinite Scrolling and Culling
To implement infinite scrolling, the camera tracking position $(c_x, c_y)$ is floating.
1. Determine the camera's integer grid cell:
   $$i_{cam} = \lfloor c_x \rfloor, \quad j_{cam} = \lfloor c_y \rfloor$$
2. Calculate the fractional offset:
   $$f_x = c_x - i_{cam}, \quad f_y = c_y - j_{cam}$$
3. Render a local grid of size $[-C, C] \times [-R, R]$ centered at $(i_{cam}, j_{cam})$:
   - For a grid coordinate index $(u, v) \in [-C, C] \times [-R, R]$, the absolute world position is:
     $$x = i_{cam} + u, \quad y = j_{cam} + v$$
   - The wave height $z$ is evaluated using absolute world coordinates:
     $$z = z(x, y, t)$$
   - The relative screen coordinates $(sx, sy)$ relative to the camera origin are:
     $$sx = ((u - f_x) - (v - f_y)) \cdot \frac{W}{2}$$
     $$sy = ((u - f_x) + (v - f_y)) \cdot \frac{W}{4} - z$$
This guarantees that wave animations are continuous, camera movements are smooth down to sub-pixels, and only visible tiles are calculated and rendered.

---

## 4. Code Recommendations & Implementations

### Recommendation 1: Canvas-Transformed Seamless Tile (Approach A)
This is the recommended approach for the lowest-end devices where CPU performance is highly constrained.

```dart
import 'dart:math' as math;
import 'dart:ui' as ui;
import 'package:flutter/material.dart';

class IsometricSeamlessOceanPainter extends CustomPainter {
  final ui.Image tileImage;
  final Offset cameraOffset;
  final double time;

  IsometricSeamlessOceanPainter({
    required this.tileImage,
    required this.cameraOffset,
    required this.time,
  });

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();

    // 1. Center the origin
    canvas.translate(size.width / 2, size.height / 2);

    // 2. Apply Isometric Projection Transformation Matrix
    // 2:1 projection is achieved by scaling vertically by 0.5 and rotating by 45 degrees
    canvas.scale(1.0, 0.5);
    canvas.rotate(math.pi / 4);

    // 3. Compute repeating translation for infinite scrolling
    // Scroll texture offset based on cameraOffset and animated time wave offset
    final double waveSpeed = 20.0;
    final double tx = -(cameraOffset.dx + time * waveSpeed) % tileImage.width;
    final double ty = -(cameraOffset.dy + time * waveSpeed) % tileImage.height;

    final Matrix4 matrix = Matrix4.translationValues(tx, ty, 0);

    final paint = Paint()
      ..shader = ImageShader(
        tileImage,
        TileMode.repeated,
        TileMode.repeated,
        matrix.storage,
      )
      ..filterQuality = FilterQuality.low; // Low quality is faster and sufficient for repeating waves

    // 4. Draw a large bounding box covering the projected viewport
    // Calculate a size large enough to cover the screen under 45 deg rotation and 50% scale
    final double extent = math.max(size.width, size.height) * 2.0;
    canvas.drawRect(
      Rect.fromCenter(center: Offset.zero, width: extent, height: extent),
      paint,
    );

    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant IsometricSeamlessOceanPainter oldDelegate) {
    return oldDelegate.cameraOffset != cameraOffset || oldDelegate.time != time;
  }
}
```

---

### Recommendation 2: Zero-GC Perturbed Mesh Grid (Approach B)
This approach delivers high-quality volumetric waves and custom shading, optimized for smooth performance without GC hitches.

```dart
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';

class IsometricMeshOceanPainter extends CustomPainter {
  final Offset cameraOffset; // Absolute position in world grid units
  final double time;         // Animating time value

  // Grid Configuration
  static const int columns = 24; // Width of visible viewport grid
  static const int rows = 24;    // Height of visible viewport grid
  static const double tileSize = 40.0; // Size of a grid cell in world units
  static const double tileHeightHalf = tileSize * 0.25;
  static const double tileWidthHalf = tileSize * 0.5;

  // Pre-allocated typed arrays to prevent GC thrashing
  final Float32List _positions = Float32List((columns + 1) * (rows + 1) * 2);
  final Int32List _colors = Int32List((columns + 1) * (rows + 1));
  late final Uint16List _indices;

  IsometricMeshOceanPainter({
    required this.cameraOffset,
    required this.time,
  }) {
    _initializeIndices();
  }

  // Precompute triangle indices once
  void _initializeIndices() {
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
    _indices = Uint16List.fromList(indicesList);
  }

  // Wave mathematical function
  double _getWaveHeight(double x, double y, double t) {
    // Superposition of three waves
    final w1 = math.sin(x * 0.08 + t * 1.5) * 8.0;
    final w2 = math.cos(y * 0.10 - t * 2.0) * 6.0;
    final w3 = math.sin((x + y) * 0.05 + t * 1.0) * 4.0;
    return w1 + w2 + w3;
  }

  // Shading color calculation based on height
  int _getWaveColor(double height) {
    // Deep blue: #0F3959 (0xFF0F3959)
    // Shallow blue/crests: #1CB0F6 (0xFF1CB0F6)
    // Map wave heights [-18, 18] to [0.0, 1.0]
    final double norm = ((height + 18.0) / 36.0).clamp(0.0, 1.0);
    
    // Linearly interpolate color channels
    final int r = (15 + (12 * norm)).toInt();    // 0x0F to 0x1C (15 to 28)
    final int g = (57 + (119 * norm)).toInt();   // 0x39 to 0xB0 (57 to 176)
    final int b = (89 + (157 * norm)).toInt();   // 0x59 to 0xF6 (89 to 246)
    
    // Return 32-bit ARGB integer (0xFF000000 | R << 16 | G << 8 | B)
    return 0xFF000000 | (r << 16) | (g << 8) | b;
  }

  @override
  void paint(Canvas canvas, Size size) {
    final double centerX = size.width / 2;
    final double centerY = size.height / 2;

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
      VertexMode.triangles,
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
```

---

## 5. Performance Optimizations & Low-End Devices

To achieve 60fps on low-end devices:
1. **Reduce Grid Dimensions**: In Approach B, lower the grid resolution (e.g., $18 \times 18$ vertices instead of $24 \times 24$). The fewer vertices calculated on the CPU, the faster the render.
2. **Compile-Time Shader Precomputations**: Avoid dynamic memory allocations (`new`, lists, map lookups) inside the `paint()` method loop. Ensure that coordinates and indices arrays are allocated once and updated in-place.
3. **Use Float32List and Int32List**: `Vertices.raw` is highly optimized because the graphics pipeline directly reads the underlying memory buffer, avoiding translation overhead.
4. **Use RepaintBoundary**: Wrap the ocean widget in a `RepaintBoundary` to prevent unnecessary repainting of static background overlays (sunset gradients, HUDs, buttons) when waves animate.
