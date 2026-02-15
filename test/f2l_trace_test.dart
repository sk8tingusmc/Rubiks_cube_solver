import 'package:flutter_test/flutter_test.dart';
import 'package:rubix_solver/domain/models/cube_model.dart';
import 'package:rubix_solver/domain/models/cf_cube_model.dart';
import 'package:rubix_solver/domain/models/move.dart';
import 'package:rubix_solver/core/constants/cube_colors.dart';
import 'package:rubix_solver/domain/algorithms/cfop/cross_solver.dart';

/// Trace through F2L step by step to understand what's happening
void main() {
  test('Trace F2L slot by slot', () {
    // Simple scramble
    final stdCube = CubeModel.solved(3);
    _applyScramble(stdCube, "R U R' U'");

    final cube = CFCubeModel.fromStandard(stdCube);

    // Solve cross first
    final crossSolver = CrossSolver();
    crossSolver.solve(cube);

    print('=== After Cross ===');
    _printAllSlots(cube);

    // Solve each F2L slot manually with tracing
    for (int slot = 0; slot < 4; slot++) {
      print('\n=== Solving slot $slot ===');
      final fColor = cube.getColor(FacePosition.front, 1, 1);
      final rColor = cube.getColor(FacePosition.right, 1, 1);
      print('fColor = $fColor, rColor = $rColor');

      // Try to solve this slot
      final solved = _solveSlotWithTrace(cube, fColor, rColor);
      print('Slot solved: $solved');

      _printSlot(cube, 'FR');

      if (slot < 3) {
        print('\n--- Y rotation ---');
        cube.applyYRotation(MoveDirection.clockwise);
        print('After y rotation:');
        _printAllCenters(cube);
      }
    }
    cube.applyYRotation(MoveDirection.clockwise);

    print('\n=== Final state ===');
    _printAllSlots(cube);
  });
}

bool _solveSlotWithTrace(CFCubeModel cube, CubeColor fColor, CubeColor rColor) {
  for (int attempt = 0; attempt < 10; attempt++) {
    print('\n  Attempt $attempt:');

    if (_isSlotSolved(cube, fColor, rColor)) {
      print('  Slot already solved!');
      return true;
    }

    final cornerLoc = _findCorner(cube, fColor, rColor);
    final edgeLoc = _findEdge(cube, fColor, rColor);
    print('  Corner at: $cornerLoc');
    print('  Edge at: $edgeLoc');

    if (cornerLoc == null || edgeLoc == null) {
      print('  Cannot find pieces!');
      return false;
    }

    // Extract corner if in D layer
    if (cornerLoc.startsWith('D')) {
      print('  Extracting corner from $cornerLoc');
      _extractCorner(cube, cornerLoc);
      continue;
    }

    // Extract edge if in middle layer
    if (!edgeLoc.startsWith('U')) {
      print('  Extracting edge from $edgeLoc');
      _extractEdge(cube, edgeLoc);
      continue;
    }

    // Both in U layer - try to insert
    print('  Both in U layer, attempting insert...');
    _insertWithTrace(cube, fColor, rColor);
  }

  return _isSlotSolved(cube, fColor, rColor);
}

void _insertWithTrace(CFCubeModel cube, CubeColor fColor, CubeColor rColor) {
  // Position corner at UFR
  final cornerLoc = _findCorner(cube, fColor, rColor)!;
  print('    Corner at $cornerLoc, moving to UFR');
  _moveCornerToUFR(cube, cornerLoc);

  // Check corner orientation
  final ufrU = cube.getColor(FacePosition.up, 2, 2);
  final ufrF = cube.getColor(FacePosition.front, 0, 2);
  final ufrR = cube.getColor(FacePosition.right, 0, 0);
  print('    UFR corner: U=$ufrU, F=$ufrF, R=$ufrR');

  String whiteOn;
  if (ufrU == CubeColor.white) whiteOn = 'U';
  else if (ufrF == CubeColor.white) whiteOn = 'F';
  else whiteOn = 'R';
  print('    White is on: $whiteOn');

  // Check edge
  final edgeLoc = _findEdge(cube, fColor, rColor)!;
  final edgeU = _getEdgeUColor(cube, edgeLoc);
  print('    Edge at $edgeLoc, U color = $edgeU');

  // Apply algorithm
  if (whiteOn == 'F') {
    if (edgeU == rColor) {
      print('    Case: White on F, edge good -> R U R\'');
      _moveEdgeToUR(cube, edgeLoc);
      _applyMoves(cube, "R U R'");
    } else {
      print('    Case: White on F, edge bad -> R U2 R\' U R U R\'');
      _moveEdgeToUR(cube, edgeLoc);
      _applyMoves(cube, "R U2 R' U R U R'");
    }
  } else if (whiteOn == 'U') {
    print('    Case: White on U -> R U2 R\' to twist');
    _applyMoves(cube, "R U2 R'");
  } else {
    if (edgeU == fColor) {
      print('    Case: White on R, edge good -> R U\' R\'');
      _moveEdgeToUR(cube, edgeLoc);
      _applyMoves(cube, "R U' R'");
    } else {
      print('    Case: White on R, edge bad -> R U2 R\' U\' R U\' R\'');
      _moveEdgeToUR(cube, edgeLoc);
      _applyMoves(cube, "R U2 R' U' R U' R'");
    }
  }
}

