import 'package:flutter_test/flutter_test.dart';
import 'package:rubix_solver/domain/models/cube_model.dart';
import 'package:rubix_solver/domain/models/cf_cube_model.dart';
import 'package:rubix_solver/domain/models/move.dart';
import 'package:rubix_solver/core/constants/cube_colors.dart';
import 'package:rubix_solver/domain/algorithms/cfop/cross_solver.dart';
import 'package:rubix_solver/domain/algorithms/cfop/f2l_solver.dart';

void main() {
  test('Debug F2L slot by slot', () {
    // Start with solved cube
    final cube = CubeModel.solved(3);

    // Apply simple scramble
    final scramble = "R U R' U'";
    for (final token in scramble.split(' ')) {
      final m = Move.fromNotation(token);
      _applyMove(cube, m);
    }

    // Convert to CFOP cube
    final cfCube = CFCubeModel.fromStandard(cube);

    // Solve cross
    final crossSolver = CrossSolver();
    crossSolver.solve(cfCube);

    print('=== After Cross ===');
    _printAllSlots(cfCube);

    // Test manually solving one slot at a time
    print('\n=== Solving slot 0 (FR - green/orange) ===');
    final f2l = _TestF2L(cfCube);
    f2l.solveSlot(0);
    print('Moves for slot 0: ${f2l.moves.length}');
    print('Slot 0 moves: ${f2l.moves.map((m) => m.notation).join(' ')}');
    _printAllSlots(cfCube);

    print('\n=== After y rotation, solving slot 1 (orange/blue) ===');
    cfCube.applyYRotation(MoveDirection.clockwise);
    print('After y-rotation:');
    _printAllSlots(cfCube);

    f2l.moves.clear();
    f2l.solveSlot(1);
    print('Moves for slot 1: ${f2l.moves.length}');
    print('Slot 1 moves: ${f2l.moves.map((m) => m.notation).join(' ')}');
    _printAllSlots(cfCube);
  });
}

class _TestF2L {
  final CFCubeModel _cube;
  final List<Move> moves = [];

  _TestF2L(this._cube);

  void solveSlot(int slotNum) {
    final fColor = _cube.getColor(FacePosition.front, 1, 1);
    final rColor = _cube.getColor(FacePosition.right, 1, 1);

    print('  Target colors: F=$fColor, R=$rColor');
    print('  Looking for corner: white/$fColor/$rColor');
    print('  Looking for edge: $fColor/$rColor');

    for (int attempt = 0; attempt < 8; attempt++) {
      print('  --- Attempt $attempt ---');

      // Check if solved
      if (_isFRSlotSolved(fColor, rColor)) {
        print('  Slot is SOLVED!');
        return;
      }

      // Check DFR corner
      final cd = _cube.getColor(FacePosition.down, 0, 2);
      final cf = _cube.getColor(FacePosition.front, 2, 2);
      final cr = _cube.getColor(FacePosition.right, 2, 0);
      print('  DFR corner: D=$cd, F=$cf, R=$cr');

      // Check FR edge
      final ef = _cube.getColor(FacePosition.front, 1, 2);
      final er = _cube.getColor(FacePosition.right, 1, 0);
      print('  FR edge: F=$ef, R=$er');

      // Find our corner
      final cornerLoc = _findCorner(fColor, rColor);
      print('  Our corner location: $cornerLoc');

      // Find our edge
      final edgeLoc = _findEdge(fColor, rColor);
      print('  Our edge location: $edgeLoc');

      // Check if need extraction
      final cornerColors = {cd, cf, cr};
      bool isOurCorner = cornerColors.contains(CubeColor.white) &&
                         cornerColors.contains(fColor) &&
                         cornerColors.contains(rColor);

      if (cornerLoc == 'DFR' && !_isFRSlotSolved(fColor, rColor)) {
        print('  Extracting corner from DFR');
        _applyMoves("R U R'");
        continue;
      }

      if (edgeLoc == 'FR') {
        print('  Extracting edge from FR');
        _applyMoves("R U R' U'");
        continue;
      }

      // Both need to be in U
      if (cornerLoc != null && !cornerLoc.startsWith('U')) {
        print('  Corner in D layer at $cornerLoc, extracting');
        _extractCornerFromD(cornerLoc);
        continue;
      }

      // Insert
      if (cornerLoc != null && edgeLoc != null && cornerLoc.startsWith('U') && edgeLoc.startsWith('U')) {
        print('  Both in U layer, inserting...');
        _insertPair(fColor, rColor, cornerLoc, edgeLoc);
      }
    }
  }

  bool _isFRSlotSolved(CubeColor fColor, CubeColor rColor) {
    return _cube.getColor(FacePosition.down, 0, 2) == CubeColor.white &&
           _cube.getColor(FacePosition.front, 2, 2) == fColor &&
           _cube.getColor(FacePosition.right, 2, 0) == rColor &&
           _cube.getColor(FacePosition.front, 1, 2) == fColor &&
           _cube.getColor(FacePosition.right, 1, 0) == rColor;
  }

