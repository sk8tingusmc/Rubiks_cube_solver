import 'package:flutter_test/flutter_test.dart';
import 'package:rubix_solver/domain/models/cube_model.dart';
import 'package:rubix_solver/domain/models/cf_cube_model.dart';
import 'package:rubix_solver/domain/models/move.dart';
import 'package:rubix_solver/core/constants/cube_colors.dart';

/// Test to verify F2L insertion algorithms work
void main() {
  test('Verify all insert cases after standard extraction', () {
    // After R U' R' from solved:
    // - Corner at UFR: orange on U, green on F, white on R
    // - Edge at UB: green on U, orange on B

    final cube = _solvedCube();
    _apply(cube, "R U' R'");

    print('=== After extraction R U\' R\' ===');
    _printULayerState(cube);

    // Verify the extraction positions
    expect(_findCorner(cube), 'UFR');
    expect(_findEdge(cube), 'UB');

    // Now test: what if we do U moves? Where do pieces go?
    print('\n=== After U ===');
    final cube1 = _copy(cube);
    _apply(cube1, "U");
    _printULayerState(cube1);
    print('Corner: ${_findCorner(cube1)}, Edge: ${_findEdge(cube1)}');

    print('\n=== After U2 ===');
    final cube2 = _copy(cube);
    _apply(cube2, "U2");
    _printULayerState(cube2);
    print('Corner: ${_findCorner(cube2)}, Edge: ${_findEdge(cube2)}');

    print('\n=== After U\' ===');
    final cube3 = _copy(cube);
    _apply(cube3, "U'");
    _printULayerState(cube3);
    print('Corner: ${_findCorner(cube3)}, Edge: ${_findEdge(cube3)}');
  });

  test('Find working algorithms for each U rotation', () {
    final fColor = CubeColor.green;
    final rColor = CubeColor.orange;

    // Base case: After R U' R'
    for (int uMoves = 0; uMoves < 4; uMoves++) {
      final cube = _solvedCube();
      _apply(cube, "R U' R'");

      // Apply U moves
      for (int i = 0; i < uMoves; i++) {
        _apply(cube, "U");
      }

      final cLoc = _findCorner(cube);
      final eLoc = _findEdge(cube);
      final whitePos = _getWhitePos(cube, cLoc);
      final topColor = _getEdgeTopColor(cube, eLoc);

      print('\n=== After $uMoves U moves ===');
      print('Corner at $cLoc, white on $whitePos');
      print('Edge at $eLoc, top color is $topColor');

      // Try various algorithms
      final algs = [
        "R U R'",
        "R U' R'",
        "R U2 R'",
        "U R U R'",
        "U R U' R'",
        "U' R U R'",
        "U' R U' R'",
      ];

      for (final alg in algs) {
        final testCube = _copy(cube);
        _apply(testCube, alg);
        if (_isFRSolved(testCube, fColor, rColor)) {
          print('WORKS: $alg');
        }
      }
    }
  });

  test('Find algorithm for each of 41 F2L cases', () {
    // We need to test systematically:
    // - Corner at each of 4 U positions × 3 orientations = 12 corner cases
    // - Edge at each of 4 U positions × 2 orientations = 8 edge cases
    // Not all combinations are valid/distinct

    final fColor = CubeColor.green;
    final rColor = CubeColor.orange;

    // Generate various starting positions
    final setups = [
      "R U' R'",          // Standard extraction
      "R U R'",           // Different extraction
      "R U2 R'",          // Another extraction
      "R U' R' U",        // Shifted
      "R U' R' U2",       // Double shifted
      "R U' R' U'",       // Opposite shift
    ];

    print('Finding working algorithms for various setups:\n');

    for (final setup in setups) {
      final cube = _solvedCube();
      _apply(cube, setup);

      final cLoc = _findCorner(cube);
      final eLoc = _findEdge(cube);

      if (cLoc == null || eLoc == null) {
        print('$setup: corner or edge not found');
        continue;
      }

      if (!cLoc.startsWith('U') || !eLoc.startsWith('U')) {
        print('$setup: pieces not in U layer (c=$cLoc, e=$eLoc)');
        continue;
      }

      final whitePos = _getWhitePos(cube, cLoc);
      final topColor = _getEdgeTopColor(cube, eLoc);

      // Try to find an algorithm that works
      final algs = [
        "R U R'",
        "R U' R'",
        "R U2 R'",
        "U R U R'",
        "U R U' R'",
        "U' R U R'",
        "U' R U' R'",
        "U2 R U R'",
        "U2 R U' R'",
        "R U R' U R U R'",
        "R U' R' U R U' R'",
        "R U2 R' U R U' R'",
        "R U2 R' U' R U R'",
        "R U R' U' R U R'",
        "U R U' R' U R U R'",
        "U' R U R' U' R U' R'",
      ];

      String? workingAlg;
      for (final alg in algs) {
        final testCube = _copy(cube);
        _apply(testCube, alg);
        if (_isFRSolved(testCube, fColor, rColor)) {
          workingAlg = alg;
          break;
        }
      }

      print('Setup: $setup');
      print('  Corner: $cLoc (white on $whitePos), Edge: $eLoc (top=$topColor)');
      print('  Algorithm: ${workingAlg ?? "NONE FOUND"}');
    }
  });
}

CFCubeModel _solvedCube() {
  return CFCubeModel.fromStandard(CubeModel.solved(3));
}