void _moveCornerToUFR(CFCubeModel cube, String loc) {
  // U move cycle (in our model): UBR → UFR → UFL → UBL → UBR
  // So U moves UBR to UFR, U' moves UFL to UFR
  switch (loc) {
    case 'UFL': _applyMoves(cube, "U'"); break;  // U' takes UFL → UFR
    case 'UBL': _applyMoves(cube, "U2"); break;  // U2 takes UBL → UFR
    case 'UBR': _applyMoves(cube, "U"); break;   // U takes UBR → UFR
  }
}

void _moveEdgeToUR(CFCubeModel cube, String loc) {
  // U move cycle for edges: UB → UR → UF → UL → UB
  // So U moves UB to UR, U' moves UF to UR
  switch (loc) {
    case 'UF': _applyMoves(cube, "U'"); break;  // U' takes UF → UR
    case 'UB': _applyMoves(cube, "U"); break;   // U takes UB → UR
    case 'UL': _applyMoves(cube, "U2"); break;  // U2 takes UL → UR
  }
}

CubeColor _getEdgeUColor(CFCubeModel cube, String loc) {
  return switch (loc) {
    'UF' => cube.getColor(FacePosition.up, 2, 1),
    'UR' => cube.getColor(FacePosition.up, 1, 2),
    'UB' => cube.getColor(FacePosition.up, 0, 1),
    'UL' => cube.getColor(FacePosition.up, 1, 0),
    _ => CubeColor.white,
  };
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

String? _findEdge(CFCubeModel cube, CubeColor fColor, CubeColor rColor) {
  final edges = [
    ('UF', FacePosition.up, 2, 1, FacePosition.front, 0, 1),
    ('UR', FacePosition.up, 1, 2, FacePosition.right, 0, 1),
    ('UB', FacePosition.up, 0, 1, FacePosition.back, 0, 1),
    ('UL', FacePosition.up, 1, 0, FacePosition.left, 0, 1),
    ('FR', FacePosition.front, 1, 2, FacePosition.right, 1, 0),
    ('FL', FacePosition.front, 1, 0, FacePosition.left, 1, 2),
    ('BR', FacePosition.back, 1, 0, FacePosition.right, 1, 2),
    ('BL', FacePosition.back, 1, 2, FacePosition.left, 1, 0),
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

void _extractCorner(CFCubeModel cube, String loc) {
  switch (loc) {
    case 'DFR': _applyMoves(cube, "R U R'"); break;
    case 'DFL': _applyMoves(cube, "L' U' L"); break;
    case 'DBR': _applyMoves(cube, "R' U R"); break;
    case 'DBL': _applyMoves(cube, "L U L'"); break;
  }
}

void _extractEdge(CFCubeModel cube, String loc) {
  switch (loc) {
    case 'FR': _applyMoves(cube, "R U R' U'"); break;
    case 'FL': _applyMoves(cube, "L' U' L U"); break;
    case 'BR': _applyMoves(cube, "R' U R U"); break;
    case 'BL': _applyMoves(cube, "L U L' U'"); break;
  }
}

void _printSlot(CFCubeModel cube, String slot) {
  if (slot == 'FR') {
    print('  FR slot: corner D=${cube.getColor(FacePosition.down, 0, 2)}, '
          'F=${cube.getColor(FacePosition.front, 2, 2)}, '
          'R=${cube.getColor(FacePosition.right, 2, 0)} | '
          'edge F=${cube.getColor(FacePosition.front, 1, 2)}, '
          'R=${cube.getColor(FacePosition.right, 1, 0)}');
  }
}

void _printAllSlots(CFCubeModel cube) {
  print('FR: D=${cube.getColor(FacePosition.down, 0, 2)}, F=${cube.getColor(FacePosition.front, 2, 2)}, R=${cube.getColor(FacePosition.right, 2, 0)} | edge F=${cube.getColor(FacePosition.front, 1, 2)}, R=${cube.getColor(FacePosition.right, 1, 0)}');
  print('FL: D=${cube.getColor(FacePosition.down, 0, 0)}, F=${cube.getColor(FacePosition.front, 2, 0)}, L=${cube.getColor(FacePosition.left, 2, 2)} | edge F=${cube.getColor(FacePosition.front, 1, 0)}, L=${cube.getColor(FacePosition.left, 1, 2)}');
  print('BR: D=${cube.getColor(FacePosition.down, 2, 2)}, B=${cube.getColor(FacePosition.back, 2, 0)}, R=${cube.getColor(FacePosition.right, 2, 2)} | edge B=${cube.getColor(FacePosition.back, 1, 0)}, R=${cube.getColor(FacePosition.right, 1, 2)}');
  print('BL: D=${cube.getColor(FacePosition.down, 2, 0)}, B=${cube.getColor(FacePosition.back, 2, 2)}, L=${cube.getColor(FacePosition.left, 2, 0)} | edge B=${cube.getColor(FacePosition.back, 1, 2)}, L=${cube.getColor(FacePosition.left, 1, 0)}');
}

void _printAllCenters(CFCubeModel cube) {
  print('Centers: F=${cube.getColor(FacePosition.front, 1, 1)}, R=${cube.getColor(FacePosition.right, 1, 1)}, B=${cube.getColor(FacePosition.back, 1, 1)}, L=${cube.getColor(FacePosition.left, 1, 1)}');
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
