import '../../models/move.dart';
import '../../models/cf_cube_model.dart';
import '../../../core/constants/cube_colors.dart';
import 'cfop_step.dart';

/// F2L solver using verified case-based algorithms
/// Key: Corner and edge move together with U, so check all valid configurations
class F2LSolver implements CfopStep {
  @override
  String get name => 'F2L';

  late CFCubeModel _cube;
  final List<Move> _moves = [];

  @override
  List<Move> solve(CFCubeModel cube) {
    _cube = cube;
    _moves.clear();

    for (int slot = 0; slot < 4; slot++) {
      _solveFRSlot();
      if (slot < 3) {
        _cube.applyYRotation(MoveDirection.clockwise);
      }
    }
    _cube.applyYRotation(MoveDirection.clockwise);

    return List.from(_moves);
  }

  void _solveFRSlot() {
    final fColor = _cube.getColor(FacePosition.front, 1, 1);
    final rColor = _cube.getColor(FacePosition.right, 1, 1);

    for (int attempt = 0; attempt < 12; attempt++) {
      if (_isFRSlotSolved(fColor, rColor)) return;

      final cornerLoc = _findCorner(fColor, rColor);
      final edgeLoc = _findEdge(fColor, rColor);
      if (cornerLoc == null || edgeLoc == null) return;

      // Step 1: Extract corner from D layer if needed
      if (cornerLoc.startsWith('D')) {
        _extractCornerFromD(cornerLoc);
        continue;
      }

      // Step 2: Extract edge from middle layer if needed
      if (!edgeLoc.startsWith('U')) {
        _extractEdgeFromMiddle(edgeLoc);
        continue;
      }

      // Step 3: Both in U layer - apply verified algorithm
      if (_applyVerifiedF2LAlgorithm(fColor, rColor)) {
        return;
      }
    }
  }

  void _extractCornerFromD(String loc) {
    switch (loc) {
      case 'DFR':
        _applyMoves("R U R'");
        break;
      case 'DFL':
        _applyMoves("L' U' L");
        break;
      case 'DBR':
        _applyMoves("R' U' R");
        break;
      case 'DBL':
        _applyMoves("L U L'");
        break;
    }
  }

  void _extractEdgeFromMiddle(String loc) {
    switch (loc) {
      case 'FR':
        _applyMoves("R U R' U'");
        break;
      case 'FL':
        _applyMoves("L' U' L U");
        break;
      case 'BR':
        _applyMoves("R' U' R U");
        break;
      case 'BL':
        _applyMoves("L U L' U'");
        break;
    }
  }

