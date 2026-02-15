import 'package:flutter_test/flutter_test.dart';
import 'package:rubix_solver/domain/models/cube_model.dart';
import 'package:rubix_solver/domain/models/cf_cube_model.dart';
import 'package:rubix_solver/domain/models/move.dart';
import 'package:rubix_solver/core/constants/cube_colors.dart';

/// Test and verify F2L algorithms empirically
/// These must work with our specific cube model
void main() {
  group('Verify basic F2L algorithms', () {
    test('R U R\' inserts corner+edge pair', () {
      // Start solved, extract with R U' R', then re-insert with R U R'
      final cube = _solvedCube();
      expect(_isFRSolved(cube), isTrue);

      _apply(cube, "R U' R'");  // Extract
      expect(_isFRSolved(cube), isFalse);

      _apply(cube, "R U R'");   // Re-insert
      expect(_isFRSolved(cube), isTrue, reason: 'R U R\' should re-insert pair');
    });

    test('Find algorithm that works when corner at UFR with white on U', () {
      // Start solved, disrupt FR slot
      final cube = _solvedCube();
      _apply(cube, "R U2 R'");  // Extract corner to UFR with white on U

      print('After R U2 R\':');
      _printFRSlot(cube);
      _printUFRCorner(cube);
      expect(_isFRSolved(cube), isFalse);

      // Try different re-inserts
      final testCube1 = _copy(cube);
      _apply(testCube1, "R U R' U' R U' R' U2 R U' R'");  // Common pattern for white-on-U
      print('After R U R\' U\' R U\' R\' U2 R U\' R\':');
      _printFRSlot(testCube1);
      print('FR solved: ${_isFRSolved(testCube1)}');

      final testCube2 = _copy(cube);
      _apply(testCube2, "R U' R' U R U2 R' U R U' R'");
      print('After R U\' R\' U R U2 R\' U R U\' R\':');
      _printFRSlot(testCube2);
      print('FR solved: ${_isFRSolved(testCube2)}');

      // The classic: when white on U, do R U2 R' U' R U R'
      final testCube3 = _copy(cube);
      _apply(testCube3, "R U2 R' U' R U R'");
      print('After R U2 R\' U\' R U R\':');
      _printFRSlot(testCube3);
      print('FR solved: ${_isFRSolved(testCube3)}');
    });

    test('Find algorithm that works when corner at UFR with white on F', () {
      final cube = _solvedCube();
      _apply(cube, "R U R'");  // Extract corner, white should be on different face

      print('After R U R\' (extract):');
      _printFRSlot(cube);
      _printUFRCorner(cube);
      print('FR solved: ${_isFRSolved(cube)}');

      // Try to re-insert
      final testCube1 = _copy(cube);
      _apply(testCube1, "U' R U' R' U R U R'");
      print('After U\' R U\' R\' U R U R\':');
      _printFRSlot(testCube1);
      print('FR solved: ${_isFRSolved(testCube1)}');
    });

    test('Full F2L pair cycle: extract and reinsert', () {
      final cube = _solvedCube();
      expect(_isFRSolved(cube), isTrue);

      // Various extract + insert sequences to find working ones
      print('=== Testing R U\' R\' extract ===');
      _apply(cube, "R U' R'");
      _printState(cube);

      print('\n=== Re-insert with R U R\' ===');
      _apply(cube, "R U R'");
      _printState(cube);
      print('FR solved after R U R\': ${_isFRSolved(cube)}');
      expect(_isFRSolved(cube), isTrue);
    });

    test('Verify U move direction for positioning', () {
      final cube = _solvedCube();
      _apply(cube, "R U' R'");  // Extract to get corner in U layer

      print('=== After extraction R U\' R\' ===');
      print('UFR: ${_cornerStr(cube, "UFR")}');
      print('UFL: ${_cornerStr(cube, "UFL")}');
      print('UBR: ${_cornerStr(cube, "UBR")}');
      print('UBL: ${_cornerStr(cube, "UBL")}');

      // Find where white-green-orange corner is
      final fColor = CubeColor.green;
      final rColor = CubeColor.orange;

      for (final loc in ['UFR', 'UFL', 'UBR', 'UBL']) {
        final colors = _getCornerColors(cube, loc);
        if (colors.contains(CubeColor.white) &&
            colors.contains(fColor) &&
            colors.contains(rColor)) {
          print('White-green-orange corner is at: $loc');
        }
      }
    });

    test('Edge position after extraction', () {
      final cube = _solvedCube();
      _apply(cube, "R U' R'");

      print('=== After R U\' R\' ===');
      print('UF edge: U=${cube.getColor(FacePosition.up, 2, 1)}, F=${cube.getColor(FacePosition.front, 0, 1)}');
      print('UR edge: U=${cube.getColor(FacePosition.up, 1, 2)}, R=${cube.getColor(FacePosition.right, 0, 1)}');
      print('UB edge: U=${cube.getColor(FacePosition.up, 0, 1)}, B=${cube.getColor(FacePosition.back, 0, 1)}');
      print('UL edge: U=${cube.getColor(FacePosition.up, 1, 0)}, L=${cube.getColor(FacePosition.left, 0, 1)}');

      // Find green-orange edge
      final fColor = CubeColor.green;
      final rColor = CubeColor.orange;
      for (final loc in ['UF', 'UR', 'UB', 'UL']) {
        final colors = _getEdgeColors(cube, loc);
        if (colors.contains(fColor) && colors.contains(rColor)) {
          print('Green-orange edge is at: $loc');
        }
      }
    });
  });
}

