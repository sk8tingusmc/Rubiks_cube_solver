import '../../models/move.dart';
import '../../models/cf_cube_model.dart';
import '../../../core/constants/cube_colors.dart';
import 'cfop_step.dart';

/// Solves OLL (Orient Last Layer) - makes top face all yellow
/// Uses 2-look OLL approach with verified algorithms
class OLLSolver implements CfopStep {
  @override
  String get name => 'OLL';

  late CFCubeModel _cube;
  final List<Move> _moves = [];

  @override
  List<Move> solve(CFCubeModel cube) {
    _cube = cube;
    _moves.clear();

    if (_isOLLSolved()) return [];

    // 2-Look OLL:
    // Step 1: Orient edges (make a cross on top)
    _orientEdges();

    // Step 2: Orient corners (make all yellow)
    _orientCorners();

    return List.from(_moves);
  }

  bool _isOLLSolved() {
    for (int row = 0; row < 3; row++) {
      for (int col = 0; col < 3; col++) {
        if (_cube.getColor(FacePosition.up, row, col) != CubeColor.yellow) {
          return false;
        }
      }
    }
    return true;
  }

  bool _hasYellowCross() {
    return _cube.getColor(FacePosition.up, 0, 1) == CubeColor.yellow &&
           _cube.getColor(FacePosition.up, 1, 0) == CubeColor.yellow &&
           _cube.getColor(FacePosition.up, 1, 2) == CubeColor.yellow &&
           _cube.getColor(FacePosition.up, 2, 1) == CubeColor.yellow;
  }

  void _orientEdges() {
    // F R U R' U' F' orients edges
    const edgeAlg = "F R U R' U' F'";

    for (int attempt = 0; attempt < 4 && !_hasYellowCross(); attempt++) {
      int yellowEdges = _countYellowEdges();

      if (yellowEdges == 0) {
        // Dot case - apply once to get L or line
        _applyMoves(edgeAlg);
      } else if (yellowEdges == 2) {
        bool ub = _cube.getColor(FacePosition.up, 0, 1) == CubeColor.yellow;
        bool ul = _cube.getColor(FacePosition.up, 1, 0) == CubeColor.yellow;
        bool ur = _cube.getColor(FacePosition.up, 1, 2) == CubeColor.yellow;
        bool uf = _cube.getColor(FacePosition.up, 2, 1) == CubeColor.yellow;

        if (ul && ur) {
          // Horizontal line - needs U then alg
          _applyMoves("U");
          _applyMoves(edgeAlg);
        } else if (ub && uf) {
          // Vertical line - apply alg
          _applyMoves(edgeAlg);
        } else {
          // L-shape - position L at back-left corner
          if (ul && ub) {
            // Already correct position
          } else if (ub && ur) {
            _applyMoves("U'");
          } else if (ur && uf) {
            _applyMoves("U2");
          } else if (uf && ul) {
            _applyMoves("U");
          }
          _applyMoves(edgeAlg);
        }
      }
    }
  }

  int _countYellowEdges() {
    int count = 0;
    if (_cube.getColor(FacePosition.up, 0, 1) == CubeColor.yellow) count++;
    if (_cube.getColor(FacePosition.up, 1, 0) == CubeColor.yellow) count++;
    if (_cube.getColor(FacePosition.up, 1, 2) == CubeColor.yellow) count++;
    if (_cube.getColor(FacePosition.up, 2, 1) == CubeColor.yellow) count++;
    return count;
  }

  void _orientCorners() {
    // Use Sune algorithm: R U R' U R U2 R'
    // This algorithm cycles through corner orientations
    // Apply it with different U setups until solved

    for (int attempt = 0; attempt < 8 && !_isOLLSolved(); attempt++) {
      int yellowCorners = _countYellowCorners();

      if (yellowCorners == 4) {
        break;
      }

      // Find a corner that is NOT yellow on top and has yellow on a side face
      // Position it at UFR, then apply Sune
      bool foundPosition = false;

      for (int u = 0; u < 4 && !foundPosition; u++) {
        // Check if UFR corner has yellow on R face (clockwise twist needed)
        if (_cube.getColor(FacePosition.right, 0, 0) == CubeColor.yellow) {
          // Apply Sune
          _applyMoves("R U R' U R U2 R'");
          foundPosition = true;
        }
        // Check if UFR corner has yellow on F face (counter-clockwise twist needed)
        else if (_cube.getColor(FacePosition.front, 0, 2) == CubeColor.yellow) {
          // Apply Anti-Sune
          _applyMoves("R U2 R' U' R U' R'");
          foundPosition = true;
        }
        // Check if UFR already has yellow on top
        else if (_cube.getColor(FacePosition.up, 2, 2) == CubeColor.yellow) {
          // This corner is fine, try next U position
          _applyMoves("U");
        } else {
          _applyMoves("U");
        }
      }

      // If we couldn't find a good position, just apply Sune to cycle
      if (!foundPosition) {
        _applyMoves("R U R' U R U2 R'");
      }
    }

    // Final check - if still not solved, try one more full cycle
    if (!_isOLLSolved()) {
      for (int i = 0; i < 6; i++) {
        if (_isOLLSolved()) break;
        _applyMoves("R U R' U R U2 R'");
      }
    }
  }

  int _countYellowCorners() {
    int count = 0;
    if (_cube.getColor(FacePosition.up, 0, 0) == CubeColor.yellow) count++;
    if (_cube.getColor(FacePosition.up, 0, 2) == CubeColor.yellow) count++;
    if (_cube.getColor(FacePosition.up, 2, 0) == CubeColor.yellow) count++;
    if (_cube.getColor(FacePosition.up, 2, 2) == CubeColor.yellow) count++;
    return count;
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
