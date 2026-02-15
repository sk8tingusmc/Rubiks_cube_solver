import '../../models/move.dart';
import '../../models/cf_cube_model.dart';
import '../../../core/constants/cube_colors.dart';
import 'cfop_step.dart';

/// Solves the white cross on the D face (bottom layer)
///
/// Strategy: Solve each edge individually:
/// 1. Find the white-color edge
/// 2. Move it to U layer if not already there
/// 3. Position above target slot
/// 4. Insert with double move
class CrossSolver implements CfopStep {
  @override
  String get name => 'Cross';

  late CFCubeModel _cube;
  final List<Move> _moves = [];

  // Target positions: color -> (D row, D col, side face)
  static const _targets = {
    CubeColor.green: (0, 1, FacePosition.front),   // DF edge
    CubeColor.orange: (1, 2, FacePosition.right),  // DR edge
    CubeColor.blue: (2, 1, FacePosition.back),     // DB edge
    CubeColor.red: (1, 0, FacePosition.left),      // DL edge
  };

  @override
  List<Move> solve(CFCubeModel cube) {
    _cube = cube;
    _moves.clear();

    // Solve each cross edge in order: green, orange, blue, red
    for (final color in [CubeColor.green, CubeColor.orange, CubeColor.blue, CubeColor.red]) {
      _solveEdge(color);
    }

    return List.from(_moves);
  }

  void _solveEdge(CubeColor sideColor) {
    final target = _targets[sideColor]!;
    final targetDRow = target.$1;
    final targetDCol = target.$2;
    final targetFace = target.$3;

    // Check if already solved
    if (_isEdgeSolved(sideColor)) return;

    // Find the edge with white and this color
    for (int attempt = 0; attempt < 12; attempt++) {
      if (_isEdgeSolved(sideColor)) return;

      final edgeLoc = _findWhiteEdge(sideColor);
      if (edgeLoc == null) return; // Edge not found (shouldn't happen)

      final (location, whitePos) = edgeLoc;

      switch (location) {
        case 'UF':
        case 'UR':
        case 'UB':
        case 'UL':
          _insertFromU(location, whitePos, sideColor, targetFace);
          break;
        case 'DF':
        case 'DR':
        case 'DB':
        case 'DL':
          _extractFromD(location);
          break;
        case 'FL':
        case 'FR':
        case 'BL':
        case 'BR':
          _extractFromMiddle(location);
          break;
      }
    }
  }

  bool _isEdgeSolved(CubeColor sideColor) {
    final target = _targets[sideColor]!;
    return _cube.getColor(FacePosition.down, target.$1, target.$2) == CubeColor.white &&
           _cube.getColor(target.$3, 2, 1) == sideColor;
  }

  /// Find where the white-sideColor edge is located
  /// Returns (location name, 'U'/'S' for white position)
  (String, String)? _findWhiteEdge(CubeColor sideColor) {
    // Check all 12 edge positions
    final edges = [
      // U layer edges
      ('UF', FacePosition.up, 2, 1, FacePosition.front, 0, 1),
      ('UR', FacePosition.up, 1, 2, FacePosition.right, 0, 1),
      ('UB', FacePosition.up, 0, 1, FacePosition.back, 0, 1),
      ('UL', FacePosition.up, 1, 0, FacePosition.left, 0, 1),
      // D layer edges
      ('DF', FacePosition.down, 0, 1, FacePosition.front, 2, 1),
      ('DR', FacePosition.down, 1, 2, FacePosition.right, 2, 1),
      ('DB', FacePosition.down, 2, 1, FacePosition.back, 2, 1),
      ('DL', FacePosition.down, 1, 0, FacePosition.left, 2, 1),
      // Middle layer edges
      ('FL', FacePosition.front, 1, 0, FacePosition.left, 1, 2),
      ('FR', FacePosition.front, 1, 2, FacePosition.right, 1, 0),
      ('BL', FacePosition.back, 1, 2, FacePosition.left, 1, 0),
      ('BR', FacePosition.back, 1, 0, FacePosition.right, 1, 2),
    ];

    for (final edge in edges) {
      final c1 = _cube.getColor(edge.$2, edge.$3, edge.$4);
      final c2 = _cube.getColor(edge.$5, edge.$6, edge.$7);

      if (c1 == CubeColor.white && c2 == sideColor) {
        return (edge.$1, 'U'); // white on U/D/first face
      }
      if (c1 == sideColor && c2 == CubeColor.white) {
        return (edge.$1, 'S'); // white on side face
      }
    }
    return null;
  }

