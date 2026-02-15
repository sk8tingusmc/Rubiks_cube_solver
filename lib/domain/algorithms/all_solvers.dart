import 'package:cuber/cuber.dart' as cuber;
import '../models/cube_model.dart';
import '../models/solution.dart';
import '../models/move.dart';
import '../../core/constants/cube_colors.dart';
import 'beginner_solver.dart';
import 'cfop_solver.dart';

/// Available solving algorithms
enum SolverType {
  kociemba('Kociemba', 'Optimal two-phase algorithm'),
  beginner('Beginner Method', 'Layer-by-layer approach (80-120 moves)'),
  cfop('CFOP (Fridrich)', 'Cross + F2L + OLL + PLL (50-90 moves)');

  final String displayName;
  final String description;

  const SolverType(this.displayName, this.description);

  /// Typical move range for this algorithm
  String get moveRange {
    switch (this) {
      case SolverType.kociemba:
        return '18-22';
      case SolverType.beginner:
        return '80-120';
      case SolverType.cfop:
        return '50-90';
    }
  }

  /// Returns true if this solver uses yellow-top orientation
  /// Kociemba and Beginner use standard white-top orientation
  /// CFOP uses yellow-top (white cross on bottom)
  bool get usesYellowTopOrientation {
    switch (this) {
      case SolverType.kociemba:
      case SolverType.beginner:
        return false; // White=U (standard)
      case SolverType.cfop:
        return true; // Yellow=U (CFOP orientation)
    }
  }
}

/// Factory to create solvers and preview move counts
class SolverFactory {
  /// Solve the cube with the selected algorithm
  static Future<SolveResult> solve(SolverType type, CubeModel cube) async {
    switch (type) {
      case SolverType.kociemba:
        return _KociembaSolver().solve(cube);
      case SolverType.beginner:
        return BeginnerSolver().solve(cube);
      case SolverType.cfop:
        return CfopSolver().solve(cube);
    }
  }

  /// Preview move counts for all algorithms without fully solving
  /// Returns a map of SolverType -> move count (or null if can't solve)
  static Future<Map<SolverType, int?>> previewMoveCounts(CubeModel cube) async {
    if (cube.isSolved) {
      return {for (var type in SolverType.values) type: 0};
    }

    final counts = <SolverType, int?>{};
    for (final type in SolverType.values) {
      final result = await solve(type, cube);
      counts[type] = result.hasSolution ? result.solution!.moves.length : null;
    }

    return counts;
  }
}

/// Core Kociemba solver using cuber package
class _KociembaSolver {
  String get name => 'Kociemba';

  Future<SolveResult> solve(CubeModel cube) async {
    if (cube.size != 3) {
      return const SolveResult.failure('Solver only supports 3x3 cubes');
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
      final faceletString = _cubeToFaceletString(cube);

      cuber.Cube cuberCube;
      try {
        cuberCube = cuber.Cube.from(faceletString);
      } catch (e) {
        return SolveResult.invalidCube('Invalid cube state: $e');
      }

      final status = cuberCube.verify();
      if (status != cuber.CubeStatus.ok) {
        return SolveResult.invalidCube('Invalid cube state: $status');
      }

      final solution = cuberCube.solve(
        maxDepth: 22,
        timeout: const Duration(seconds: 30),
      );

      stopwatch.stop();

      if (solution == null) {
        return const SolveResult.invalidCube('Could not solve cube.');
      }

      final moves = _convertMoves(solution.algorithm.moves);

      return SolveResult.success(Solution(
        moves: moves,
        algorithm: name,
        computeTime: stopwatch.elapsed,
      ));
    } catch (e) {
      stopwatch.stop();
      return SolveResult.failure('Solver error: $e');
    }
  }

  String _cubeToFaceletString(CubeModel cube) {
    final buffer = StringBuffer();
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
          final color = cube.getColor(face, row, col);
          buffer.write(_colorToFaceLetter(color));
        }
      }
    }

    return buffer.toString();
  }

  String _colorToFaceLetter(CubeColor color) {
    switch (color) {
      case CubeColor.white:
        return 'U';
      case CubeColor.yellow:
        return 'D';
      case CubeColor.green:
        return 'F';
      case CubeColor.blue:
        return 'B';
      case CubeColor.orange:
        return 'L';
      case CubeColor.red:
        return 'R';
    }
  }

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
      case cuber.Color.bottom:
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
}

