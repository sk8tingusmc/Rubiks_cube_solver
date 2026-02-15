import 'package:cuber/cuber.dart' as cuber;
import '../models/cube_model.dart';
import '../models/solution.dart';
import '../models/move.dart';
import '../../core/constants/cube_colors.dart';

/// Solver using the cuber package (Kociemba two-phase algorithm)
/// Produces optimal or near-optimal solutions (typically 18-25 moves)
class CuberSolver {
  String get name => 'Kociemba';

  Future<SolveResult> solve(CubeModel cube) async {
    if (cube.size != 3) {
      return const SolveResult.failure('Kociemba solver only supports 3x3 cubes');
    }

    if (cube.isSolved) {
      return SolveResult.success(Solution(
        moves: [],
        algorithm: name,
        computeTime: Duration.zero,
      ));
    }

    final stopwatch = Stopwatch()..start();

    try {
      // Convert our cube model to cuber's facelet string
      final faceletString = _cubeToFaceletString(cube);
      print('DEBUG: Facelet string: $faceletString');
      print('DEBUG: Facelet length: ${faceletString.length}');

      // Validate facelet string format
      if (faceletString.length != 54) {
        return SolveResult.failure(
            'Invalid facelet string length: ${faceletString.length} (expected 54)');
      }

      // Check center colors are correct
      final centers = [
        faceletString[4],   // U center
        faceletString[13],  // R center
        faceletString[22],  // F center
        faceletString[31],  // D center
        faceletString[40],  // L center
        faceletString[49],  // B center
      ];
      print('DEBUG: Centers: ${centers.join(", ")} (should be U,R,F,D,L,B)');

      // Create cuber Cube from facelet string
      cuber.Cube cuberCube;
      try {
        cuberCube = cuber.Cube.from(faceletString);
        print('DEBUG: Cube created successfully from facelet string');
      } catch (e) {
        print('DEBUG: Failed to create cube: $e');
        return SolveResult.invalidCube(
            'Invalid cube state: $e. Please check your sticker colors.');
      }

      // Verify the cube is valid before solving
      final status = cuberCube.verify();
      print('DEBUG: CubeStatus: $status');
      if (status != cuber.CubeStatus.ok) {
        return SolveResult.invalidCube(
            'Invalid cube state: $status. Please check your sticker entry.');
      }

      // Solve with reasonable timeout
      print('DEBUG: Starting solve...');
      final solution = cuberCube.solve(
        maxDepth: 25,
        timeout: const Duration(seconds: 30),
      );

      stopwatch.stop();

      if (solution == null) {
        print('DEBUG: Solver returned null (no solution found)');
        return const SolveResult.invalidCube(
            'Could not solve cube. The cube state may be physically impossible. '
            'Check that no stickers have been swapped or peeled.');
      }

      // Convert cuber moves to our Move format
      final moves = _convertMoves(solution.algorithm.moves);
      print('DEBUG: Solution found: ${moves.length} moves');
      print('DEBUG: Solution: ${solution.algorithm}');

      return SolveResult.success(Solution(
        moves: moves,
        algorithm: name,
        computeTime: stopwatch.elapsed,
      ));
    } catch (e, stackTrace) {
      stopwatch.stop();
      print('DEBUG: Solver error: $e');
      print('DEBUG: Stack trace: $stackTrace');
      return SolveResult.failure('Solver error: $e');
    }
  }

  /// Convert our CubeModel to cuber's facelet string format
  /// cuber order: U(9) R(9) F(9) D(9) L(9) B(9) = 54 chars
  /// Each char is the face letter that sticker belongs to
  ///
  /// IMPORTANT: No per-face transformations! The applyMove() coordinate system
  /// already matches Kociemba's standard layout. Any rotation/mirroring here
  /// would turn valid cubes into physically impossible states.
  String _cubeToFaceletString(CubeModel cube) {
    final buffer = StringBuffer();

    // cuber face order: U, R, F, D, L, B
    final faceOrder = [
      FacePosition.up,
      FacePosition.right,
      FacePosition.front,
      FacePosition.down,
      FacePosition.left,
      FacePosition.back,
    ];

    for (final face in faceOrder) {
      for (int row = 0; row < 3; row++) {
        for (int col = 0; col < 3; col++) {
          // Direct read - no transformations
          final color = cube.getColor(face, row, col);
          buffer.write(_colorToFaceLetter(color));
        }
      }
    }

    return buffer.toString();
  }

  /// Map color to the face letter it belongs to in solved state
  String _colorToFaceLetter(CubeColor color) {
    switch (color) {
      case CubeColor.white:
        return 'U'; // White = Up face
      case CubeColor.yellow:
        return 'D'; // Yellow = Down face
      case CubeColor.green:
        return 'F'; // Green = Front face
      case CubeColor.blue:
        return 'B'; // Blue = Back face
      case CubeColor.orange:
        return 'L'; // Orange = Left face
      case CubeColor.red:
        return 'R'; // Red = Right face
    }
  }

  /// Convert cuber moves to our Move format
  List<Move> _convertMoves(List<cuber.Move> cuberMoves) {
    return cuberMoves.map((m) {
      final face = _cuberColorToFacePosition(m.color);
      final direction = _cuberMoveToDirection(m);
      return Move(face, direction);
    }).toList();
  }

  FacePosition _cuberColorToFacePosition(cuber.Color color) {
    switch (color) {
      case cuber.Color.up:
        return FacePosition.up;
      case cuber.Color.down:
        return FacePosition.down;
      case cuber.Color.front:
        return FacePosition.front;
      case cuber.Color.bottom: // cuber uses 'bottom' for Back face
        return FacePosition.back;
      case cuber.Color.left:
        return FacePosition.left;
      case cuber.Color.right:
        return FacePosition.right;
    }
  }

  MoveDirection _cuberMoveToDirection(cuber.Move move) {
    if (move.double) {
      return MoveDirection.double;
    } else if (move.inverted) {
      return MoveDirection.counterClockwise;
    } else {
      return MoveDirection.clockwise;
    }
  }

  /// Debug: Get facelet string without solving (for comparison)
  String debugGetFaceletString(CubeModel cube) {
    return _cubeToFaceletString(cube);
  }
}
