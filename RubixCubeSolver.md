# Rubix Cube Solver - Architecture Document

## What We're Building

A Flutter Android app that allows users to input their physical Rubik's cube state via an intuitive interface, then receive step-by-step visual guidance to solve the cube. The app features a 3D interactive cube visualization, supports multiple cube sizes (2x2 through 7x7), and includes monetization placeholders for future commercialization.

## Goals

- **Primary:** Provide an intuitive, visually appealing Rubik's cube solver for Android
- **UX Excellence:** 2D net input for easy color assignment + 3D visualization for solution playback
- **Performance:** Smooth 60fps animations on mid-range Android devices
- **Offline-First:** All solving happens locally - no internet required
- **Extensible:** Support multiple cube sizes with pluggable solving algorithms
- **Monetization-Ready:** Placeholders for ads, premium features, and themes

## Non-Goals

- iOS support (Android-only for initial release)
- Camera-based cube scanning (future feature)
- Online multiplayer/leaderboards
- AR cube projection (future feature)
- Web or desktop versions
- **4x4+ cubes in v1** (complex input UX, solver complexity - defer to v2)

## Critical Implementation Notes (from advisor review)

1. **Isolate for Solver** - Kociemba MUST run in `Isolate.run()` to prevent UI blocking
2. **3x3 Only for v1** - Larger cubes deferred due to solver complexity and tedious input
3. **2D Fallback** - If flutter_gl fails on device, fall back to 2D cube view
4. **Real-time Validation** - Highlight invalid stickers as user inputs colors
5. **Efficient State** - Use `Uint8List` for cube state (not nested Lists)

## Primary User Flows

### Flow 1: Input Cube State
```
Home Screen → Select Cube Size → 2D Net Input Screen
                                      ↓
                              Tap cubie → Select color from palette
                                      ↓
                              Fill all 54 faces (3x3)
                                      ↓
                              "Solve" button → Validate cube
                                      ↓
                              (Valid) → Solution Screen
                              (Invalid) → Error message + highlight issues
```

### Flow 2: Watch Solution
```
Solution Screen → 3D Cube View + Controls
                      ↓
              Auto-play OR Step-by-step mode
                      ↓
              Each step shows:
              - 3D animation of move
              - Notation (e.g., "R U R'")
              - Plain English ("Rotate right face clockwise")
                      ↓
              Progress bar + step counter
                      ↓
              "Done!" → Option to reset or share
```

### Flow 3: Settings/Monetization
```
Settings Screen → Theme selection (free/premium)
                → Cube size selection
                → Animation speed
                → [Premium] Remove ads
                → [Premium] Unlock 4x4+
```

## Tech Stack

| Component | Choice | Rationale |
|-----------|--------|-----------|
| Framework | Flutter 3.x | Cross-platform, excellent animation support, matches maestro style |
| 3D Rendering | `flutter_gl` + custom shaders | Full control over cube geometry, better performance than three_dart |
| State Management | Provider | Matches maestro pattern, simpler than Riverpod for this scope |
| Solving Algorithm | Kociemba (local Dart port) | Optimal solutions in <1 second, works offline |
| Local Storage | SharedPreferences | Cube presets, settings, theme preferences |
| Ads (placeholder) | google_mobile_ads | Industry standard, easy integration |
| Analytics (placeholder) | firebase_analytics | Usage tracking for monetization decisions |

## Core Modules / Boundaries

