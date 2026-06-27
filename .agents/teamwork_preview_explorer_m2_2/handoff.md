# Handoff Report — Explorer 2

## 1. Observation
We investigated the following files in the project workspace:
- **`lib/screens/widgets/ocean_waves_painter.dart`**:
  - Implements a flat 2D side-view double-sine wave rendering on canvas.
  - Verbatim wave height drawing loop:
    ```dart
    77:     for (double x = 0; x <= size.width; x += 4) { // Step size 4 for performance vs smoothness
    78:       double normalizedX = x / size.width;
    79:       
    80:       // wave 1
    81:       double y1 = sin((normalizedX * frequency1 * 2 * pi) + (time * speedMulti * 2 * pi) + phase) * amplitude1;
    82:       // wave 2
    83:       double y2 = sin((normalizedX * frequency2 * 2 * pi) - (time * speedMulti * 3 * pi) + phase) * amplitude2;
    84:       
    85:       _path.lineTo(x, heightOffset + y1 + y2);
    86:     }
    ```
- **`lib/screens/ocean_race_screen.dart`**:
  - Integrates the 2D `OceanWavesPainter` under a stack of floating ship widgets positioned using absolute horizontal/vertical screen percentages:
    ```dart
    320:           // We use index to distribute them vertically between 45% and 75% of screen height
    321:           final baseTop = size.height * 0.45 + ((index % 3) * size.height * 0.1);
    ...
    329:           final leftPos = size.width * 0.1 + (normalizedXP * size.width * 0.6);
    ```

## 2. Logic Chain
1. The current ocean rendering is entirely 2D side-view and does not project into an isometric grid (Observation 1).
2. The ships are positioned in 2D space relative to screen size (Observation 2).
3. To achieve a Boom Beach-style top-down isometric 2D ocean with infinite scrolling, we need to map Cartesian coordinates to isometric coordinates using 2:1 projection formulas:
   $$sx = (x - y) \cdot \frac{W}{2}, \quad sy = (x + y) \cdot \frac{H}{2} - z$$
4. Low-end device performance requires either:
   - **Approach A (Seamless Tile)**: Minimizing paint calculations by transforming the canvas matrix to 2:1 isometric coordinates (`scale(1.0, 0.5)` and `rotate(pi/4)`) and filling the viewport using an `ImageShader` with `TileMode.repeated` in a single GPU draw call.
   - **Approach B (Mesh Grid)**: Drawing a dynamic grid of wave vertices. Doing this with standard lists of `Offset` objects causes garbage collection stutters. Hence, the implementation must use `Vertices.raw()` with pre-allocated typed arrays (`Float32List`, `Int32List`, `Uint16List`) to avoid CPU allocations and achieve zero-GC overhead.

## 3. Caveats
- The seamless tile approach (Approach A) assumes the project has access to a small repeating tile image. The image must be loaded into memory and passed to the painter.
- The physics/bobbing of the ships will need to be aligned with the same wave mathematical formulas to prevent ships from looking like they are hovering above the waves.

## 4. Conclusion
We recommend implementing a new painter widget (either `IsometricSeamlessOceanPainter` or `IsometricMeshOceanPainter`) using the mathematical formulations and pre-allocated structures detailed in `analysis.md`. This will deliver 60fps on low-end devices while supporting infinite scrolling and top-down isometric perspectives.

## 5. Verification Method
1. Inspect `analysis.md` (located at `g:\Desktop\pathfinderApp\.agents\teamwork_preview_explorer_m2_2\analysis.md`) to verify the mathematical formulations for coordinate mapping and culling.
2. Confirm the project compiles and existing unit tests pass:
   - Command: `flutter test`
3. If implementing, measure the frame rendering time on target devices using the Flutter Performance tool, targeting a paint time of under 8ms per frame.
