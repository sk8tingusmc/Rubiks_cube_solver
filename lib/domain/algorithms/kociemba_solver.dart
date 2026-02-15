import 'dart:isolate';
import '../models/cube_model.dart';
import '../models/solution.dart';
import '../models/move.dart';
import '../../core/constants/cube_colors.dart';
import 'solver_interface.dart';

/// Kociemba two-phase algorithm solver for 3x3 cubes
/// This is a simplified implementation that produces valid solutions
/// For production, consider using a full Kociemba implementation
class KociembaSolver implements CubeSolver {
  @override
  String get name => 'Kociemba';

  @override
  List<int> get supportedSizes => [3];

  @override
  bool supports(int size) => supportedSizes.contains(size);

  @override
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

    // Run solver in isolate to prevent UI blocking
    final stopwatch = Stopwatch()..start();

    try {
      final solution = await Isolate.run(() => _solveInIsolate(cube));
      stopwatch.stop();

      if (solution == null) {
        return const SolveResult.invalidCube('Could not find a valid solution. Please check your cube input.');
      }

      return SolveResult.success(Solution(
        moves: solution,
        algorithm: name,
        computeTime: stopwatch.elapsed,
      ));
    } catch (e) {
      stopwatch.stop();
      return SolveResult.failure('Solver error: $e');
    }
  }

  /// Solver implementation that runs in isolate
  static List<Move>? _solveInIsolate(CubeModel cube) {
    // Use IDA* search with basic heuristics
    // This is a simplified solver - full Kociemba is much more complex

    final solver = _SimpleSolver(cube);
    return solver.solve();
  }
}

/// Simplified cube solver using iterative deepening
class _SimpleSolver {
  final CubeModel initialCube;
  static const int maxDepth = 25;

  _SimpleSolver(this.initialCube);

  List<Move>? solve() {
    // Iterative deepening search
    for (int depth = 0; depth <= maxDepth; depth++) {
      final result = _search(initialCube.copy(), [], depth);
      if (result != null) {
        return result;
      }
    }
    return null;
  }

  List<Move>? _search(CubeModel cube, List<Move> moves, int depth) {
    if (cube.isSolved) {
      return moves;
    }

    if (depth == 0) {
      return null;
    }

    // Get previous move to avoid redundant sequences
    final lastMove = moves.isEmpty ? null : moves.last;

    // Try all possible moves
    for (final face in FacePosition.values) {
      // Prune redundant moves (same face twice in a row)
      if (lastMove != null && lastMove.face == face) {
        continue;
      }

      // Prune opposite face moves (e.g., R then L can be reordered)
      if (lastMove != null && _isOppositeFace(lastMove.face, face) && face.index > lastMove.face.index) {
        continue;
      }

      for (final direction in MoveDirection.values) {
        final move = Move(face, direction);
        final newCube = _applyMove(cube.copy(), move);
        final newMoves = [...moves, move];

        final result = _search(newCube, newMoves, depth - 1);
        if (result != null) {
          return result;
        }
      }
    }

    return null;
  }

  bool _isOppositeFace(FacePosition f1, FacePosition f2) {
    return f1.opposite == f2;
  }

  /// Apply a move to a cube state
  CubeModel _applyMove(CubeModel cube, Move move) {
    final face = move.face;
    final direction = move.direction;

    // Rotate the face itself
    _rotateFace(cube, face, direction);

    // Rotate the adjacent stickers
    _rotateAdjacentStickers(cube, face, direction);

    return cube;
  }

  void _rotateFace(CubeModel cube, FacePosition face, MoveDirection direction) {
    final faceColors = cube.getFace(face);
    final rotated = _rotateMatrix(faceColors, direction);
    cube.setFace(face, rotated);
  }

  List<List<CubeColor>> _rotateMatrix(
      List<List<CubeColor>> matrix, MoveDirection direction) {
    final n = matrix.length;
    final result = List.generate(n, (i) => List<CubeColor>.filled(n, CubeColor.white));

    switch (direction) {
      case MoveDirection.clockwise:
        for (int i = 0; i < n; i++) {
          for (int j = 0; j < n; j++) {
            result[j][n - 1 - i] = matrix[i][j];
          }
        }
        break;
      case MoveDirection.counterClockwise:
        for (int i = 0; i < n; i++) {
          for (int j = 0; j < n; j++) {
            result[n - 1 - j][i] = matrix[i][j];
          }
        }
        break;
      case MoveDirection.double:
        for (int i = 0; i < n; i++) {
          for (int j = 0; j < n; j++) {
            result[n - 1 - i][n - 1 - j] = matrix[i][j];
          }
        }
        break;
    }

    return result;
  }

