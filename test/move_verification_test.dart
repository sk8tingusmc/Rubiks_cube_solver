import 'package:flutter_test/flutter_test.dart';
import 'package:rubix_solver/domain/models/cube_model.dart';
import 'package:rubix_solver/domain/models/cf_cube_model.dart';
import 'package:rubix_solver/domain/models/move.dart';
import 'package:rubix_solver/core/constants/cube_colors.dart';

/// Verify individual moves work correctly in CFCubeModel
void main() {
  test('Verify U move moves UFL to UFR', () {
    final stdCube = CubeModel.solved(3);
    final cube = CFCubeModel.fromStandard(stdCube);

    print('=== Solved cube U layer corners ===');
    _printUCorners(cube);

    // Apply U move
    cube.applyMove(Move.fromNotation('U'));

    print('\n=== After U move ===');
    _printUCorners(cube);

    // After U (clockwise), corners should cycle: UFL→UFR, UFR→UBR, UBR→UBL, UBL→UFL
    // In solved CFOP cube (yellow up):
    // - UFR originally has: yellow (U), green (F), orange (R)
    // - After U, UFR should have what was at UFL: yellow (U), green (F), red (L) wait no...
    // Actually after U, the sticker at UFR comes from what was at UFL

    // Let's check by color:
    // Original UFL had: yellow, green, red (Y is on U, G is on F side, R is on L side)
    // After U, the U-face corner that was at (2,0) should be at (2,2)
    // And its F-side sticker should now show at F(0,2), and L-side at R(0,0)... wait this is confusing

    // Simpler test: track the actual colors
    final ufrU = cube.getColor(FacePosition.up, 2, 2);
    final ufrF = cube.getColor(FacePosition.front, 0, 2);
    final ufrR = cube.getColor(FacePosition.right, 0, 0);

    print('\nUFR corner after U: U=$ufrU, F=$ufrF, R=$ufrR');

    // The colors at UFR should include yellow (from U face), and the side colors
    // depend on which corner moved there
  });

  test('Verify D move cycles D layer correctly', () {
    final stdCube = CubeModel.solved(3);
    final cube = CFCubeModel.fromStandard(stdCube);

    print('=== Solved cube D layer corners ===');
    _printDCorners(cube);

    // Apply D move
    cube.applyMove(Move.fromNotation('D'));

    print('\n=== After D move ===');
    _printDCorners(cube);

    // After D (clockwise when looking at D face from below):
    // DFL→DFR, DFR→DBR, DBR→DBL, DBL→DFL
  });

  test('Verify corner tracking through D and extraction', () {
    final stdCube = CubeModel.solved(3);
    final cube = CFCubeModel.fromStandard(stdCube);

    print('=== Initial state ===');
    print('Looking for white-green-orange corner...');

    // In CFOP solved state (yellow up, white down):
    // DFR corner should have: white (D), green (F), orange (R)
    final dfrD = cube.getColor(FacePosition.down, 0, 2);
    final dfrF = cube.getColor(FacePosition.front, 2, 2);
    final dfrR = cube.getColor(FacePosition.right, 2, 0);
    print('DFR: D=$dfrD, F=$dfrF, R=$dfrR');

    // Now do a scramble that moves this corner elsewhere
    _applyMoves(cube, "R U R' U'");

    print('\n=== After R U R\' U\' ===');
    _printAllCorners(cube);

    // Find where white-green-orange corner went
    print('\nSearching for white-green-orange corner:');
    final loc = _findCorner(cube, CubeColor.green, CubeColor.orange);
    print('Found at: $loc');

    if (loc != null && loc.startsWith('D')) {
      print('\nCorner is in D layer at $loc');
      print('Testing extraction...');

      // Extract based on location
      switch (loc) {
        case 'DFL':
          _applyMoves(cube, "D R U R'");
          break;
        case 'DBR':
          _applyMoves(cube, "D' R U R'");
          break;
        case 'DBL':
          _applyMoves(cube, "D2 R U R'");
          break;
        case 'DFR':
          _applyMoves(cube, "R U R'");
          break;
      }

      print('\nAfter extraction, corner location:');
      final newLoc = _findCorner(cube, CubeColor.green, CubeColor.orange);
      print('Now at: $newLoc');
    }
  });

  test('Debug the specific failing case', () {
    final stdCube = CubeModel.solved(3);
    final cube = CFCubeModel.fromStandard(stdCube);

    // Apply the scramble from the test
    _applyMoves(cube, "R U R' U'");

    print('=== After scramble R U R\' U\' ===');
    print('Centers: F=${cube.getColor(FacePosition.front, 1, 1)}, R=${cube.getColor(FacePosition.right, 1, 1)}');

    final fColor = cube.getColor(FacePosition.front, 1, 1);  // green
    final rColor = cube.getColor(FacePosition.right, 1, 1);  // orange
    print('Looking for white-$fColor-$rColor corner');

    _printAllCorners(cube);

    final cornerLoc = _findCorner(cube, fColor, rColor);
    print('\nFound corner at: $cornerLoc');

    if (cornerLoc != null && cornerLoc.startsWith('U')) {
      print('\nMoving corner from $cornerLoc to UFR...');

      // Move corner to UFR
      switch (cornerLoc) {
        case 'UFL': _applyMoves(cube, "U"); break;
        case 'UBL': _applyMoves(cube, "U2"); break;
        case 'UBR': _applyMoves(cube, "U'"); break;
      }

      print('After move, UFR corner:');
      final ufrU = cube.getColor(FacePosition.up, 2, 2);
      final ufrF = cube.getColor(FacePosition.front, 0, 2);
      final ufrR = cube.getColor(FacePosition.right, 0, 0);
      print('  U=$ufrU, F=$ufrF, R=$ufrR');

      final hasWhite = ufrU == CubeColor.white || ufrF == CubeColor.white || ufrR == CubeColor.white;
      final hasFColor = ufrU == fColor || ufrF == fColor || ufrR == fColor;
      final hasRColor = ufrU == rColor || ufrF == rColor || ufrR == rColor;
      print('  Has white: $hasWhite, has $fColor: $hasFColor, has $rColor: $hasRColor');

      if (!hasWhite || !hasFColor || !hasRColor) {
        print('  ERROR: Wrong corner at UFR!');
        print('\nLet me check all U layer corners again:');
        _printUCorners(cube);
      }
    }
  });
}