CFCubeModel _solvedCube() {
  return CFCubeModel.fromStandard(CubeModel.solved(3));
}

CFCubeModel _copy(CFCubeModel cube) {
  final std = CubeModel.solved(3);
  final copy = CFCubeModel.fromStandard(std);
  // Copy all stickers
  for (final face in FacePosition.values) {
    for (int r = 0; r < 3; r++) {
      for (int c = 0; c < 3; c++) {
        copy.setColor(face, r, c, cube.getColor(face, r, c));
      }
    }
  }
  return copy;
}

void _apply(CFCubeModel cube, String notation) {
  for (final token in notation.split(' ').where((s) => s.isNotEmpty)) {
    cube.applyMove(Move.fromNotation(token));
  }
}

bool _isFRSolved(CFCubeModel cube) {
  return cube.getColor(FacePosition.down, 0, 2) == CubeColor.white &&
         cube.getColor(FacePosition.front, 2, 2) == CubeColor.green &&
         cube.getColor(FacePosition.right, 2, 0) == CubeColor.orange &&
         cube.getColor(FacePosition.front, 1, 2) == CubeColor.green &&
         cube.getColor(FacePosition.right, 1, 0) == CubeColor.orange;
}

void _printFRSlot(CFCubeModel cube) {
  print('FR slot: D=${cube.getColor(FacePosition.down, 0, 2)}, '
        'F=${cube.getColor(FacePosition.front, 2, 2)}, '
        'R=${cube.getColor(FacePosition.right, 2, 0)}');
  print('FR edge: F=${cube.getColor(FacePosition.front, 1, 2)}, '
        'R=${cube.getColor(FacePosition.right, 1, 0)}');
}

void _printUFRCorner(CFCubeModel cube) {
  print('UFR: U=${cube.getColor(FacePosition.up, 2, 2)}, '
        'F=${cube.getColor(FacePosition.front, 0, 2)}, '
        'R=${cube.getColor(FacePosition.right, 0, 0)}');
}

void _printState(CFCubeModel cube) {
  _printFRSlot(cube);
  print('UFR: ${_cornerStr(cube, "UFR")}');
  print('UFL: ${_cornerStr(cube, "UFL")}');
}

String _cornerStr(CFCubeModel cube, String loc) {
  final colors = _getCornerColors(cube, loc);
  return colors.join(', ');
}

Set<CubeColor> _getCornerColors(CFCubeModel cube, String loc) {
  switch (loc) {
    case 'UFR':
      return {
        cube.getColor(FacePosition.up, 2, 2),
        cube.getColor(FacePosition.front, 0, 2),
        cube.getColor(FacePosition.right, 0, 0),
      };
    case 'UFL':
      return {
        cube.getColor(FacePosition.up, 2, 0),
        cube.getColor(FacePosition.front, 0, 0),
        cube.getColor(FacePosition.left, 0, 2),
      };
    case 'UBR':
      return {
        cube.getColor(FacePosition.up, 0, 2),
        cube.getColor(FacePosition.back, 0, 0),
        cube.getColor(FacePosition.right, 0, 2),
      };
    case 'UBL':
      return {
        cube.getColor(FacePosition.up, 0, 0),
        cube.getColor(FacePosition.back, 0, 2),
        cube.getColor(FacePosition.left, 0, 0),
      };
    default:
      return {};
  }
}

Set<CubeColor> _getEdgeColors(CFCubeModel cube, String loc) {
  switch (loc) {
    case 'UF':
      return {
        cube.getColor(FacePosition.up, 2, 1),
        cube.getColor(FacePosition.front, 0, 1),
      };
    case 'UR':
      return {
        cube.getColor(FacePosition.up, 1, 2),
        cube.getColor(FacePosition.right, 0, 1),
      };
    case 'UB':
      return {
        cube.getColor(FacePosition.up, 0, 1),
        cube.getColor(FacePosition.back, 0, 1),
      };
    case 'UL':
      return {
        cube.getColor(FacePosition.up, 1, 0),
        cube.getColor(FacePosition.left, 0, 1),
      };
    default:
      return {};
  }
}