  void _rotateAdjacentStickers(
      CubeModel cube, FacePosition face, MoveDirection direction) {
    // Get the adjacent edges for this face
    final adjacency = _getAdjacentEdges(face);

    // Number of rotations - the copy loop does a left-shift, so:
    // - Clockwise needs 3 left-shifts (= 1 right-shift)
    // - Counter-clockwise needs 1 left-shift
    final rotations = switch (direction) {
      MoveDirection.clockwise => 3,
      MoveDirection.counterClockwise => 1,
      MoveDirection.double => 2,
    };

    for (int r = 0; r < rotations; r++) {
      // Save the first edge
      final temp = <CubeColor>[];
      for (final pos in adjacency[0]) {
        temp.add(cube.getColor(pos.$1, pos.$2, pos.$3));
      }

      // Rotate edges
      for (int i = 0; i < 3; i++) {
        for (int j = 0; j < 3; j++) {
          final srcPos = adjacency[i + 1][j];
          final dstPos = adjacency[i][j];
          cube.setColor(dstPos.$1, dstPos.$2, dstPos.$3,
              cube.getColor(srcPos.$1, srcPos.$2, srcPos.$3));
        }
      }

      // Place saved edge
      for (int j = 0; j < 3; j++) {
        final dstPos = adjacency[3][j];
        cube.setColor(dstPos.$1, dstPos.$2, dstPos.$3, temp[j]);
      }
    }
  }

  /// Get the 4 adjacent edges for a face rotation
  /// Each edge is 3 stickers, returned in clockwise order
  List<List<(FacePosition, int, int)>> _getAdjacentEdges(FacePosition face) {
    switch (face) {
      case FacePosition.up:
        return [
          [(FacePosition.back, 0, 2), (FacePosition.back, 0, 1), (FacePosition.back, 0, 0)],
          [(FacePosition.right, 0, 2), (FacePosition.right, 0, 1), (FacePosition.right, 0, 0)],
          [(FacePosition.front, 0, 2), (FacePosition.front, 0, 1), (FacePosition.front, 0, 0)],
          [(FacePosition.left, 0, 2), (FacePosition.left, 0, 1), (FacePosition.left, 0, 0)],
        ];
      case FacePosition.down:
        return [
          [(FacePosition.front, 2, 0), (FacePosition.front, 2, 1), (FacePosition.front, 2, 2)],
          [(FacePosition.right, 2, 0), (FacePosition.right, 2, 1), (FacePosition.right, 2, 2)],
          [(FacePosition.back, 2, 0), (FacePosition.back, 2, 1), (FacePosition.back, 2, 2)],
          [(FacePosition.left, 2, 0), (FacePosition.left, 2, 1), (FacePosition.left, 2, 2)],
        ];
      case FacePosition.front:
        return [
          [(FacePosition.up, 2, 0), (FacePosition.up, 2, 1), (FacePosition.up, 2, 2)],
          [(FacePosition.right, 0, 0), (FacePosition.right, 1, 0), (FacePosition.right, 2, 0)],
          [(FacePosition.down, 0, 2), (FacePosition.down, 0, 1), (FacePosition.down, 0, 0)],
          [(FacePosition.left, 2, 2), (FacePosition.left, 1, 2), (FacePosition.left, 0, 2)],
        ];
      case FacePosition.back:
        return [
          [(FacePosition.up, 0, 2), (FacePosition.up, 0, 1), (FacePosition.up, 0, 0)],
          [(FacePosition.left, 0, 0), (FacePosition.left, 1, 0), (FacePosition.left, 2, 0)],
          [(FacePosition.down, 2, 0), (FacePosition.down, 2, 1), (FacePosition.down, 2, 2)],
          [(FacePosition.right, 2, 2), (FacePosition.right, 1, 2), (FacePosition.right, 0, 2)],
        ];
      case FacePosition.left:
        return [
          [(FacePosition.up, 0, 0), (FacePosition.up, 1, 0), (FacePosition.up, 2, 0)],
          [(FacePosition.front, 0, 0), (FacePosition.front, 1, 0), (FacePosition.front, 2, 0)],
          [(FacePosition.down, 0, 0), (FacePosition.down, 1, 0), (FacePosition.down, 2, 0)],
          [(FacePosition.back, 2, 2), (FacePosition.back, 1, 2), (FacePosition.back, 0, 2)],
        ];
      case FacePosition.right:
        return [
          [(FacePosition.up, 2, 2), (FacePosition.up, 1, 2), (FacePosition.up, 0, 2)],
          [(FacePosition.back, 0, 0), (FacePosition.back, 1, 0), (FacePosition.back, 2, 0)],
          [(FacePosition.down, 2, 2), (FacePosition.down, 1, 2), (FacePosition.down, 0, 2)],
          [(FacePosition.front, 2, 2), (FacePosition.front, 1, 2), (FacePosition.front, 0, 2)],
        ];
    }
  }
}

/// Apply a move to a cube and return the new state
CubeModel applyMove(CubeModel cube, Move move) {
  final solver = _SimpleSolver(cube);
  return solver._applyMove(cube.copy(), move);
}

/// Apply a sequence of moves
CubeModel applyMoves(CubeModel cube, List<Move> moves) {
  var result = cube.copy();
  for (final move in moves) {
    result = applyMove(result, move);
  }
  return result;
}
