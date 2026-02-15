import 'package:flutter_test/flutter_test.dart';
import 'package:rubix_solver/domain/models/cube_model.dart';
import 'package:rubix_solver/domain/models/cf_cube_model.dart';
import 'package:rubix_solver/domain/models/move.dart';
import 'package:rubix_solver/core/constants/cube_colors.dart';
import 'package:rubix_solver/domain/algorithms/cfop/cross_solver.dart';
import 'package:rubix_solver/domain/algorithms/cfop/f2l_solver.dart';
import 'package:rubix_solver/domain/algorithms/cfop/oll_solver.dart';
import 'package:rubix_solver/domain/algorithms/cfop/pll_solver.dart';

void main() {
  test('Debug each CFOP step for R U R\' U\' scramble', () {
    final cube = CubeModel.solved(3);
    _applyScramble(cube, "R U R' U'");

    final cfCube = CFCubeModel.fromStandard(cube);

    print('=== Initial State (After Scramble) ===');
    _printCubeState(cfCube);

    // Cross
    print('\n=== Solving Cross ===');
    final crossSolver = CrossSolver();
    final crossMoves = crossSolver.solve(cfCube);
    print('Cross moves (${crossMoves.length}): ${crossMoves.map((m) => m.notation).join(" ")}');
    _printCrossState(cfCube);
    print('Cross solved: ${_isCrossSolved(cfCube)}');

    // F2L
    print('\n=== Solving F2L ===');
    final f2lSolver = F2LSolver();
    final f2lMoves = f2lSolver.solve(cfCube);
    print('F2L moves (${f2lMoves.length}): ${f2lMoves.map((m) => m.notation).join(" ")}');
    print('F2L solved: ${_isF2LSolved(cfCube)}');
    _printF2LState(cfCube);

    // OLL
    print('\n=== Before OLL ===');
    _printTopLayer(cfCube);

    final ollSolver = OLLSolver();
    final ollMoves = ollSolver.solve(cfCube);
    print('OLL moves (${ollMoves.length}): ${ollMoves.map((m) => m.notation).join(" ")}');

    print('\n=== After OLL ===');
    _printTopLayer(cfCube);
    print('OLL solved (top is yellow): ${_isOLLSolved(cfCube)}');

    // PLL
    print('\n=== Before PLL ===');
    _printTopLayerPermutation(cfCube);

    final pllSolver = PLLSolver();
    final pllMoves = pllSolver.solve(cfCube);
    print('PLL moves (${pllMoves.length}): ${pllMoves.map((m) => m.notation).join(" ")}');

    print('\n=== After PLL ===');
    _printTopLayerPermutation(cfCube);

    print('\n=== Final State ===');
    _printCubeState(cfCube);
    print('Cube solved: ${_isCubeSolved(cfCube)}');
  });

  test('Debug F2L slot by slot', () {
    final cube = CubeModel.solved(3);
    _applyScramble(cube, "R U R' U'");

    final cfCube = CFCubeModel.fromStandard(cube);

    // Solve cross first
    CrossSolver().solve(cfCube);
    print('After cross, checking slots:');
    _printAllSlots(cfCube);

    // Now apply F2L manually step by step
    print('\n=== Solving F2L manually ===');
    final f2lSolver = F2LSolver();
    final f2lMoves = f2lSolver.solve(cfCube);

    print('Total F2L moves: ${f2lMoves.length}');
    _printAllSlots(cfCube);
  });
}

