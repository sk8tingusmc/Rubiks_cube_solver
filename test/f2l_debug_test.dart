import 'package:flutter_test/flutter_test.dart';
import 'package:rubix_solver/domain/models/cube_model.dart';
import 'package:rubix_solver/domain/models/cf_cube_model.dart';
import 'package:rubix_solver/domain/models/move.dart';
import 'package:rubix_solver/core/constants/cube_colors.dart';
import 'package:rubix_solver/domain/algorithms/cfop/cross_solver.dart';
import 'package:rubix_solver/domain/algorithms/cfop/f2l_solver.dart';

void main() {
  test('Debug F2L step by step', () {
    // Start with solved cube
    final cube = CubeModel.solved(3);

    // Apply simple scramble: R U R' U'
    final scramble = "R U R' U'";
    for (final token in scramble.split(' ')) {
      final m = Move.fromNotation(token);
      _applyMove(cube, m);
    }

    print('After scramble $scramble:');
    _printCube(cube);

    // Convert to CFOP cube
    final cfCube = CFCubeModel.fromStandard(cube);

    print('\nCFCube after conversion (should have yellow on U, white on D):');
    _printCFCube(cfCube);

    // Solve cross
    final crossSolver = CrossSolver();
    final crossMoves = crossSolver.solve(cfCube);
    print('\nCross moves (${crossMoves.length}): ${crossMoves.map((m) => m.notation).join(' ')}');

    print('\nAfter Cross:');
    _printCFCube(cfCube);

    // Check if cross is solved
    print('\nCross check:');
    print('D center: ${cfCube.getColor(FacePosition.down, 1, 1)}');
    print('DF edge: D=${cfCube.getColor(FacePosition.down, 0, 1)}, F=${cfCube.getColor(FacePosition.front, 2, 1)}');
    print('DR edge: D=${cfCube.getColor(FacePosition.down, 1, 2)}, R=${cfCube.getColor(FacePosition.right, 2, 1)}');
    print('DB edge: D=${cfCube.getColor(FacePosition.down, 2, 1)}, B=${cfCube.getColor(FacePosition.back, 2, 1)}');
    print('DL edge: D=${cfCube.getColor(FacePosition.down, 1, 0)}, L=${cfCube.getColor(FacePosition.left, 2, 1)}');

    // Solve F2L
    final f2lSolver = F2LSolver();
    final f2lMoves = f2lSolver.solve(cfCube);
    print('\n\nF2L moves (${f2lMoves.length}): ${f2lMoves.map((m) => m.notation).join(' ')}');

    print('\nAfter F2L:');
    _printCFCube(cfCube);

    // Check F2L slots
    print('\nF2L slot check:');
    print('FR slot: D=${cfCube.getColor(FacePosition.down, 0, 2)}, F=${cfCube.getColor(FacePosition.front, 2, 2)}, R=${cfCube.getColor(FacePosition.right, 2, 0)}');
    print('  edge: F=${cfCube.getColor(FacePosition.front, 1, 2)}, R=${cfCube.getColor(FacePosition.right, 1, 0)}');
    print('FL slot: D=${cfCube.getColor(FacePosition.down, 0, 0)}, F=${cfCube.getColor(FacePosition.front, 2, 0)}, L=${cfCube.getColor(FacePosition.left, 2, 2)}');
    print('  edge: F=${cfCube.getColor(FacePosition.front, 1, 0)}, L=${cfCube.getColor(FacePosition.left, 1, 2)}');
    print('BR slot: D=${cfCube.getColor(FacePosition.down, 2, 2)}, B=${cfCube.getColor(FacePosition.back, 2, 0)}, R=${cfCube.getColor(FacePosition.right, 2, 2)}');
    print('  edge: B=${cfCube.getColor(FacePosition.back, 1, 0)}, R=${cfCube.getColor(FacePosition.right, 1, 2)}');
    print('BL slot: D=${cfCube.getColor(FacePosition.down, 2, 0)}, B=${cfCube.getColor(FacePosition.back, 2, 2)}, L=${cfCube.getColor(FacePosition.left, 2, 0)}');
    print('  edge: B=${cfCube.getColor(FacePosition.back, 1, 2)}, L=${cfCube.getColor(FacePosition.left, 1, 0)}');

    // Check all D face corners
    print('\nD face corners:');
    print('(0,0)=${cfCube.getColor(FacePosition.down, 0, 0)} (0,2)=${cfCube.getColor(FacePosition.down, 0, 2)}');
    print('(2,0)=${cfCube.getColor(FacePosition.down, 2, 0)} (2,2)=${cfCube.getColor(FacePosition.down, 2, 2)}');
    print('All should be white!');
  });
}

