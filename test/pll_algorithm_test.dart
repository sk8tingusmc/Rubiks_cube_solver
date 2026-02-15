import 'package:flutter_test/flutter_test.dart';
import 'package:rubix_solver/domain/models/cube_model.dart';
import 'package:rubix_solver/domain/models/cf_cube_model.dart';
import 'package:rubix_solver/domain/models/move.dart';
import 'package:rubix_solver/core/constants/cube_colors.dart';

/// Test PLL algorithms work with our cube model
void main() {
  test('T-perm swaps correct corners', () {
    final cube = _solvedCube();

    print('=== Before T-perm ===');
    _printTopRow(cube);

    // T-perm should swap UFR-UBR corners and UF-UR edges
    _apply(cube, "R U R' U' R' F R2 U' R' U' R U R' F'");

    print('\n=== After T-perm ===');
    _printTopRow(cube);

    // Apply T-perm again to restore
    _apply(cube, "R U R' U' R' F R2 U' R' U' R U R' F'");

    print('\n=== After T-perm twice (should be restored) ===');
    _printTopRow(cube);
    expect(_isSolved(cube), isTrue);
  });

  test('Ua-perm cycles edges correctly', () {
    final cube = _solvedCube();

    print('=== Before Ua-perm ===');
    _printTopRow(cube);

    // Ua-perm: 3-edge cycle
    _apply(cube, "R U' R U R U R U' R' U' R2");

    print('\n=== After Ua-perm ===');
    _printTopRow(cube);

    // Apply Ua-perm twice more to restore (3 times = identity for 3-cycle)
    _apply(cube, "R U' R U R U R U' R' U' R2");
    _apply(cube, "R U' R U R U R U' R' U' R2");

    print('\n=== After Ua-perm three times (should be restored) ===');
    _printTopRow(cube);
    expect(_isSolved(cube), isTrue);
  });

  test('Ub-perm cycles edges correctly', () {
    final cube = _solvedCube();

    print('=== Before Ub-perm ===');
    _printTopRow(cube);

    // Ub-perm: 3-edge cycle (opposite direction)
    _apply(cube, "R2 U R U R' U' R' U' R' U R'");

    print('\n=== After Ub-perm ===');
    _printTopRow(cube);

    // Apply Ub-perm twice more to restore
    _apply(cube, "R2 U R U R' U' R' U' R' U R'");
    _apply(cube, "R2 U R U R' U' R' U' R' U R'");

    print('\n=== After Ub-perm three times (should be restored) ===');
    _printTopRow(cube);
    expect(_isSolved(cube), isTrue);
  });

  test('Test edge identification for U-perm', () {
    final cube = _solvedCube();

    // Apply Ua-perm to create a 3-edge-cycle case
    _apply(cube, "R U' R U R U R U' R' U' R2");

    print('=== After Ua-perm (should have edge cycle) ===');
    _printTopRow(cube);

    // Check which edges are solved
    final fCenter = cube.getColor(FacePosition.front, 1, 1);
    final rCenter = cube.getColor(FacePosition.right, 1, 1);
    final bCenter = cube.getColor(FacePosition.back, 1, 1);
    final lCenter = cube.getColor(FacePosition.left, 1, 1);

    final fEdge = cube.getColor(FacePosition.front, 0, 1);
    final rEdge = cube.getColor(FacePosition.right, 0, 1);
    final bEdge = cube.getColor(FacePosition.back, 0, 1);
    final lEdge = cube.getColor(FacePosition.left, 0, 1);

    print('Edges: F=$fEdge (center=$fCenter), R=$rEdge (center=$rCenter), B=$bEdge (center=$bCenter), L=$lEdge (center=$lCenter)');

    // Count solved edges
    int solved = 0;
    if (fEdge == fCenter) solved++;
    if (rEdge == rCenter) solved++;
    if (bEdge == bCenter) solved++;
    if (lEdge == lCenter) solved++;

    print('Solved edge count: $solved (should be 1 for Ua/Ub case)');
  });
}

CFCubeModel _solvedCube() {
  return CFCubeModel.fromStandard(CubeModel.solved(3));
}

void _apply(CFCubeModel cube, String notation) {
  for (final token in notation.split(' ').where((s) => s.isNotEmpty)) {
    cube.applyMove(Move.fromNotation(token));
  }
}

void _printTopRow(CFCubeModel cube) {
  print('Top rows:');
  print('  F: ${cube.getColor(FacePosition.front, 0, 0)} ${cube.getColor(FacePosition.front, 0, 1)} ${cube.getColor(FacePosition.front, 0, 2)}');
  print('  R: ${cube.getColor(FacePosition.right, 0, 0)} ${cube.getColor(FacePosition.right, 0, 1)} ${cube.getColor(FacePosition.right, 0, 2)}');
  print('  B: ${cube.getColor(FacePosition.back, 0, 0)} ${cube.getColor(FacePosition.back, 0, 1)} ${cube.getColor(FacePosition.back, 0, 2)}');
  print('  L: ${cube.getColor(FacePosition.left, 0, 0)} ${cube.getColor(FacePosition.left, 0, 1)} ${cube.getColor(FacePosition.left, 0, 2)}');
}

bool _isSolved(CFCubeModel cube) {
  for (final face in FacePosition.values) {
    final center = cube.getColor(face, 1, 1);
    for (int r = 0; r < 3; r++) {
      for (int c = 0; c < 3; c++) {
        if (cube.getColor(face, r, c) != center) return false;
      }
    }
  }
  return true;
}