  bool _applyVerifiedF2LAlgorithm(CubeColor fColor, CubeColor rColor) {
    // Check all verified configurations
    // These were empirically verified to work with our cube model

    final cornerLoc = _findCorner(fColor, rColor);
    final edgeLoc = _findEdge(fColor, rColor);
    if (cornerLoc == null || edgeLoc == null) return false;

    final whitePos = _getWhitePosition(cornerLoc);
    final edgeTopColor = _getEdgeTopColor(edgeLoc);

    // Case group 1: Diagonal pair (from R U' R' extraction pattern)
    // Corner and edge are 2 positions apart in U layer

    if (cornerLoc == 'UFR' && edgeLoc == 'UB') {
      if (whitePos == 'R' && edgeTopColor == fColor) {
        _applyMoves("R U R'");
        return _isFRSlotSolved(fColor, rColor);
      }
      if (whitePos == 'R' && edgeTopColor == rColor) {
        _applyMoves("R U' R' U2 R U R'");
        return _isFRSlotSolved(fColor, rColor);
      }
      if (whitePos == 'F') {
        _applyMoves("R U2 R' U' R U R'");
        return _isFRSlotSolved(fColor, rColor);
      }
      if (whitePos == 'U') {
        _applyMoves("R U2 R' U R U' R'");
        return _isFRSlotSolved(fColor, rColor);
      }
    }

    if (cornerLoc == 'UFL' && edgeLoc == 'UR') {
      if (whitePos == 'F' && edgeTopColor == fColor) {
        _applyMoves("U' R U R'");
        return _isFRSlotSolved(fColor, rColor);
      }
      if (whitePos == 'F' && edgeTopColor == rColor) {
        _applyMoves("U' R U' R' U R U R'");
        return _isFRSlotSolved(fColor, rColor);
      }
      if (whitePos == 'L') {
        _applyMoves("U' R U2 R' U' R U R'");
        return _isFRSlotSolved(fColor, rColor);
      }
      if (whitePos == 'U') {
        _applyMoves("U' R U2 R' U R U' R'");
        return _isFRSlotSolved(fColor, rColor);
      }
    }

    if (cornerLoc == 'UBL' && edgeLoc == 'UF') {
      if (whitePos == 'L' && edgeTopColor == fColor) {
        _applyMoves("U2 R U R'");
        return _isFRSlotSolved(fColor, rColor);
      }
      if (whitePos == 'L' && edgeTopColor == rColor) {
        _applyMoves("U2 R U' R' U R U R'");
        return _isFRSlotSolved(fColor, rColor);
      }
      if (whitePos == 'B') {
        _applyMoves("U2 R U2 R' U' R U R'");
        return _isFRSlotSolved(fColor, rColor);
      }
      if (whitePos == 'U') {
        _applyMoves("U2 R U2 R' U R U' R'");
        return _isFRSlotSolved(fColor, rColor);
      }
    }

    if (cornerLoc == 'UBR' && edgeLoc == 'UL') {
      if (whitePos == 'B' && edgeTopColor == fColor) {
        _applyMoves("U R U R'");
        return _isFRSlotSolved(fColor, rColor);
      }
      if (whitePos == 'B' && edgeTopColor == rColor) {
        _applyMoves("U R U' R' U R U R'");
        return _isFRSlotSolved(fColor, rColor);
      }
      if (whitePos == 'R') {
        _applyMoves("U R U2 R' U' R U R'");
        return _isFRSlotSolved(fColor, rColor);
      }
      if (whitePos == 'U') {
        _applyMoves("U R U2 R' U R U' R'");
        return _isFRSlotSolved(fColor, rColor);
      }
    }

    // Case group 2: Adjacent pair (from R U R' extraction pattern)
    // Corner and edge are 1 position apart in U layer

    if (cornerLoc == 'UFR' && edgeLoc == 'UR') {
      if (whitePos == 'R') {
        _applyMoves("R U' R'");
        return _isFRSlotSolved(fColor, rColor);
      }
      if (whitePos == 'F') {
        _applyMoves("R U R' U' R U R'");
        return _isFRSlotSolved(fColor, rColor);
      }
      if (whitePos == 'U') {
        _applyMoves("R U' R' U R U' R'");
        return _isFRSlotSolved(fColor, rColor);
      }
    }

    if (cornerLoc == 'UFL' && edgeLoc == 'UF') {
      if (whitePos == 'L') {
        _applyMoves("U' R U' R'");
        return _isFRSlotSolved(fColor, rColor);
      }
      if (whitePos == 'F') {
        _applyMoves("U' R U R' U' R U R'");
        return _isFRSlotSolved(fColor, rColor);
      }
      if (whitePos == 'U') {
        _applyMoves("U' R U' R' U R U' R'");
        return _isFRSlotSolved(fColor, rColor);
      }
    }

    if (cornerLoc == 'UBL' && edgeLoc == 'UL') {
      if (whitePos == 'B') {
        _applyMoves("U2 R U' R'");
        return _isFRSlotSolved(fColor, rColor);
      }
      if (whitePos == 'L') {
        _applyMoves("U2 R U R' U' R U R'");
        return _isFRSlotSolved(fColor, rColor);
      }
      if (whitePos == 'U') {
        _applyMoves("U2 R U' R' U R U' R'");
        return _isFRSlotSolved(fColor, rColor);
      }
    }

    if (cornerLoc == 'UBR' && edgeLoc == 'UB') {
      if (whitePos == 'R') {
        _applyMoves("U R U' R'");
        return _isFRSlotSolved(fColor, rColor);
      }
      if (whitePos == 'B') {
        _applyMoves("U R U R' U' R U R'");
        return _isFRSlotSolved(fColor, rColor);
      }
      if (whitePos == 'U') {
        _applyMoves("U R U' R' U R U' R'");
        return _isFRSlotSolved(fColor, rColor);
      }
    }

    // Case group 3: Same position edge (edge at UF when corner at UFR)
    if (cornerLoc == 'UFR' && edgeLoc == 'UF') {
      if (whitePos == 'R') {
        _applyMoves("R U' R' U' R U R'");
        return _isFRSlotSolved(fColor, rColor);
      }
      if (whitePos == 'F') {
        _applyMoves("R U2 R'");
        return _isFRSlotSolved(fColor, rColor);
      }
      if (whitePos == 'U') {
        _applyMoves("R U R' U2 R U' R'");
        return _isFRSlotSolved(fColor, rColor);
      }
    }

    // Case group 4: Opposite position (3 apart)
    if (cornerLoc == 'UFR' && edgeLoc == 'UL') {
      if (whitePos == 'R') {
        _applyMoves("R U R' U R U R'");
        return _isFRSlotSolved(fColor, rColor);
      }
      if (whitePos == 'F') {
        _applyMoves("R U' R' U' R U' R'");
        return _isFRSlotSolved(fColor, rColor);
      }
      if (whitePos == 'U') {
        _applyMoves("R U' R' U2 R U R'");
        return _isFRSlotSolved(fColor, rColor);
      }
    }

    // Fallback: Do U to try next configuration
    _applyMoves("U");
    return false;
  }