```
lib/
├── app/
│   └── theme/
│       └── app_theme.dart           # Dark theme matching maestro style
├── core/
│   ├── constants/
│   │   ├── cube_colors.dart         # Standard Rubik's color definitions
│   │   └── cube_sizes.dart          # Supported sizes: 2x2, 3x3, 4x4, 5x5, 6x6, 7x7
│   └── utils/
│       └── cube_validator.dart      # Validates solvable cube states
├── domain/
│   ├── models/
│   │   ├── cube_model.dart          # Cube state representation
│   │   ├── cubie.dart               # Individual cubie (position + color)
│   │   ├── move.dart                # Move representation (face, direction)
│   │   └── solution.dart            # List of moves with metadata
│   └── algorithms/
│       ├── solver_interface.dart    # Abstract solver interface
│       ├── kociemba_solver.dart     # 3x3 optimal solver
│       └── reduction_solver.dart    # 4x4+ reduction to 3x3
├── data/
│   ├── repositories/
│   │   ├── cube_repository.dart     # Save/load cube states
│   │   └── settings_repository.dart # User preferences
│   └── services/
│       └── monetization_service.dart # Ads, purchases (placeholder)
├── presentation/
│   ├── providers/
│   │   ├── cube_provider.dart       # Current cube state
│   │   ├── solution_provider.dart   # Solution steps + playback state
│   │   └── settings_provider.dart   # App settings
│   ├── screens/
│   │   ├── home_screen.dart         # Size selection + start
│   │   ├── input_screen.dart        # 2D net color input
│   │   ├── solution_screen.dart     # 3D playback + controls
│   │   └── settings_screen.dart     # Preferences + monetization
│   └── widgets/
│       ├── cube_3d/
│       │   ├── cube_renderer.dart   # OpenGL cube rendering
│       │   ├── cube_controller.dart # Rotation, zoom gestures
│       │   └── move_animator.dart   # Smooth move animations
│       ├── cube_net/
│       │   ├── net_view.dart        # 2D unfolded cube
│       │   ├── face_grid.dart       # Single face (NxN grid)
│       │   └── color_palette.dart   # Color picker
│       ├── solution/
│       │   ├── playback_controls.dart # Play/pause/step/speed
│       │   ├── move_display.dart    # Current move notation
│       │   └── progress_indicator.dart
│       └── shared/
│           ├── app_button.dart
│           └── section_header.dart
└── main.dart
```

## Data Model

### CubeModel
```dart
class CubeModel {
  final int size;                    // 2-7
  final List<CubeFace> faces;        // 6 faces (U, D, L, R, F, B)

  CubeModel.blank(int size);         // All white
  CubeModel.solved(int size);        // Standard solved state
  CubeModel.fromString(String state); // Parse from notation

  String toNotation();               // Export for solver
  bool isValid();                    // Check solvability
  CubeModel applyMove(Move move);    // Return new state after move
}

class CubeFace {
  final FacePosition position;       // U, D, L, R, F, B
  final List<List<CubeColor>> colors; // NxN grid
}

enum CubeColor { white, yellow, green, blue, red, orange }
enum FacePosition { up, down, left, right, front, back }
```

### Move & Solution
```dart
class Move {
  final FacePosition face;
  final MoveDirection direction;     // clockwise, counterClockwise, double
  final int layer;                   // For 4x4+: which layer (0 = outer)

  String get notation;               // "R", "R'", "R2", "Rw", etc.
  String get description;            // "Rotate right face clockwise"
}

class Solution {
  final List<Move> moves;
  final Duration estimatedTime;
  final String algorithm;            // "Kociemba", "CFOP", etc.
}
```

## Error Handling + Logging Strategy

### Error Categories
1. **Validation Errors:** Invalid cube state (wrong color counts, impossible configuration)
   - Show user-friendly message: "This cube configuration is not solvable"
   - Highlight problematic faces/cubies in red

2. **Solver Errors:** Algorithm timeout or failure (rare)
   - Show: "Unable to find solution. Please verify your cube input."
   - Log error details for debugging

3. **Render Errors:** OpenGL issues on specific devices
   - Fallback to simplified 2D cube view
   - Log device info for compatibility improvements

### Logging
- Debug builds: Console logging via `debugPrint`
- Release builds: Firebase Crashlytics (placeholder) for crash reports
- No PII logging

## Security / Privacy Notes

- **No network calls** for core functionality (offline-first)
- **No user accounts** required
- **Local storage only** for cube presets and settings
- **Monetization placeholders** will require network when implemented
- **No camera access** in initial version (future: cube scanning)
- Analytics will be opt-in with clear disclosure

