## 2026-06-23T18:29:31+06:00
You are the Worker.
Your working directory is: g:\Desktop\pathfinderApp\.agents\teamwork_preview_worker_m2

Your task is to implement Milestone 2: Performant Isometric Ocean CustomPainter.
Follow the recommendations in g:\Desktop\pathfinderApp\.agents\teamwork_preview_explorer_m2_2\analysis.md (Approach B: Zero-GC Perturbed Mesh Grid).
1. Create a new file lib/screens/widgets/isometric_ocean_painter.dart.
2. Implement IsometricMeshOceanPainter using Vertices.raw() with pre-allocated Float32List, Int32List, and Uint16List to prevent GC stuttering. The grid should be optimized (e.g., 20x20 or 24x24 resolution).
3. Connect the vertices in world coordinates to directional sine waves driven by the 'time' parameter to generate animated wave perturbation, and project them to 2:1 isometric space (screen coordinates). Color the vertices dynamically based on wave height (interpolating between deep blue/ocean colors and shallow/crest blue colors).
4. Update lib/screens/ocean_race_screen.dart to import and use the new IsometricMeshOceanPainter inside the CustomPaint widget (pass cameraOffset of Offset(0, 0) or offset matching scroll, and time).
5. Compile and test the app using 'flutter test' to verify there are no errors.
6. Write your handoff.md in your working directory summarizing what was changed and the test/compilation results.

MANDATORY INTEGRITY WARNING:
> DO NOT CHEAT. All implementations must be genuine. DO NOT
> hardcode test results, create dummy/facade implementations, or
> circumvent the intended task. A Forensic Auditor will independently
> verify your work. Integrity violations WILL be detected and your
> work WILL be rejected.
