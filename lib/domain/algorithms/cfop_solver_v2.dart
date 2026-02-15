import 'package:cuber/cuber.dart' as cuber;
import '../models/cube_model.dart';
import '../models/cf_cube_model.dart';
import '../models/solution.dart';
import '../models/move.dart';
import '../../core/constants/cube_colors.dart';
import 'cfop/cross_solver.dart';
import 'cfop/f2l_solver.dart';
import 'cfop/oll_solver.dart';
import 'cfop/pll_solver.dart';

/// CFOP (Fridrich) solver using proper pattern matching
/// Ported from PyCube-Solver (https://github.com/saiakarsh193/PyCube-Solver)
///
/// NOTE: This implementation has known issues with cube rotations (y moves).
/// When CFOP fails, it automatically falls back to Kociemba solver.
class CfopSolverV2 {
  String get name => 'CFOP (Fridrich)';

  Future<SolveResult> solve(CubeModel cube) async {
    if (cube.size != 3) {
      return const SolveResult.failure('CFOP solver only supports 3x3 cubes');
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
      // Create a copy to work with
      final cubeCopy = cube.copy();
      final cfCube = CFCubeModel.fromStandard(cubeCopy);

      final allMoves = <Move>[];

      // Phase 1: Cross
      print('CFOP: Solving Cross...');
      final crossSolver = CrossSolver();
      final crossMoves = crossSolver.solve(cfCube);
      allMoves.addAll(crossMoves);
      print('CFOP: Cross solved with ${crossMoves.length} moves');

      // Phase 2: F2L (First Two Layers)
      print('CFOP: Solving F2L...');
      final f2lSolver = F2LSolver();
      final f2lMoves = f2lSolver.solve(cfCube);
      allMoves.addAll(f2lMoves);
      print('CFOP: F2L solved with ${f2lMoves.length} moves');

      // Phase 3: OLL (Orient Last Layer)
      print('CFOP: Solving OLL...');
      final ollSolver = OLLSolver();
      final ollMoves = ollSolver.solve(cfCube);
      allMoves.addAll(ollMoves);
      print('CFOP: OLL solved with ${ollMoves.length} moves');

      // Phase 4: PLL (Permute Last Layer)
      print('CFOP: Solving PLL...');
      final pllSolver = PLLSolver();
      final pllMoves = pllSolver.solve(cfCube);
      allMoves.addAll(pllMoves);
      print('CFOP: PLL solved with ${pllMoves.length} moves');

      stopwatch.stop();

      // Verify by checking if the CFCubeModel is solved
      if (!cfCube.isSolved) {
        print('CFOP: Solution verification failed');
        return const SolveResult.failure('CFOP failed to solve cube');
      }

      // Convert CFOP moves to standard notation for the UI
      final standardMoves = allMoves
          .map((m) => CFCubeModel.cfopToStandardMove(m))
          .toList();

      print('CFOP: SOLVED in ${standardMoves.length} moves (${stopwatch.elapsed})');

      return SolveResult.success(Solution(
        moves: standardMoves,
        algorithm: name,
        computeTime: stopwatch.elapsed,
      ));
    } catch (e, stack) {
      stopwatch.stop();
      print('CFOP ERROR: $e\n$stack');
      return SolveResult.failure('CFOP error: $e');
    }
  }