  String? _findCorner(CubeColor fColor, CubeColor rColor) {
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
        _cube.getColor(c.$2, c.$3, c.$4),
        _cube.getColor(c.$5, c.$6, c.$7),
        _cube.getColor(c.$8, c.$9, c.$10),
      };
      if (colors.contains(CubeColor.white) && colors.contains(fColor) && colors.contains(rColor)) {
        return c.$1;
      }
    }
    return null;
  }

  String? _findEdge(CubeColor fColor, CubeColor rColor) {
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
      final c1 = _cube.getColor(e.$2, e.$3, e.$4);
      final c2 = _cube.getColor(e.$5, e.$6, e.$7);
      if ((c1 == fColor && c2 == rColor) || (c1 == rColor && c2 == fColor)) {
        return e.$1;
      }
    }
    return null;
  }

  void _extractCornerFromD(String loc) {
    switch (loc) {
      case 'DFR': _applyMoves("R U R'"); break;
      case 'DFL': _applyMoves("L' U' L"); break;
      case 'DBR': _applyMoves("R' U' R"); break;
      case 'DBL': _applyMoves("L U L'"); break;
    }
  }

  void _insertPair(CubeColor fColor, CubeColor rColor, String cornerLoc, String edgeLoc) {
    // Move corner to UFR
    switch (cornerLoc) {
      case 'UFL': _applyMoves("U'"); break;
      case 'UBR': _applyMoves("U"); break;
      case 'UBL': _applyMoves("U2"); break;
    }

    // Get corner orientation
    final uSticker = _cube.getColor(FacePosition.up, 2, 2);
    final fSticker = _cube.getColor(FacePosition.front, 0, 2);
    final rSticker = _cube.getColor(FacePosition.right, 0, 0);

    String whitePos;
    if (uSticker == CubeColor.white) whitePos = 'U';
    else if (fSticker == CubeColor.white) whitePos = 'F';
    else whitePos = 'R';

    print('    Corner white on: $whitePos');

    // Re-find edge after U moves
    final newEdgeLoc = _findEdge(fColor, rColor);
    if (newEdgeLoc == null) return;

    final (edgeU, _) = switch (newEdgeLoc) {
      'UF' => (_cube.getColor(FacePosition.up, 2, 1), _cube.getColor(FacePosition.front, 0, 1)),
      'UR' => (_cube.getColor(FacePosition.up, 1, 2), _cube.getColor(FacePosition.right, 0, 1)),
      'UB' => (_cube.getColor(FacePosition.up, 0, 1), _cube.getColor(FacePosition.back, 0, 1)),
      'UL' => (_cube.getColor(FacePosition.up, 1, 0), _cube.getColor(FacePosition.left, 0, 1)),
      _ => (CubeColor.white, CubeColor.white),
    };
    bool edgeOriented = edgeU == fColor;
    print('    Edge at: $newEdgeLoc, oriented (fColor on U): $edgeOriented');

    // Simple algorithm - just use basic insert
    if (whitePos == 'R') {
      // R U' R' scoop
      if (newEdgeLoc == 'UF' && edgeOriented) {
        _applyMoves("U R U' R'");
      } else if (newEdgeLoc == 'UR' && !edgeOriented) {
        _applyMoves("R U' R'");
      } else {
        // Move edge to UF first
        _moveEdgeTo(newEdgeLoc, 'UF');
        _applyMoves("U R U' R'");
      }
    } else if (whitePos == 'F') {
      // F' U F or R U R' style
      if (newEdgeLoc == 'UF' && !edgeOriented) {
        _applyMoves("R U R' U' R U R'");
      } else {
        _moveEdgeTo(newEdgeLoc, 'UF');
        _applyMoves("R U R' U' R U R'");
      }
    } else {
      // White on U - twist first
      _applyMoves("R U2 R' U'");
    }
  }

  void _moveEdgeTo(String from, String to) {
    if (from == to) return;
    final order = ['UF', 'UR', 'UB', 'UL'];
    final fi = order.indexOf(from);
    final ti = order.indexOf(to);
    if (fi < 0 || ti < 0) return;
    final diff = (ti - fi + 4) % 4;
    switch (diff) {
      case 1: _applyMoves("U"); break;
      case 2: _applyMoves("U2"); break;
      case 3: _applyMoves("U'"); break;
    }
  }

  void _applyMoves(String notation) {
    for (final token in notation.split(' ').where((s) => s.isNotEmpty)) {
      final move = Move.fromNotation(token);
      _cube.applyMove(move);
      moves.add(move);
    }
  }
}

void _printAllSlots(CFCubeModel cube) {
  print('Centers: F=${cube.getColor(FacePosition.front, 1, 1)}, R=${cube.getColor(FacePosition.right, 1, 1)}, B=${cube.getColor(FacePosition.back, 1, 1)}, L=${cube.getColor(FacePosition.left, 1, 1)}');
  print('FR slot: D=${cube.getColor(FacePosition.down, 0, 2)}, F=${cube.getColor(FacePosition.front, 2, 2)}, R=${cube.getColor(FacePosition.right, 2, 0)} | edge: F=${cube.getColor(FacePosition.front, 1, 2)}, R=${cube.getColor(FacePosition.right, 1, 0)}');
  print('FL slot: D=${cube.getColor(FacePosition.down, 0, 0)}, F=${cube.getColor(FacePosition.front, 2, 0)}, L=${cube.getColor(FacePosition.left, 2, 2)} | edge: F=${cube.getColor(FacePosition.front, 1, 0)}, L=${cube.getColor(FacePosition.left, 1, 2)}');
  print('BR slot: D=${cube.getColor(FacePosition.down, 2, 2)}, B=${cube.getColor(FacePosition.back, 2, 0)}, R=${cube.getColor(FacePosition.right, 2, 2)} | edge: B=${cube.getColor(FacePosition.back, 1, 0)}, R=${cube.getColor(FacePosition.right, 1, 2)}');
  print('BL slot: D=${cube.getColor(FacePosition.down, 2, 0)}, B=${cube.getColor(FacePosition.back, 2, 2)}, L=${cube.getColor(FacePosition.left, 2, 0)} | edge: B=${cube.getColor(FacePosition.back, 1, 2)}, L=${cube.getColor(FacePosition.left, 1, 0)}');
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