## Testing Strategy

### Unit Tests
- `CubeModel`: State transitions, move application, validation
- `KociembaSolver`: Known cube states with verified solutions
- `CubeValidator`: Edge cases (impossible configurations)

### Widget Tests
- `NetView`: Color selection, face rendering
- `CubeRenderer`: Basic render without crash
- `PlaybackControls`: Play/pause/step state management

### Integration Tests
- Full flow: Input cube → Solve → Playback → Complete
- Invalid cube handling end-to-end

### Manual Testing
- Various Android devices (low-end to flagship)
- Different cube sizes
- Animation smoothness verification
- Deploy to physical device via wireless ADB: `192.168.1.139:33163`

## Step-by-Step Implementation Plan

### Milestone 1: Project Setup & Core Models
- [ ] Create Flutter project with Android config
- [ ] Set up folder structure matching architecture
- [ ] Implement dark theme matching maestro style
- [ ] Create CubeModel, Move, Solution domain models
- [ ] Implement CubeValidator for 3x3

### Milestone 2: 2D Input Interface
- [ ] Build NetView widget (2D unfolded cube)
- [ ] Implement FaceGrid for NxN color input
- [ ] Create ColorPalette selector
- [ ] Build InputScreen with validation feedback
- [ ] Add "Solve" button with loading state

### Milestone 3: Solving Algorithm
- [ ] Port/implement Kociemba algorithm for 3x3
- [ ] Create SolverInterface abstraction
- [ ] Integrate solver with InputScreen
- [ ] Show solution preview (move count, estimated time)

### Milestone 4: 3D Visualization
- [ ] Set up flutter_gl rendering context
- [ ] Create CubeRenderer with basic cube geometry
- [ ] Implement camera controls (rotate, zoom)
- [ ] Add cubie coloring based on CubeModel state

### Milestone 5: Solution Playback
- [ ] Implement MoveAnimator for smooth transitions
- [ ] Build PlaybackControls (play/pause/step/speed)
- [ ] Create MoveDisplay with notation + description
- [ ] Add progress indicator and step counter
- [ ] Build SolutionScreen integrating all components

### Milestone 6: Polish & Settings
- [ ] Create SettingsScreen with theme/speed options
- [ ] Implement cube preset save/load
- [ ] Add onboarding tips for first-time users
- [ ] Performance optimization pass

### Milestone 7: Monetization Placeholders
- [ ] Add MonetizationService stub
- [ ] Create ad placement markers (banner, interstitial spots)
- [ ] Add "Premium" badges on locked features
- [ ] Implement feature gating logic (disabled until monetization)

### Milestone 8: Testing & Deployment
- [ ] Write unit tests for core models
- [ ] Widget tests for key components
- [ ] Manual testing on physical device
- [ ] Deploy to Android device: `adb connect 192.168.1.139:33163`
- [ ] Final testing and bug fixes

## Monetization Strategy (Placeholders)

### Free Tier
- 3x3 cube solving (full feature)
- Basic dark theme
- Banner ads (non-intrusive, require network)
- Scramble generator
- Basic timer

### Premium Tier ($2.99 one-time purchase)
- Ad-free experience
- Custom themes (neon, pastel, high contrast)
- Solution history/favorites
- Advanced timer with statistics
- Priority support

### v2 Premium Features (Post-Launch)
- 4x4+ cube sizes
- Camera-based cube scanning
- Educational tutorials (CFOP method, etc.)

**Note:** Ads require internet. App core functionality works offline.

---

## Dependencies (pubspec.yaml preview)

```yaml
dependencies:
  flutter:
    sdk: flutter
  provider: ^6.1.1
  flutter_gl: ^0.0.22
  shared_preferences: ^2.2.2
  # Monetization placeholders (add when ready):
  # google_mobile_ads: ^3.0.0
  # firebase_analytics: ^10.0.0
  # in_app_purchase: ^3.1.0
```

## Device Deployment

Target device: Android via wireless ADB
```bash
adb connect 192.168.1.139:33163
flutter run --release
```
