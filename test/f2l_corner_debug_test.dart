import 'package:flutter_test/flutter_test.dart';
import 'package:rubix_solver/domain/models/cube_model.dart';
import 'package:rubix_solver/domain/models/cf_cube_model.dart';
import 'package:rubix_solver/domain/models/move.dart';
import 'package:rubix_solver/core/constants/cube_colors.dart';
import 'package:rubix_solver/domain/algorithms/cfop/cross_solver.dart';

void main() {
  test('Debug _findCorner after y rotation', () {
    // Setup: same as f2l_debug_test
    final cube = CubeModel.solved(3);
    final scramble = "R U R' U'";
    for (final token in scramble.split(' ')) {
      final m = Move.fromNotation(token);
      _applyMove(cube, m);
    }

    final cfCube = CFCubeModel.fromStandard(cube);

    // Solve cross
    final crossSolver = CrossSolver();
    crossSolver.solve(cfCube);

    print('=== After Cross, Slot 0 ===');
    print('Centers: F=${cfCube.getColor(FacePosition.front, 1, 1)}, R=${cfCube.getColor(FacePosition.right, 1, 1)}');
    print('Looking for: white-green-orange corner');
    _printAllUCorners(cfCube);
    final loc0 = _findCornerVerbose(cfCube, CubeColor.green, CubeColor.orange);
    print('_findCorner returned: $loc0');

    // Slot 0 should be solved already
    print('\nSlot 0 FR: D=${cfCube.getColor(FacePosition.down, 0, 2)}, F=${cfCube.getColor(FacePosition.front, 2, 2)}, R=${cfCube.getColor(FacePosition.right, 2, 0)}');

    // Apply y rotation (same as F2L solver does)
    print('\n=== Y Rotation ===');
    cfCube.applyYRotation(MoveDirection.clockwise);

    print('Centers after y: F=${cfCube.getColor(FacePosition.front, 1, 1)}, R=${cfCube.getColor(FacePosition.right, 1, 1)}');
    print('Looking for: white-orange-blue corner');
    _printAllUCorners(cfCube);
    final loc1 = _findCornerVerbose(cfCube, CubeColor.orange, CubeColor.blue);
    print('_findCorner returned: $loc1');

    if (loc1 != null && loc1.startsWith('U')) {
      print('\n=== Moving corner from $loc1 to UFR ===');

      // Apply the corrected move
      switch (loc1) {
        case 'UFL': _applyMovesCF(cfCube, "U'"); break;
        case 'UBL': _applyMovesCF(cfCube, "U2"); break;
        case 'UBR': _applyMovesCF(cfCube, "U"); break;
      }

      print('U layer corners after move:');
      _printAllUCorners(cfCube);

      final ufrU = cfCube.getColor(FacePosition.up, 2, 2);
      final ufrF = cfCube.getColor(FacePosition.front, 0, 2);
      final ufrR = cfCube.getColor(FacePosition.right, 0, 0);
      print('\nUFR after move: U=$ufrU, F=$ufrF, R=$ufrR');

      final hasWhite = ufrU == CubeColor.white || ufrF == CubeColor.white || ufrR == CubeColor.white;
      print('Contains white: $hasWhite');

      if (!hasWhite) {
        print('\nERROR: Corner at UFR does not contain white!');
        print('The white-orange-blue corner must be elsewhere.');
        print('Let me search again:');
        final newLoc = _findCornerVerbose(cfCube, CubeColor.orange, CubeColor.blue);
        print('New location: $newLoc');
      }
    }
  });
}

void _printAllUCorners(CFCubeModel cube) {
  print('U layer corners:');
  print('  UFR: U=${cube.getColor(FacePosition.up, 2, 2)}, F=${cube.getColor(FacePosition.front, 0, 2)}, R=${cube.getColor(FacePosition.right, 0, 0)}');
  print('  UFL: U=${cube.getColor(FacePosition.up, 2, 0)}, F=${cube.getColor(FacePosition.front, 0, 0)}, L=${cube.getColor(FacePosition.left, 0, 2)}');
  print('  UBR: U=${cube.getColor(FacePosition.up, 0, 2)}, B=${cube.getColor(FacePosition.back, 0, 0)}, R=${cube.getColor(FacePosition.right, 0, 2)}');
  print('  UBL: U=${cube.getColor(FacePosition.up, 0, 0)}, B=${cube.getColor(FacePosition.back, 0, 2)}, L=${cube.getColor(FacePosition.left, 0, 0)}');
}

String? _findCornerVerbose(CFCubeModel cube, CubeColor fColor, CubeColor rColor) {
  final corners = [
    ('UFR', FacePosition.up, 2, 2, FacePosition.front, 0, 2, FacePosition.right, 0, 0),
    ('UFL', FacePosition.up, 2, 0, FacePosition.front, 0, 0, FacePosition.left, 0, 2),
    ('UBR', FacePosition.up, 0, 2, FacePosition.back, 0, 0, FacePosition.right, 0, 2),
    ('UBL', FacePosition.up, 0, 0, FacePosition.back, 0, 2, FacePosition.left, 0, 0),
    ('DFR', FacePosition.down, 0, 2, FacePosition.front, 2, 2, FacePosition.right, 2, 0),
    ('DFL', FacePosition.down, 0, 0, FacePosition.front, 2, 0, FacePosition.left, 2, 2),
    ('DBR', FacePosition.down, 2, 2, FacePosition.back, 2, 0, FacePosition.right, 2, 2),
    ('DBL', FacePosition.down, 2, 0, FacePosition.back, 2, 2, FacePosition.left, 2, 0),
  ];

  print('Searching for corner with: white, $fColor, $rColor');
  for (final c in corners) {
    final c1 = cube.getColor(c.$2, c.$3, c.$4);
    final c2 = cube.getColor(c.$5, c.$6, c.$7);
    final c3 = cube.getColor(c.$8, c.$9, c.$10);
    final colors = {c1, c2, c3};
    final match = colors.contains(CubeColor.white) && colors.contains(fColor) && colors.contains(rColor);
    if (match) {
      print('  ${c.$1}: {$c1, $c2, $c3} -> MATCH!');
      return c.$1;
    }
  }
  return null;
}

void _applyMove(CubeModel cube, Move move) {
  final faceColors = cube.getFace(move.face);
  final rotated = _rotateMatrix(faceColors, move.direction);
  cube.setFace(move.face, rotated);
  _rotateAdjacent(cube, move.face, move.direction);
}

void _applyMovesCF(CFCubeModel cube, String notation) {
  for (final token in notation.split(' ').where((s) => s.isNotEmpty)) {
    cube.applyMove(Move.fromNotation(token));
  }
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