void _applyMoves(CFCubeModel cube, String notation) {
  for (final token in notation.split(' ').where((s) => s.isNotEmpty)) {
    cube.applyMove(Move.fromNotation(token));
  }
}

void _printUCorners(CFCubeModel cube) {
  print('UFR: U=${cube.getColor(FacePosition.up, 2, 2)}, F=${cube.getColor(FacePosition.front, 0, 2)}, R=${cube.getColor(FacePosition.right, 0, 0)}');
  print('UFL: U=${cube.getColor(FacePosition.up, 2, 0)}, F=${cube.getColor(FacePosition.front, 0, 0)}, L=${cube.getColor(FacePosition.left, 0, 2)}');
  print('UBR: U=${cube.getColor(FacePosition.up, 0, 2)}, B=${cube.getColor(FacePosition.back, 0, 0)}, R=${cube.getColor(FacePosition.right, 0, 2)}');
  print('UBL: U=${cube.getColor(FacePosition.up, 0, 0)}, B=${cube.getColor(FacePosition.back, 0, 2)}, L=${cube.getColor(FacePosition.left, 0, 0)}');
}

void _printDCorners(CFCubeModel cube) {
  print('DFR: D=${cube.getColor(FacePosition.down, 0, 2)}, F=${cube.getColor(FacePosition.front, 2, 2)}, R=${cube.getColor(FacePosition.right, 2, 0)}');
  print('DFL: D=${cube.getColor(FacePosition.down, 0, 0)}, F=${cube.getColor(FacePosition.front, 2, 0)}, L=${cube.getColor(FacePosition.left, 2, 2)}');
  print('DBR: D=${cube.getColor(FacePosition.down, 2, 2)}, B=${cube.getColor(FacePosition.back, 2, 0)}, R=${cube.getColor(FacePosition.right, 2, 2)}');
  print('DBL: D=${cube.getColor(FacePosition.down, 2, 0)}, B=${cube.getColor(FacePosition.back, 2, 2)}, L=${cube.getColor(FacePosition.left, 2, 0)}');
}

void _printAllCorners(CFCubeModel cube) {
  print('U layer:');
  _printUCorners(cube);
  print('D layer:');
  _printDCorners(cube);
}

String? _findCorner(CFCubeModel cube, CubeColor fColor, CubeColor rColor) {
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

  for (final c in corners) {
    final colors = {
      cube.getColor(c.$2, c.$3, c.$4),
      cube.getColor(c.$5, c.$6, c.$7),
      cube.getColor(c.$8, c.$9, c.$10),
    };
    if (colors.contains(CubeColor.white) && colors.contains(fColor) && colors.contains(rColor)) {
      return c.$1;
    }
  }
  return null;
}