CFCubeModel _copy(CFCubeModel cube) {
  final copy = CFCubeModel.fromStandard(CubeModel.solved(3));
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

void _printULayerState(CFCubeModel cube) {
  print('Corners:');
  print('  UFR: U=${cube.getColor(FacePosition.up, 2, 2)}, F=${cube.getColor(FacePosition.front, 0, 2)}, R=${cube.getColor(FacePosition.right, 0, 0)}');
  print('  UFL: U=${cube.getColor(FacePosition.up, 2, 0)}, F=${cube.getColor(FacePosition.front, 0, 0)}, L=${cube.getColor(FacePosition.left, 0, 2)}');
  print('  UBR: U=${cube.getColor(FacePosition.up, 0, 2)}, B=${cube.getColor(FacePosition.back, 0, 0)}, R=${cube.getColor(FacePosition.right, 0, 2)}');
  print('  UBL: U=${cube.getColor(FacePosition.up, 0, 0)}, B=${cube.getColor(FacePosition.back, 0, 2)}, L=${cube.getColor(FacePosition.left, 0, 0)}');
  print('Edges:');
  print('  UF: U=${cube.getColor(FacePosition.up, 2, 1)}, F=${cube.getColor(FacePosition.front, 0, 1)}');
  print('  UR: U=${cube.getColor(FacePosition.up, 1, 2)}, R=${cube.getColor(FacePosition.right, 0, 1)}');
  print('  UB: U=${cube.getColor(FacePosition.up, 0, 1)}, B=${cube.getColor(FacePosition.back, 0, 1)}');
  print('  UL: U=${cube.getColor(FacePosition.up, 1, 0)}, L=${cube.getColor(FacePosition.left, 0, 1)}');
}

String? _findCorner(CFCubeModel cube) {
  final fColor = CubeColor.green;
  final rColor = CubeColor.orange;

  final corners = [
    ('UFR', FacePosition.up, 2, 2, FacePosition.front, 0, 2, FacePosition.right, 0, 0),
    ('UFL', FacePosition.up, 2, 0, FacePosition.front, 0, 0, FacePosition.left, 0, 2),
    ('UBR', FacePosition.up, 0, 2, FacePosition.back, 0, 0, FacePosition.right, 0, 2),
    ('UBL', FacePosition.up, 0, 0, FacePosition.back, 0, 2, FacePosition.left, 0, 0),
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

String? _findEdge(CFCubeModel cube) {
  final fColor = CubeColor.green;
  final rColor = CubeColor.orange;

  final edges = [
    ('UF', FacePosition.up, 2, 1, FacePosition.front, 0, 1),
    ('UR', FacePosition.up, 1, 2, FacePosition.right, 0, 1),
    ('UB', FacePosition.up, 0, 1, FacePosition.back, 0, 1),
    ('UL', FacePosition.up, 1, 0, FacePosition.left, 0, 1),
  ];

  for (final e in edges) {
    final c1 = cube.getColor(e.$2, e.$3, e.$4);
    final c2 = cube.getColor(e.$5, e.$6, e.$7);
    if ((c1 == fColor && c2 == rColor) || (c1 == rColor && c2 == fColor)) {
      return e.$1;
    }
  }
  return null;
}

String _getWhitePos(CFCubeModel cube, String? loc) {
  if (loc == null) return '?';
  switch (loc) {
    case 'UFR':
      if (cube.getColor(FacePosition.up, 2, 2) == CubeColor.white) return 'U';
      if (cube.getColor(FacePosition.front, 0, 2) == CubeColor.white) return 'F';
      if (cube.getColor(FacePosition.right, 0, 0) == CubeColor.white) return 'R';
      break;
    case 'UFL':
      if (cube.getColor(FacePosition.up, 2, 0) == CubeColor.white) return 'U';
      if (cube.getColor(FacePosition.front, 0, 0) == CubeColor.white) return 'F';
      if (cube.getColor(FacePosition.left, 0, 2) == CubeColor.white) return 'R';
      break;
    case 'UBR':
      if (cube.getColor(FacePosition.up, 0, 2) == CubeColor.white) return 'U';
      if (cube.getColor(FacePosition.back, 0, 0) == CubeColor.white) return 'F';
      if (cube.getColor(FacePosition.right, 0, 2) == CubeColor.white) return 'R';
      break;
    case 'UBL':
      if (cube.getColor(FacePosition.up, 0, 0) == CubeColor.white) return 'U';
      if (cube.getColor(FacePosition.back, 0, 2) == CubeColor.white) return 'F';
      if (cube.getColor(FacePosition.left, 0, 0) == CubeColor.white) return 'R';
      break;
  }
  return '?';
}

CubeColor? _getEdgeTopColor(CFCubeModel cube, String? loc) {
  if (loc == null) return null;
  switch (loc) {
    case 'UF': return cube.getColor(FacePosition.up, 2, 1);
    case 'UR': return cube.getColor(FacePosition.up, 1, 2);
    case 'UB': return cube.getColor(FacePosition.up, 0, 1);
    case 'UL': return cube.getColor(FacePosition.up, 1, 0);
  }
  return null;
}

bool _isFRSolved(CFCubeModel cube, CubeColor fColor, CubeColor rColor) {
  return cube.getColor(FacePosition.down, 0, 2) == CubeColor.white &&
         cube.getColor(FacePosition.front, 2, 2) == fColor &&
         cube.getColor(FacePosition.right, 2, 0) == rColor &&
         cube.getColor(FacePosition.front, 1, 2) == fColor &&
         cube.getColor(FacePosition.right, 1, 0) == rColor;
}