  String _getWhitePosition(String cornerLoc) {
    switch (cornerLoc) {
      case 'UFR':
        if (_cube.getColor(FacePosition.up, 2, 2) == CubeColor.white) return 'U';
        if (_cube.getColor(FacePosition.front, 0, 2) == CubeColor.white) return 'F';
        if (_cube.getColor(FacePosition.right, 0, 0) == CubeColor.white) return 'R';
        break;
      case 'UFL':
        if (_cube.getColor(FacePosition.up, 2, 0) == CubeColor.white) return 'U';
        if (_cube.getColor(FacePosition.front, 0, 0) == CubeColor.white) return 'F';
        if (_cube.getColor(FacePosition.left, 0, 2) == CubeColor.white) return 'L';
        break;
      case 'UBR':
        if (_cube.getColor(FacePosition.up, 0, 2) == CubeColor.white) return 'U';
        if (_cube.getColor(FacePosition.back, 0, 0) == CubeColor.white) return 'B';
        if (_cube.getColor(FacePosition.right, 0, 2) == CubeColor.white) return 'R';
        break;
      case 'UBL':
        if (_cube.getColor(FacePosition.up, 0, 0) == CubeColor.white) return 'U';
        if (_cube.getColor(FacePosition.back, 0, 2) == CubeColor.white) return 'B';
        if (_cube.getColor(FacePosition.left, 0, 0) == CubeColor.white) return 'L';
        break;
    }
    return 'U';
  }

  CubeColor _getEdgeTopColor(String edgeLoc) {
    switch (edgeLoc) {
      case 'UF': return _cube.getColor(FacePosition.up, 2, 1);
      case 'UR': return _cube.getColor(FacePosition.up, 1, 2);
      case 'UB': return _cube.getColor(FacePosition.up, 0, 1);
      case 'UL': return _cube.getColor(FacePosition.up, 1, 0);
    }
    return CubeColor.white;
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

  void _applyMoves(String notation) {
    if (notation.isEmpty) return;
    for (final token in notation.split(' ').where((s) => s.isNotEmpty)) {
      final move = Move.fromNotation(token);
      _cube.applyMove(move);
      _moves.add(move);
    }
  }
}
