import 'package:flutter_test/flutter_test.dart';
import 'package:rubix_solver/domain/models/cube_model.dart';
import 'package:rubix_solver/domain/models/cf_cube_model.dart';
import 'package:rubix_solver/domain/models/move.dart';
import 'package:rubix_solver/core/constants/cube_colors.dart';
import 'package:rubix_solver/domain/algorithms/cfop/cross_solver.dart';

void main() {
  test('Debug Cross solver', () {
    // Start with solved cube
    final cube = CubeModel.solved(3);

    // Simple scramble
    final scramble = "R U R' U'";
    for (final token in scramble.split(' ')) {
      final m = Move.fromNotation(token);
      _applyMove(cube, m);
    }

    print('Standard cube after scramble:');
    print('U center: ${cube.getColor(FacePosition.up, 1, 1)}');
    print('D center: ${cube.getColor(FacePosition.down, 1, 1)}');
    print('F center: ${cube.getColor(FacePosition.front, 1, 1)}');
    print('B center: ${cube.getColor(FacePosition.back, 1, 1)}');
    print('L center: ${cube.getColor(FacePosition.left, 1, 1)}');
    print('R center: ${cube.getColor(FacePosition.right, 1, 1)}');

    // Convert to CFOP cube
    final cfCube = CFCubeModel.fromStandard(cube);

    print('\nCFCube centers (should be Y/W/G/B/R/O):');
    print('U center: ${cfCube.getColor(FacePosition.up, 1, 1)} (want yellow)');
    print('D center: ${cfCube.getColor(FacePosition.down, 1, 1)} (want white)');
    print('F center: ${cfCube.getColor(FacePosition.front, 1, 1)} (want green)');
    print('B center: ${cfCube.getColor(FacePosition.back, 1, 1)} (want blue)');
    print('L center: ${cfCube.getColor(FacePosition.left, 1, 1)} (want red)');
    print('R center: ${cfCube.getColor(FacePosition.right, 1, 1)} (want orange)');

    // Check all 12 edges before cross
    print('\n--- All 12 edges before cross ---');
    _printAllEdges(cfCube);

    // Solve cross
    final crossSolver = CrossSolver();
    final crossMoves = crossSolver.solve(cfCube);
    print('\nCross moves (${crossMoves.length}): ${crossMoves.map((m) => m.notation).join(' ')}');

    // Check all 12 edges after cross
    print('\n--- All 12 edges after cross ---');
    _printAllEdges(cfCube);

    // Verify cross
    print('\n--- Cross verification ---');
    final dfOK = cfCube.getColor(FacePosition.down, 0, 1) == CubeColor.white &&
                 cfCube.getColor(FacePosition.front, 2, 1) == CubeColor.green;
    final drOK = cfCube.getColor(FacePosition.down, 1, 2) == CubeColor.white &&
                 cfCube.getColor(FacePosition.right, 2, 1) == CubeColor.orange;
    final dbOK = cfCube.getColor(FacePosition.down, 2, 1) == CubeColor.white &&
                 cfCube.getColor(FacePosition.back, 2, 1) == CubeColor.blue;
    final dlOK = cfCube.getColor(FacePosition.down, 1, 0) == CubeColor.white &&
                 cfCube.getColor(FacePosition.left, 2, 1) == CubeColor.red;

    print('DF: ${dfOK ? "OK" : "FAIL"} - D=${cfCube.getColor(FacePosition.down, 0, 1)}, F=${cfCube.getColor(FacePosition.front, 2, 1)}');
    print('DR: ${drOK ? "OK" : "FAIL"} - D=${cfCube.getColor(FacePosition.down, 1, 2)}, R=${cfCube.getColor(FacePosition.right, 2, 1)}');
    print('DB: ${dbOK ? "OK" : "FAIL"} - D=${cfCube.getColor(FacePosition.down, 2, 1)}, B=${cfCube.getColor(FacePosition.back, 2, 1)}');
    print('DL: ${dlOK ? "OK" : "FAIL"} - D=${cfCube.getColor(FacePosition.down, 1, 0)}, L=${cfCube.getColor(FacePosition.left, 2, 1)}');

    expect(dfOK && drOK && dbOK && dlOK, isTrue, reason: 'Cross should be solved');
  });
}

void _printAllEdges(CFCubeModel cube) {
  print('U layer:');
  print('  UF: U=${cube.getColor(FacePosition.up, 2, 1)}, F=${cube.getColor(FacePosition.front, 0, 1)}');
  print('  UR: U=${cube.getColor(FacePosition.up, 1, 2)}, R=${cube.getColor(FacePosition.right, 0, 1)}');
  print('  UB: U=${cube.getColor(FacePosition.up, 0, 1)}, B=${cube.getColor(FacePosition.back, 0, 1)}');
  print('  UL: U=${cube.getColor(FacePosition.up, 1, 0)}, L=${cube.getColor(FacePosition.left, 0, 1)}');
  print('Middle layer:');
  print('  FR: F=${cube.getColor(FacePosition.front, 1, 2)}, R=${cube.getColor(FacePosition.right, 1, 0)}');
  print('  FL: F=${cube.getColor(FacePosition.front, 1, 0)}, L=${cube.getColor(FacePosition.left, 1, 2)}');
  print('  BR: B=${cube.getColor(FacePosition.back, 1, 0)}, R=${cube.getColor(FacePosition.right, 1, 2)}');
  print('  BL: B=${cube.getColor(FacePosition.back, 1, 2)}, L=${cube.getColor(FacePosition.left, 1, 0)}');
  print('D layer:');
  print('  DF: D=${cube.getColor(FacePosition.down, 0, 1)}, F=${cube.getColor(FacePosition.front, 2, 1)}');
  print('  DR: D=${cube.getColor(FacePosition.down, 1, 2)}, R=${cube.getColor(FacePosition.right, 2, 1)}');
  print('  DB: D=${cube.getColor(FacePosition.down, 2, 1)}, B=${cube.getColor(FacePosition.back, 2, 1)}');
  print('  DL: D=${cube.getColor(FacePosition.down, 1, 0)}, L=${cube.getColor(FacePosition.left, 2, 1)}');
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