void _applyMove(CubeModel cube, Move move) {
  final faceColors = cube.getFace(move.face);
  final rotated = _rotateMatrix(faceColors, move.direction);
  cube.setFace(move.face, rotated);
  _rotateAdjacent(cube, move.face, move.direction);
}

List<List<CubeColor>> _rotateMatrix(List<List<CubeColor>> matrix, MoveDirection direction) {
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

void _rotateAdjacent(CubeModel c, FacePosition face, MoveDirection direction) {
  final adj = _getAdjacentList(face);
  final rotations = switch (direction) {
    MoveDirection.clockwise => 3,
    MoveDirection.counterClockwise => 1,
    MoveDirection.double => 2,
  };
  for (int r = 0; r < rotations; r++) {
    final temp = <CubeColor>[];
    for (final pos in adj[0]) {
      temp.add(c.getColor(pos.$1, pos.$2, pos.$3));
    }
    for (int i = 0; i < 3; i++) {
      for (int j = 0; j < 3; j++) {
        final source = adj[i + 1][j];
        final destination = adj[i][j];
        c.setColor(destination.$1, destination.$2, destination.$3, c.getColor(source.$1, source.$2, source.$3));
      }
    }
    for (int j = 0; j < 3; j++) {
      final dest = adj[3][j];
      c.setColor(dest.$1, dest.$2, dest.$3, temp[j]);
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

void _printCube(CubeModel cube) {
  print('U:');
  for (int r = 0; r < 3; r++) {
    print('  ${cube.getColor(FacePosition.up, r, 0)} ${cube.getColor(FacePosition.up, r, 1)} ${cube.getColor(FacePosition.up, r, 2)}');
  }
  print('D:');
  for (int r = 0; r < 3; r++) {
    print('  ${cube.getColor(FacePosition.down, r, 0)} ${cube.getColor(FacePosition.down, r, 1)} ${cube.getColor(FacePosition.down, r, 2)}');
  }
}

void _printCFCube(CFCubeModel cube) {
  print('U (yellow):');
  for (int r = 0; r < 3; r++) {
    print('  ${cube.getColor(FacePosition.up, r, 0)} ${cube.getColor(FacePosition.up, r, 1)} ${cube.getColor(FacePosition.up, r, 2)}');
  }
  print('D (white):');
  for (int r = 0; r < 3; r++) {
    print('  ${cube.getColor(FacePosition.down, r, 0)} ${cube.getColor(FacePosition.down, r, 1)} ${cube.getColor(FacePosition.down, r, 2)}');
  }
  print('F (green): ${cube.getColor(FacePosition.front, 0, 0)} ${cube.getColor(FacePosition.front, 0, 1)} ${cube.getColor(FacePosition.front, 0, 2)}');
  print('           ${cube.getColor(FacePosition.front, 1, 0)} ${cube.getColor(FacePosition.front, 1, 1)} ${cube.getColor(FacePosition.front, 1, 2)}');
  print('           ${cube.getColor(FacePosition.front, 2, 0)} ${cube.getColor(FacePosition.front, 2, 1)} ${cube.getColor(FacePosition.front, 2, 2)}');
}