  /// Extract edge from D layer to U layer
  void _extractFromD(String location) {
    // Use double move to bring to U, preserving other D edges
    // But first, move U layer so we don't put it where another edge needs to go
    switch (location) {
      case 'DF':
        // Move other edges out of the way if needed
        _applyMoves("F2");
        break;
      case 'DR':
        _applyMoves("R2");
        break;
      case 'DB':
        _applyMoves("B2");
        break;
      case 'DL':
        _applyMoves("L2");
        break;
    }
  }

  /// Extract edge from middle layer to U layer (without disturbing D)
  void _extractFromMiddle(String location) {
    // Use moves that don't affect the D layer edges we've already solved
    switch (location) {
      case 'FL':
        // L' brings FL to UL without touching F face
        _applyMoves("L'");
        break;
      case 'FR':
        // R brings FR to UR without touching F face
        _applyMoves("R");
        break;
      case 'BL':
        // L brings BL to UL without touching B face
        _applyMoves("L");
        break;
      case 'BR':
        // R' brings BR to UR without touching B face
        _applyMoves("R'");
        break;
    }
  }

  /// Insert edge from U layer to correct D position
  void _insertFromU(String uLocation, String whitePos, CubeColor sideColor, FacePosition targetFace) {
    // Map U location to face
    final uFaceMap = {
      'UF': FacePosition.front,
      'UR': FacePosition.right,
      'UB': FacePosition.back,
      'UL': FacePosition.left,
    };
    final currentFace = uFaceMap[uLocation]!;

    if (whitePos == 'U') {
      // White is on U face - align above target and do double move
      final uMoves = _getUMoves(currentFace, targetFace);
      if (uMoves.isNotEmpty) _applyMoves(uMoves);
      _applyMoves("${targetFace.notation}2");
    } else {
      // White is on side face - need to flip it
      // Move edge above the target face first
      final uMoves = _getUMoves(currentFace, targetFace);
      if (uMoves.isNotEmpty) _applyMoves(uMoves);

      // Now edge is above target with white on side (wrong orientation)
      // Insert with single move, then extract and reinsert correctly
      // Or use the standard flip pattern
      _flipAndInsert(targetFace);
    }
  }

  /// Flip a misoriented edge and insert it correctly
  void _flipAndInsert(FacePosition targetFace) {
    // Edge is at U-targetFace position with white on targetFace side
    // Standard flip: F U R U' to get white on U, then realign and F2
    // But we need face-relative moves

    switch (targetFace) {
      case FacePosition.front:
        // Edge at UF with white on F
        // F' puts it at FL, then we can L' U2 L F2
        _applyMoves("U' L' U L F2");
        break;
      case FacePosition.right:
        // Edge at UR with white on R
        _applyMoves("U' F' U F R2");
        break;
      case FacePosition.back:
        // Edge at UB with white on B
        _applyMoves("U' R' U R B2");
        break;
      case FacePosition.left:
        // Edge at UL with white on L
        _applyMoves("U' B' U B L2");
        break;
      default:
        break;
    }
  }

  String _getUMoves(FacePosition current, FacePosition target) {
    final order = [FacePosition.front, FacePosition.right, FacePosition.back, FacePosition.left];
    final ci = order.indexOf(current);
    final ti = order.indexOf(target);
    if (ci < 0 || ti < 0) return "";
    final diff = (ti - ci + 4) % 4;
    return switch (diff) {
      0 => "",
      1 => "U",
      2 => "U2",
      3 => "U'",
      _ => "",
    };
  }

  void _applyMoves(String notation) {
    for (final token in notation.split(' ').where((s) => s.isNotEmpty)) {
      final move = Move.fromNotation(token);
      _cube.applyMove(move);
      _moves.add(move);
    }
  }
}