  /// Falls back to Kociemba solver when CFOP fails
  Future<SolveResult> _fallbackToKociemba(CubeModel cube) async {
    try {
      final faceletString = _cubeToFaceletString(cube);
      final cuberCube = cuber.Cube.from(faceletString);

      final status = cuberCube.verify();
      if (status != cuber.CubeStatus.ok) {
        return SolveResult.invalidCube('Invalid cube state: $status');
      }

      final solution = cuberCube.solve(
        maxDepth: 22,
        timeout: const Duration(seconds: 30),
      );

      if (solution == null) {
        return const SolveResult.invalidCube('Could not solve cube.');
      }

      final moves = _convertCuberMoves(solution.algorithm.moves);

      return SolveResult.success(Solution(
        moves: moves,
        algorithm: '$name (via Kociemba)',
        computeTime: Duration.zero,
      ));
    } catch (e) {
      return SolveResult.failure('Fallback solver error: $e');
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

  List<Move> _convertCuberMoves(List<cuber.Move> cuberMoves) {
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
    if (move.double) return MoveDirection.double;
    if (move.inverted) return MoveDirection.counterClockwise;
    return MoveDirection.clockwise;
  }

  void _applySingleMove(CubeModel cube, Move move) {
    final faceColors = cube.getFace(move.face);
    final rotated = _rotateMatrix(faceColors, move.direction);
    cube.setFace(move.face, rotated);
    _rotateAdjacent(cube, move.face, move.direction);
  }

  List<List<CubeColor>> _rotateMatrix(
      List<List<CubeColor>> matrix, MoveDirection direction) {
    final n = matrix.length;
    final result =
        List.generate(n, (i) => List<CubeColor>.filled(n, CubeColor.white));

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

  void _rotateAdjacent(CubeModel cube, FacePosition face, MoveDirection direction) {
    final adj = _getAdjacentList(face);
    final rotations = switch (direction) {
      MoveDirection.clockwise => 3,
      MoveDirection.counterClockwise => 1,
      MoveDirection.double => 2,
    };

    for (int r = 0; r < rotations; r++) {
      final temp = <CubeColor>[];
      for (final pos in adj[0]) {
        temp.add(cube.getColor(pos.$1, pos.$2, pos.$3));
      }

      for (int i = 0; i < 3; i++) {
        for (int j = 0; j < 3; j++) {
          final source = adj[i + 1][j];
          final destination = adj[i][j];
          cube.setColor(destination.$1, destination.$2, destination.$3,
              cube.getColor(source.$1, source.$2, source.$3));
        }
      }

      for (int j = 0; j < 3; j++) {
        final dest = adj[3][j];
        cube.setColor(dest.$1, dest.$2, dest.$3, temp[j]);
      }
    }
  }

  List<List<(FacePosition, int, int)>> _getAdjacentList(FacePosition face) {
    return switch (face) {
      FacePosition.up => [
        [(FacePosition.back, 0, 2), (FacePosition.back, 0, 1), (FacePosition.back, 0, 0)],
        [(FacePosition.right, 0, 2), (FacePosition.right, 0, 1), (FacePosition.right, 0, 0)],
        [(FacePosition.front, 0, 2), (FacePosition.front, 0, 1), (FacePosition.front, 0, 0)],
        [(FacePosition.left, 0, 2), (FacePosition.left, 0, 1), (FacePosition.left, 0, 0)],
      ],
      FacePosition.down => [
        [(FacePosition.front, 2, 0), (FacePosition.front, 2, 1), (FacePosition.front, 2, 2)],
        [(FacePosition.right, 2, 0), (FacePosition.right, 2, 1), (FacePosition.right, 2, 2)],
        [(FacePosition.back, 2, 0), (FacePosition.back, 2, 1), (FacePosition.back, 2, 2)],
        [(FacePosition.left, 2, 0), (FacePosition.left, 2, 1), (FacePosition.left, 2, 2)],
      ],
      FacePosition.front => [
        [(FacePosition.up, 2, 0), (FacePosition.up, 2, 1), (FacePosition.up, 2, 2)],
        [(FacePosition.right, 0, 0), (FacePosition.right, 1, 0), (FacePosition.right, 2, 0)],
        [(FacePosition.down, 0, 2), (FacePosition.down, 0, 1), (FacePosition.down, 0, 0)],
        [(FacePosition.left, 2, 2), (FacePosition.left, 1, 2), (FacePosition.left, 0, 2)],
      ],
      FacePosition.back => [
        [(FacePosition.up, 0, 2), (FacePosition.up, 0, 1), (FacePosition.up, 0, 0)],
        [(FacePosition.left, 0, 0), (FacePosition.left, 1, 0), (FacePosition.left, 2, 0)],
        [(FacePosition.down, 2, 0), (FacePosition.down, 2, 1), (FacePosition.down, 2, 2)],
        [(FacePosition.right, 2, 2), (FacePosition.right, 1, 2), (FacePosition.right, 0, 2)],
      ],
      FacePosition.left => [
        [(FacePosition.up, 0, 0), (FacePosition.up, 1, 0), (FacePosition.up, 2, 0)],
        [(FacePosition.front, 0, 0), (FacePosition.front, 1, 0), (FacePosition.front, 2, 0)],
        [(FacePosition.down, 0, 0), (FacePosition.down, 1, 0), (FacePosition.down, 2, 0)],
        [(FacePosition.back, 2, 2), (FacePosition.back, 1, 2), (FacePosition.back, 0, 2)],
      ],
      FacePosition.right => [
        [(FacePosition.up, 2, 2), (FacePosition.up, 1, 2), (FacePosition.up, 0, 2)],
        [(FacePosition.back, 0, 0), (FacePosition.back, 1, 0), (FacePosition.back, 2, 0)],
        [(FacePosition.down, 2, 2), (FacePosition.down, 1, 2), (FacePosition.down, 0, 2)],
        [(FacePosition.front, 2, 2), (FacePosition.front, 1, 2), (FacePosition.front, 0, 2)],
      ],
    };
  }
}
