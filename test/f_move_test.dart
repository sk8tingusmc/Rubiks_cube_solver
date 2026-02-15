import 'package:flutter_test/flutter_test.dart';
import 'package:rubix_solver/domain/models/cube_model.dart';
import 'package:rubix_solver/domain/models/cf_cube_model.dart';
import 'package:rubix_solver/domain/models/move.dart';
import 'package:rubix_solver/core/constants/cube_colors.dart';

void main() {
  test('Verify F move behavior', () {
    final stdCube = CubeModel.solved(3);
    final cube = CFCubeModel.fromStandard(stdCube);

    print('=== Solved CFOP cube ===');
    print('UFR: U=${cube.getColor(FacePosition.up, 2, 2)}, F=${cube.getColor(FacePosition.front, 0, 2)}, R=${cube.getColor(FacePosition.right, 0, 0)}');
    print('UFL: U=${cube.getColor(FacePosition.up, 2, 0)}, F=${cube.getColor(FacePosition.front, 0, 0)}, L=${cube.getColor(FacePosition.left, 0, 2)}');
    print('DFR: D=${cube.getColor(FacePosition.down, 0, 2)}, F=${cube.getColor(FacePosition.front, 2, 2)}, R=${cube.getColor(FacePosition.right, 2, 0)}');
    print('DFL: D=${cube.getColor(FacePosition.down, 0, 0)}, F=${cube.getColor(FacePosition.front, 2, 0)}, L=${cube.getColor(FacePosition.left, 2, 2)}');

    // Apply F move
    cube.applyMove(Move.fromNotation('F'));

    print('\n=== After F move ===');
    print('UFR: U=${cube.getColor(FacePosition.up, 2, 2)}, F=${cube.getColor(FacePosition.front, 0, 2)}, R=${cube.getColor(FacePosition.right, 0, 0)}');
    print('UFL: U=${cube.getColor(FacePosition.up, 2, 0)}, F=${cube.getColor(FacePosition.front, 0, 0)}, L=${cube.getColor(FacePosition.left, 0, 2)}');
    print('DFR: D=${cube.getColor(FacePosition.down, 0, 2)}, F=${cube.getColor(FacePosition.front, 2, 2)}, R=${cube.getColor(FacePosition.right, 2, 0)}');
    print('DFL: D=${cube.getColor(FacePosition.down, 0, 0)}, F=${cube.getColor(FacePosition.front, 2, 0)}, L=${cube.getColor(FacePosition.left, 2, 2)}');

    // F should cycle: UFL -> UFR -> DFR -> DFL -> UFL (for corners on F face)
    // The U row of F face also shifts
  });

  test('Verify F\' U\' F insertion works', () {
    final stdCube = CubeModel.solved(3);
    final cube = CFCubeModel.fromStandard(stdCube);

    // Setup: Apply R U' R' to extract FR pair
    // Then we have corner at UFL, edge at UF
    // Then F' U' F should insert to FL slot (not FR!)

    print('=== Solved CFOP cube FR slot ===');
    print('DFR: D=${cube.getColor(FacePosition.down, 0, 2)}, F=${cube.getColor(FacePosition.front, 2, 2)}, R=${cube.getColor(FacePosition.right, 2, 0)}');
    print('FR edge: F=${cube.getColor(FacePosition.front, 1, 2)}, R=${cube.getColor(FacePosition.right, 1, 0)}');

    // Extract FR pair
    _applyMoves(cube, "R U' R'");

    print('\n=== After R U\' R\' ===');
    print('Corner location:');
    print('UFR: U=${cube.getColor(FacePosition.up, 2, 2)}, F=${cube.getColor(FacePosition.front, 0, 2)}, R=${cube.getColor(FacePosition.right, 0, 0)}');
    print('UFL: U=${cube.getColor(FacePosition.up, 2, 0)}, F=${cube.getColor(FacePosition.front, 0, 0)}, L=${cube.getColor(FacePosition.left, 0, 2)}');
    print('Edge location:');
    print('UF: U=${cube.getColor(FacePosition.up, 2, 1)}, F=${cube.getColor(FacePosition.front, 0, 1)}');
    print('UR: U=${cube.getColor(FacePosition.up, 1, 2)}, R=${cube.getColor(FacePosition.right, 0, 1)}');

    // Now apply F' U' F
    _applyMoves(cube, "F' U' F");

    print('\n=== After F\' U\' F ===');
    print('FR slot: D=${cube.getColor(FacePosition.down, 0, 2)}, F=${cube.getColor(FacePosition.front, 2, 2)}, R=${cube.getColor(FacePosition.right, 2, 0)}');
    print('FL slot: D=${cube.getColor(FacePosition.down, 0, 0)}, F=${cube.getColor(FacePosition.front, 2, 0)}, L=${cube.getColor(FacePosition.left, 2, 2)}');
    print('FR edge: F=${cube.getColor(FacePosition.front, 1, 2)}, R=${cube.getColor(FacePosition.right, 1, 0)}');
    print('FL edge: F=${cube.getColor(FacePosition.front, 1, 0)}, L=${cube.getColor(FacePosition.left, 1, 2)}');

    // F' U' F inserts to FL, not FR!
  });

  test('Test R U R\' re-insert after R U\' R\' extract', () {
    final stdCube = CubeModel.solved(3);
    final cube = CFCubeModel.fromStandard(stdCube);

    final fColor = CubeColor.green;
    final rColor = CubeColor.orange;

    print('=== Before extract ===');
    print('FR slot solved: ${_isSlotSolved(cube, fColor, rColor)}');

    _applyMoves(cube, "R U' R'");

    print('\n=== After R U\' R\' ===');
    print('FR slot solved: ${_isSlotSolved(cube, fColor, rColor)}');
    print('Corner at UFL: U=${cube.getColor(FacePosition.up, 2, 0)}, F=${cube.getColor(FacePosition.front, 0, 0)}, L=${cube.getColor(FacePosition.left, 0, 2)}');
    print('Edge at UF: U=${cube.getColor(FacePosition.up, 2, 1)}, F=${cube.getColor(FacePosition.front, 0, 1)}');

    _applyMoves(cube, "R U R'");

    print('\n=== After R U R\' ===');
    print('FR slot solved: ${_isSlotSolved(cube, fColor, rColor)}');
    print('DFR: D=${cube.getColor(FacePosition.down, 0, 2)}, F=${cube.getColor(FacePosition.front, 2, 2)}, R=${cube.getColor(FacePosition.right, 2, 0)}');
    print('FR edge: F=${cube.getColor(FacePosition.front, 1, 2)}, R=${cube.getColor(FacePosition.right, 1, 0)}');

    expect(_isSlotSolved(cube, fColor, rColor), isTrue);
  });
}

void _applyMoves(CFCubeModel cube, String notation) {
  for (final token in notation.split(' ').where((s) => s.isNotEmpty)) {
    cube.applyMove(Move.fromNotation(token));
  }
}

bool _isSlotSolved(CFCubeModel cube, CubeColor fColor, CubeColor rColor) {
  return cube.getColor(FacePosition.down, 0, 2) == CubeColor.white &&
         cube.getColor(FacePosition.front, 2, 2) == fColor &&
         cube.getColor(FacePosition.right, 2, 0) == rColor &&
         cube.getColor(FacePosition.front, 1, 2) == fColor &&
         cube.getColor(FacePosition.right, 1, 0) == rColor;
}
