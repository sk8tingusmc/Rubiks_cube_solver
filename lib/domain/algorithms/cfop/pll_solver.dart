import '../../models/move.dart';
import '../../models/cf_cube_model.dart';
import '../../../core/constants/cube_colors.dart';
import 'cfop_step.dart';

/// Solves PLL (Permute Last Layer) using 2-look approach
class PLLSolver implements CfopStep {
  @override
  String get name => 'PLL';

  late CFCubeModel _cube;
  final List<Move> _moves = [];

  // T-perm: swaps UFR-UBR corners and UF-UR edges
  static const _tPerm = "R U R' U' R' F R2 U' R' U' R U R' F'";

  // Ua-perm: 3-edge cycle (clockwise)
  static const _uaPerm = "R U' R U R U R U' R' U' R2";

  // Ub-perm: 3-edge cycle (counter-clockwise)
  static const _ubPerm = "R2 U R U R' U' R' U' R' U R'";

  @override
  List<Move> solve(CFCubeModel cube) {
    _cube = cube;
    _moves.clear();

    if (_isPLLSolved()) return [];

    // Step 1: Solve corners (permute them correctly)
    _solveCorners();

    // Step 2: Align corners to correct faces
    _alignCornersToFaces();

    // Step 3: Solve edges
    _solveEdges();

    // Step 4: Final U adjustment
    _finalAlignment();

    return List.from(_moves);
  }

  bool _isPLLSolved() {
    for (final face in [FacePosition.front, FacePosition.right, FacePosition.back, FacePosition.left]) {
      final center = _cube.getColor(face, 1, 1);
      for (int col = 0; col < 3; col++) {
        if (_cube.getColor(face, 0, col) != center) {
          return false;
        }
      }
    }
    return true;
  }

  /// Check if corners on each face match each other (headlights pattern)
  bool _hasMatchingCorners() {
    for (final face in [FacePosition.front, FacePosition.right, FacePosition.back, FacePosition.left]) {
      final c0 = _cube.getColor(face, 0, 0);
      final c2 = _cube.getColor(face, 0, 2);
      if (c0 != c2) return false;
    }
    return true;
  }

  /// Check if corners are on their correct faces (matching centers)
  bool _areCornersAligned() {
    for (final face in [FacePosition.front, FacePosition.right, FacePosition.back, FacePosition.left]) {
      final center = _cube.getColor(face, 1, 1);
      final c0 = _cube.getColor(face, 0, 0);
      if (c0 != center) return false;
    }
    return true;
  }

  void _solveCorners() {
    for (int attempt = 0; attempt < 6 && !_hasMatchingCorners(); attempt++) {
      // Find a face with headlights (matching corners)
      FacePosition? headlightFace;
      for (final face in [FacePosition.front, FacePosition.right, FacePosition.back, FacePosition.left]) {
        final c0 = _cube.getColor(face, 0, 0);
        final c2 = _cube.getColor(face, 0, 2);
        if (c0 == c2) {
          headlightFace = face;
          break;
        }
      }

      if (headlightFace != null) {
        // Position headlights at left, so T-perm swaps the other corners
        switch (headlightFace) {
          case FacePosition.front:
            _applyMoves("U");
            break;
          case FacePosition.right:
            _applyMoves("U2");
            break;
          case FacePosition.back:
            _applyMoves("U'");
            break;
          default:
            break;
        }
      }

      if (!_hasMatchingCorners()) {
        _applyMoves(_tPerm);
      }
    }
  }

  void _alignCornersToFaces() {
    // Rotate U until corners match their face centers
    for (int i = 0; i < 4; i++) {
      if (_areCornersAligned()) return;
      _applyMoves("U");
    }
  }

  void _solveEdges() {
    if (_isPLLSolved()) return;

    for (int attempt = 0; attempt < 6 && !_isPLLSolved(); attempt++) {
      // Count how many edges match their centers
      int solvedCount = 0;
      FacePosition? solvedEdgeFace;

      for (final face in [FacePosition.front, FacePosition.right, FacePosition.back, FacePosition.left]) {
        final center = _cube.getColor(face, 1, 1);
        final edge = _cube.getColor(face, 0, 1);
        if (edge == center) {
          solvedEdgeFace = face;
          solvedCount++;
        }
      }

      if (solvedCount == 4) {
        break;
      } else if (solvedCount == 1 && solvedEdgeFace != null) {
        // One edge solved - position it at back and apply appropriate U-perm
        switch (solvedEdgeFace) {
          case FacePosition.front:
            _applyMoves("U2");
            break;
          case FacePosition.right:
            _applyMoves("U");
            break;
          case FacePosition.left:
            _applyMoves("U'");
            break;
          default:
            break;
        }

        // Determine direction of 3-cycle
        // After positioning solved edge at back, check front edge
        final fEdge = _cube.getColor(FacePosition.front, 0, 1);
        final rCenter = _cube.getColor(FacePosition.right, 1, 1);

        if (fEdge == rCenter) {
          // Front edge should go to right -> clockwise
          _applyMoves(_uaPerm);
        } else {
          // Counter-clockwise
          _applyMoves(_ubPerm);
        }
      } else if (solvedCount == 0) {
        // No edges in place - this is H-perm or Z-perm
        // Check if opposite edges should swap (H-perm)
        final fEdge = _cube.getColor(FacePosition.front, 0, 1);
        final bCenter = _cube.getColor(FacePosition.back, 1, 1);

        if (fEdge == bCenter) {
          // H-perm: opposite edges swap
          // Ua-perm twice with U2 between
          _applyMoves(_uaPerm);
          _applyMoves("U2");
          _applyMoves(_uaPerm);
        } else {
          // Z-perm: adjacent edges swap
          // Try Ua and check, if not solved try Ub
          _applyMoves(_uaPerm);
          if (!_isPLLSolved()) {
            // Undo and try different approach
            _applyMoves("U");
            _applyMoves(_uaPerm);
          }
        }
      } else {
        // Multiple edges in place but not all - unlikely case, rotate
        _applyMoves("U");
      }
    }
  }

  void _finalAlignment() {
    // Make final U adjustment to align everything
    for (int i = 0; i < 4; i++) {
      if (_isPLLSolved()) return;
      _applyMoves("U");
    }
  }

  void _applyMoves(String notation) {
    if (notation.isEmpty) return;
    for (final token in notation.split(' ').where((s) => s.isNotEmpty)) {
      try {
        final move = Move.fromNotation(token);
        _cube.applyMove(move);
        _moves.add(move);
      } catch (e) {
        // Skip invalid moves
      }
    }
  }
}