void _applyScramble(CubeModel cube, String scramble) {
  for (final token in scramble.split(' ').where((s) => s.isNotEmpty)) {
    final move = Move.fromNotation(token);
    _applyMove(cube, move);
  }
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

void _printCubeState(CFCubeModel cube) {
  print('U (Yellow): ${_faceStr(cube, FacePosition.up)}');
  print('D (White):  ${_faceStr(cube, FacePosition.down)}');
  print('F (Green):  ${_faceStr(cube, FacePosition.front)}');
  print('B (Blue):   ${_faceStr(cube, FacePosition.back)}');
  print('L (Orange): ${_faceStr(cube, FacePosition.left)}');
  print('R (Red):    ${_faceStr(cube, FacePosition.right)}');
}

String _faceStr(CFCubeModel cube, FacePosition face) {
  String colorChar(CubeColor c) {
    return switch (c) {
      CubeColor.white => 'W',
      CubeColor.yellow => 'Y',
      CubeColor.green => 'G',
      CubeColor.blue => 'B',
      CubeColor.orange => 'O',
      CubeColor.red => 'R',
    };
  }

  final rows = <String>[];
  for (int r = 0; r < 3; r++) {
    final row = <String>[];
    for (int c = 0; c < 3; c++) {
      row.add(colorChar(cube.getColor(face, r, c)));
    }
    rows.add(row.join(''));
  }
  return rows.join('|');
}

void _printCrossState(CFCubeModel cube) {
  print('Cross edges:');
  print('  DF: D=${cube.getColor(FacePosition.down, 0, 1)}, F=${cube.getColor(FacePosition.front, 2, 1)}');
  print('  DR: D=${cube.getColor(FacePosition.down, 1, 2)}, R=${cube.getColor(FacePosition.right, 2, 1)}');
  print('  DB: D=${cube.getColor(FacePosition.down, 2, 1)}, B=${cube.getColor(FacePosition.back, 2, 1)}');
  print('  DL: D=${cube.getColor(FacePosition.down, 1, 0)}, L=${cube.getColor(FacePosition.left, 2, 1)}');
}

bool _isCrossSolved(CFCubeModel cube) {
  return cube.getColor(FacePosition.down, 0, 1) == CubeColor.white &&
         cube.getColor(FacePosition.down, 1, 2) == CubeColor.white &&
         cube.getColor(FacePosition.down, 2, 1) == CubeColor.white &&
         cube.getColor(FacePosition.down, 1, 0) == CubeColor.white &&
         cube.getColor(FacePosition.front, 2, 1) == CubeColor.green &&
         cube.getColor(FacePosition.right, 2, 1) == CubeColor.orange &&
         cube.getColor(FacePosition.back, 2, 1) == CubeColor.blue &&
         cube.getColor(FacePosition.left, 2, 1) == CubeColor.red;
}

void _printF2LState(CFCubeModel cube) {
  print('F2L slots (should all be correct colors):');
  _printAllSlots(cube);
}

void _printAllSlots(CFCubeModel cube) {
  // FR slot: green-orange
  print('  FR (G-O): D=${cube.getColor(FacePosition.down, 0, 2)}, '
        'F=${cube.getColor(FacePosition.front, 2, 2)}, R=${cube.getColor(FacePosition.right, 2, 0)}, '
        'edge F=${cube.getColor(FacePosition.front, 1, 2)}, R=${cube.getColor(FacePosition.right, 1, 0)}');

  // FL slot: green-red
  print('  FL (G-R): D=${cube.getColor(FacePosition.down, 0, 0)}, '
        'F=${cube.getColor(FacePosition.front, 2, 0)}, L=${cube.getColor(FacePosition.left, 2, 2)}, '
        'edge F=${cube.getColor(FacePosition.front, 1, 0)}, L=${cube.getColor(FacePosition.left, 1, 2)}');

  // BR slot: blue-orange
  print('  BR (B-O): D=${cube.getColor(FacePosition.down, 2, 2)}, '
        'B=${cube.getColor(FacePosition.back, 2, 0)}, R=${cube.getColor(FacePosition.right, 2, 2)}, '
        'edge B=${cube.getColor(FacePosition.back, 1, 0)}, R=${cube.getColor(FacePosition.right, 1, 2)}');

  // BL slot: blue-red
  print('  BL (B-R): D=${cube.getColor(FacePosition.down, 2, 0)}, '
        'B=${cube.getColor(FacePosition.back, 2, 2)}, L=${cube.getColor(FacePosition.left, 2, 0)}, '
        'edge B=${cube.getColor(FacePosition.back, 1, 2)}, L=${cube.getColor(FacePosition.left, 1, 0)}');
}

bool _isF2LSolved(CFCubeModel cube) {
  // Check all 4 F2L slots
  // FR: white on D, green on F, orange on R
  bool fr = cube.getColor(FacePosition.down, 0, 2) == CubeColor.white &&
            cube.getColor(FacePosition.front, 2, 2) == CubeColor.green &&
            cube.getColor(FacePosition.right, 2, 0) == CubeColor.orange &&
            cube.getColor(FacePosition.front, 1, 2) == CubeColor.green &&
            cube.getColor(FacePosition.right, 1, 0) == CubeColor.orange;

  // FL: white on D, green on F, red on L
  bool fl = cube.getColor(FacePosition.down, 0, 0) == CubeColor.white &&
            cube.getColor(FacePosition.front, 2, 0) == CubeColor.green &&
            cube.getColor(FacePosition.left, 2, 2) == CubeColor.red &&
            cube.getColor(FacePosition.front, 1, 0) == CubeColor.green &&
            cube.getColor(FacePosition.left, 1, 2) == CubeColor.red;

  // BR: white on D, blue on B, orange on R
  bool br = cube.getColor(FacePosition.down, 2, 2) == CubeColor.white &&
            cube.getColor(FacePosition.back, 2, 0) == CubeColor.blue &&
            cube.getColor(FacePosition.right, 2, 2) == CubeColor.orange &&
            cube.getColor(FacePosition.back, 1, 0) == CubeColor.blue &&
            cube.getColor(FacePosition.right, 1, 2) == CubeColor.orange;

  // BL: white on D, blue on B, red on L
  bool bl = cube.getColor(FacePosition.down, 2, 0) == CubeColor.white &&
            cube.getColor(FacePosition.back, 2, 2) == CubeColor.blue &&
            cube.getColor(FacePosition.left, 2, 0) == CubeColor.red &&
            cube.getColor(FacePosition.back, 1, 2) == CubeColor.blue &&
            cube.getColor(FacePosition.left, 1, 0) == CubeColor.red;

  print('  FR: $fr, FL: $fl, BR: $br, BL: $bl');
  return fr && fl && br && bl;
}

void _printTopLayer(CFCubeModel cube) {
  print('Top face (U):');
  for (int r = 0; r < 3; r++) {
    final row = <String>[];
    for (int c = 0; c < 3; c++) {
      final color = cube.getColor(FacePosition.up, r, c);
      row.add(color == CubeColor.yellow ? 'Y' : '.');
    }
    print('  ${row.join(' ')}');
  }
}

bool _isOLLSolved(CFCubeModel cube) {
  for (int r = 0; r < 3; r++) {
    for (int c = 0; c < 3; c++) {
      if (cube.getColor(FacePosition.up, r, c) != CubeColor.yellow) {
        return false;
      }
    }
  }
  return true;
}

void _printTopLayerPermutation(CFCubeModel cube) {
  print('Top layer permutation:');
  print('  F: ${cube.getColor(FacePosition.front, 0, 0)} ${cube.getColor(FacePosition.front, 0, 1)} ${cube.getColor(FacePosition.front, 0, 2)}');
  print('  R: ${cube.getColor(FacePosition.right, 0, 0)} ${cube.getColor(FacePosition.right, 0, 1)} ${cube.getColor(FacePosition.right, 0, 2)}');
  print('  B: ${cube.getColor(FacePosition.back, 0, 0)} ${cube.getColor(FacePosition.back, 0, 1)} ${cube.getColor(FacePosition.back, 0, 2)}');
  print('  L: ${cube.getColor(FacePosition.left, 0, 0)} ${cube.getColor(FacePosition.left, 0, 1)} ${cube.getColor(FacePosition.left, 0, 2)}');
}

bool _isCubeSolved(CFCubeModel cube) {
  // Check each face is uniform
  for (final face in FacePosition.values) {
    final expected = cube.getColor(face, 1, 1); // center
    for (int r = 0; r < 3; r++) {
      for (int c = 0; c < 3; c++) {
        if (cube.getColor(face, r, c) != expected) {
          return false;
        }
      }
    }
  }
  return true;
}
