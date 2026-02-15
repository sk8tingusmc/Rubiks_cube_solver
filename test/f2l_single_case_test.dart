import 'package:flutter_test/flutter_test.dart';
import 'package:rubix_solver/domain/models/cube_model.dart';
import 'package:rubix_solver/domain/models/cf_cube_model.dart';
import 'package:rubix_solver/domain/models/move.dart';
import 'package:rubix_solver/core/constants/cube_colors.dart';

/// Test individual F2L algorithms to verify they work correctly
void main() {
  test('Verify R U R\' inserts correctly after R U\' R\' extraction', () {
    // Create solved standard cube, then convert to CFOP
    final stdCube = CubeModel.solved(3);
    final cube = CFCubeModel.fromStandard(stdCube);

    print('=== Solved CFCube ===');
    _printFRSlot(cube);

    // Extract the FR pair using R U' R' - this is a common setup
    print('\n=== After R U\' R\' (extract pair to U layer) ===');
    _applyMoves(cube, "R U' R'");
    _printFRSlot(cube);
    _printUFRCorner(cube);
    _printAllUEdges(cube);

    // The pair should now be in U layer. Re-insert with R U R'
    print('\n=== After R U R\' (re-insert) ===');
    _applyMoves(cube, "R U R'");
    _printFRSlot(cube);

    // Check if slot is solved
    final fColor = CubeColor.green;
    final rColor = CubeColor.orange;
    final slotOK = _isSlotSolved(cube, fColor, rColor);
    print('\nFR slot solved: $slotOK');

    expect(slotOK, isTrue, reason: 'R U R\' should re-insert the pair after R U\' R\' extraction');
  });

  test('Debug: Trace R move effect on UFR corner', () {
    final stdCube = CubeModel.solved(3);
    final cube = CFCubeModel.fromStandard(stdCube);

    print('=== Before R ===');
    print('UFR corner: U(2,2)=${cube.getColor(FacePosition.up, 2, 2)}, '
          'F(0,2)=${cube.getColor(FacePosition.front, 0, 2)}, '
          'R(0,0)=${cube.getColor(FacePosition.right, 0, 0)}');
    print('DFR corner: D(0,2)=${cube.getColor(FacePosition.down, 0, 2)}, '
          'F(2,2)=${cube.getColor(FacePosition.front, 2, 2)}, '
          'R(2,0)=${cube.getColor(FacePosition.right, 2, 0)}');

    // Apply single R move
    _applyMoves(cube, "R");

    print('\n=== After R ===');
    print('UFR corner: U(2,2)=${cube.getColor(FacePosition.up, 2, 2)}, '
          'F(0,2)=${cube.getColor(FacePosition.front, 0, 2)}, '
          'R(0,0)=${cube.getColor(FacePosition.right, 0, 0)}');
    print('DFR corner: D(0,2)=${cube.getColor(FacePosition.down, 0, 2)}, '
          'F(2,2)=${cube.getColor(FacePosition.front, 2, 2)}, '
          'R(2,0)=${cube.getColor(FacePosition.right, 2, 0)}');

    // After R, the old UFR corner should now be at DFR
    // The stickers should have moved:
    // - What was at U(2,2) [yellow] should now be at F(2,2)
    // - What was at F(0,2) [green] should now be at D(0,2)
    // - What was at R(0,0) [orange] should now be at R(2,0)
    print('\nExpected after R:');
    print('DFR should have: D=green, F=yellow, R=orange (old UFR corner rotated)');
    print('Actual: D=${cube.getColor(FacePosition.down, 0, 2)}, '
          'F=${cube.getColor(FacePosition.front, 2, 2)}, '
          'R=${cube.getColor(FacePosition.right, 2, 0)}');

    // Verify
    expect(cube.getColor(FacePosition.down, 0, 2), equals(CubeColor.green),
        reason: 'After R, D(0,2) should have the old F(0,2) sticker which was green');
    expect(cube.getColor(FacePosition.front, 2, 2), equals(CubeColor.yellow),
        reason: 'After R, F(2,2) should have the old U(2,2) sticker which was yellow');
    expect(cube.getColor(FacePosition.right, 2, 0), equals(CubeColor.orange),
        reason: 'After R, R(2,0) should have the old R(0,0) sticker which was orange');
  });
}

void _applyMoves(CFCubeModel cube, String notation) {
  for (final token in notation.split(' ').where((s) => s.isNotEmpty)) {
    final move = Move.fromNotation(token);
    cube.applyMove(move);
  }
}

void _printFRSlot(CFCubeModel cube) {
  print('FR slot:');
  print('  Corner: D(0,2)=${cube.getColor(FacePosition.down, 0, 2)}, '
        'F(2,2)=${cube.getColor(FacePosition.front, 2, 2)}, '
        'R(2,0)=${cube.getColor(FacePosition.right, 2, 0)}');
  print('  Edge: F(1,2)=${cube.getColor(FacePosition.front, 1, 2)}, '
        'R(1,0)=${cube.getColor(FacePosition.right, 1, 0)}');
}

void _printUFRCorner(CFCubeModel cube) {
  final u = cube.getColor(FacePosition.up, 2, 2);
  final f = cube.getColor(FacePosition.front, 0, 2);
  final r = cube.getColor(FacePosition.right, 0, 0);
  print('UFR corner: U(2,2)=$u, F(0,2)=$f, R(0,0)=$r');
  if (u == CubeColor.white) print('  -> White is on U');
  else if (f == CubeColor.white) print('  -> White is on F');
  else if (r == CubeColor.white) print('  -> White is on R');
}

void _printAllUEdges(CFCubeModel cube) {
  print('U layer edges:');
  print('  UF: U=${cube.getColor(FacePosition.up, 2, 1)}, F=${cube.getColor(FacePosition.front, 0, 1)}');
  print('  UR: U=${cube.getColor(FacePosition.up, 1, 2)}, R=${cube.getColor(FacePosition.right, 0, 1)}');
  print('  UB: U=${cube.getColor(FacePosition.up, 0, 1)}, B=${cube.getColor(FacePosition.back, 0, 1)}');
  print('  UL: U=${cube.getColor(FacePosition.up, 1, 0)}, L=${cube.getColor(FacePosition.left, 0, 1)}');
}

bool _isSlotSolved(CFCubeModel cube, CubeColor fColor, CubeColor rColor) {
  return cube.getColor(FacePosition.down, 0, 2) == CubeColor.white &&
         cube.getColor(FacePosition.front, 2, 2) == fColor &&
         cube.getColor(FacePosition.right, 2, 0) == rColor &&
         cube.getColor(FacePosition.front, 1, 2) == fColor &&
         cube.getColor(FacePosition.right, 1, 0) == rColor;
}
