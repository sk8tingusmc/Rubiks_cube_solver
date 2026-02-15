# Rubix Cube Solver

## Project Overview
This is a **Flutter application** designed to solve Rubik's Cubes. It uses the device's camera to capture the cube's state (or allows manual input) and provides step-by-step solution instructions.

### Core Technologies
- **Framework:** Flutter (Dart)
- **State Management:** `provider`
- **Solver Algorithm:** `cuber` package (Kociemba's Two-Phase Algorithm)
- **Camera/Vision:** `image_picker`, `image` (processing)
- **Architecture:** Clean Architecture (Data, Domain, Presentation)

## Key Features
1.  **Cube Solving:**
    -   **Kociemba Algorithm:** The primary, efficient solver (via `cuber_solver.dart`).
    -   **Beginner's Method:** Implemented but currently not the primary default (layer-by-layer approach in `beginner_solver.dart`).
    -   *Note: See `ALGORITHMS_RESEARCH.md` for detailed analysis on why Kociemba is the standard.*
2.  **Input Methods:**
    -   Manual color selection.
    -   Camera-based scanning (WIP/Feature).
3.  **Visualization:** 3D representation of the cube and move animations.

## Architecture Structure
The project follows a standard Clean Architecture separation:

-   **`lib/data/`**: Repositories and data services.
-   **`lib/domain/`**: Business logic, including the core solver algorithms.
    -   `algorithms/`: Contains the solver implementations (`cuber_solver.dart`, `beginner_solver.dart`, etc.).
-   **`lib/presentation/`**: UI components.
    -   `providers/`: State management logic (`CubeProvider`, `SettingsProvider`).
    -   `screens/`: Application screens (`HomeScreen`, etc.).
    -   `widgets/`: Reusable UI elements.

## Development

### Prerequisites
-   Flutter SDK installed.
-   Dart SDK installed.

### Build & Run
```bash
# Get dependencies
flutter pub get

# Run the app (select device)
flutter run

# Run tests
flutter test
```

### Key Files & Directories
-   **`lib/main.dart`**: Application entry point. Sets up Providers and Theme.
-   **`ALGORITHMS_RESEARCH.md`**: **CRITICAL**. details the research behind chosen algorithms and the limitations of the current Dart ecosystem regarding cube solvers. Read this before attempting to add new algorithms.
-   **`lib/domain/algorithms/`**: The heart of the solving logic.
    -   `cuber_solver.dart`: wrapper for the `cuber` package.
    -   `all_solvers.dart`: Factory/Switch for selecting solvers.

## Current Status & Context
-   The project heavily relies on the `cuber` package because it's the only production-ready solver in the Dart ecosystem.
-   "Beginner Friendly" algorithms were investigated, and a true Layer-by-Layer implementation exists (`beginner_solver.dart`) but Kociemba remains the default for efficiency.
-   Recent work involved cleaning up fake/duplicate solver wrappers.
