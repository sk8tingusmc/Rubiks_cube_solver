# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Project Overview

Flutter Android app that solves Rubik's cubes. Users input their cube state via a 2D net editor or camera scanning, then receive step-by-step visual solutions with 3D cube animations. Currently supports 3x3 cubes only.

## Build & Run Commands

```bash
flutter pub get          # Install dependencies
flutter run              # Run in debug mode
flutter run --release    # Run in release mode
flutter test             # Run all tests
flutter analyze          # Run linter
flutter build apk        # Build Android APK
```

**Wireless ADB deployment:**
```bash
adb connect 192.168.1.139:33163
flutter run --release
```

## Architecture

**Clean Architecture with Provider state management:**

```
lib/
├── main.dart                    # App entry, Provider setup
├── app/theme/                   # Dark theme (Material 3)
├── core/
│   ├── constants/cube_colors.dart   # CubeColor & FacePosition enums
│   └── utils/cube_validator.dart    # Validates solvable cube states
├── domain/
│   ├── models/
│   │   ├── cube_model.dart      # Core cube state (Uint8List of 54 bytes)
│   │   ├── move.dart            # Move enum with notation parsing
│   │   └── solution.dart        # Solution with move list + metadata
│   └── algorithms/
│       ├── all_solvers.dart     # SolverFactory + SolverType enum
│       ├── cuber_solver.dart    # Kociemba wrapper (ACTIVE - uses cuber package)
│       ├── beginner_solver.dart # Layer-by-layer (exists but not exposed)
│       └── cfop_solver.dart     # CFOP method (exists but not exposed)
└── presentation/
    ├── providers/
    │   ├── cube_provider.dart   # Main state: cube, solving, playback
    │   └── settings_provider.dart
    ├── screens/                 # home, input, camera_scan, solution, settings
    └── widgets/                 # cube_3d/, cube_net/, camera/, solution/
```

## Key Patterns

**CubeModel:** Stores 54 stickers as `Uint8List` (6 faces × 9 stickers). Face order: U, D, F, B, L, R. Center stickers are locked and cannot be changed by user.

**Solving:** Only Kociemba algorithm is currently exposed via `cuber` package (18-22 moves). BeginnerSolver and CFOPSolver implementations exist but aren't wired up in the UI.

**Move Notation:** Standard cube notation - "R" (clockwise), "R'" (counter-clockwise), "R2" (180°). Parsed via `Move.fromNotation()`.

**State Management:** Two ChangeNotifier providers at app root - CubeProvider (cube state, solving, playback) and SettingsProvider (animation speed, preferences).

## Dependencies

- `cuber: ^0.4.0` - Kociemba two-phase algorithm (the only real Dart cube solver)
- `provider: ^6.1.1` - State management
- `image_picker: ^1.1.2` - Camera capture for color scanning
- `image: ^4.3.0` - Image processing (RGB/HSV color detection)
- `vector_math: ^2.1.4` - 3D cube rendering math
- `shared_preferences: ^2.2.2` - Local persistence

## Validation Rules

- Must have exactly 9 of each color (54 total stickers)
- Center stickers must match expected face color (U=white, D=yellow, F=green, B=blue, L=orange, R=red)
- Cube must be in a solvable state (validated before solving)

## Critical Notes

- Kociemba solver should run in isolate to prevent UI blocking (see RubixCubeSolver.md)
- If 3D rendering fails on device, fall back to 2D view
- App is offline-first - all solving happens locally
- See ALGORITHMS_RESEARCH.md for why only Kociemba is exposed (other algorithms were fake/misleading)
