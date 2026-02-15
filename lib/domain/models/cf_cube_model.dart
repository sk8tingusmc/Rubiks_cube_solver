import 'dart:typed_data';
import 'cube_model.dart';
import 'move.dart';
import '../../core/constants/cube_colors.dart';

/// CFOP-specific Cube Model
///
/// Uses physical x2 rotation to put Yellow on top for CFOP solving.
/// This is equivalent to the speedcubing standard of White-Down/Yellow-Up.
class CFCubeModel {
  /// Internal cube state with yellow on top (physically rotated)
  late final Uint8List _stickers;

  CFCubeModel._(this._stickers);

  /// Create from a standard CubeModel (White=Up)
  /// Physically rotates the cube state by x2 so Yellow is on top
  factory CFCubeModel.fromStandard(CubeModel standard) {
    // Standard orientation: U=White, D=Yellow, F=Green, B=Blue, L=Orange, R=Red
    // CFOP orientation:     U=Yellow, D=White, F=Green, B=Blue, L=Red, R=Orange
    // This is an x2 rotation (180° around X axis)

    final rotated = Uint8List(54);

    // Helper to get sticker from standard cube
    int getStd(FacePosition face, int row, int col) {
      return standard.getColor(face, row, col).index;
    }

    // Helper to set sticker in rotated state
    void setRot(int faceIdx, int row, int col, int colorIdx) {
      rotated[faceIdx * 9 + row * 3 + col] = colorIdx;
    }

    // After x2 rotation:
    // old U -> new D (rotated 180°), old D -> new U (rotated 180°)
    // old F -> new F (rotated 180°), old B -> new B (rotated 180°)
    // old L -> new R (rotated 180°), old R -> new L (rotated 180°)

    for (int row = 0; row < 3; row++) {
      for (int col = 0; col < 3; col++) {
        // U (old) -> D (new), rotated 180°
        setRot(1, 2 - row, 2 - col, getStd(FacePosition.up, row, col));
        // D (old) -> U (new), rotated 180°
        setRot(0, 2 - row, 2 - col, getStd(FacePosition.down, row, col));
        // F (old) -> F (new), rotated 180°
        setRot(2, 2 - row, 2 - col, getStd(FacePosition.front, row, col));
        // B (old) -> B (new), rotated 180°
        setRot(3, 2 - row, 2 - col, getStd(FacePosition.back, row, col));
        // L (old) -> R (new), rotated 180°
        setRot(5, 2 - row, 2 - col, getStd(FacePosition.left, row, col));
        // R (old) -> L (new), rotated 180°
        setRot(4, 2 - row, 2 - col, getStd(FacePosition.right, row, col));
      }
    }

    return CFCubeModel._(rotated);
  }

  /// Get color at position using CFOP orientation (Yellow=Up)
  CubeColor getColor(FacePosition face, int row, int col) {
    final faceIndex = _faceToIndex(face);
    final stickerIndex = faceIndex * 9 + row * 3 + col;
    return CubeColor.values[_stickers[stickerIndex]];
  }

  /// Set color at position
  void setColor(FacePosition face, int row, int col, CubeColor color) {
    final faceIndex = _faceToIndex(face);
    final stickerIndex = faceIndex * 9 + row * 3 + col;
    _stickers[stickerIndex] = color.index;
  }

  /// Get face as 2D array
  List<List<CubeColor>> getFace(FacePosition face) {
    final result = <List<CubeColor>>[];
    for (int row = 0; row < 3; row++) {
      final rowColors = <CubeColor>[];
      for (int col = 0; col < 3; col++) {
        rowColors.add(getColor(face, row, col));
      }
      result.add(rowColors);
    }
    return result;
  }

  /// Set face from 2D array
  void setFace(FacePosition face, List<List<CubeColor>> colors) {
    for (int row = 0; row < 3; row++) {
      for (int col = 0; col < 3; col++) {
        setColor(face, row, col, colors[row][col]);
      }
    }
  }

  int _faceToIndex(FacePosition face) {
    return switch (face) {
      FacePosition.up => 0,
      FacePosition.down => 1,
      FacePosition.front => 2,
      FacePosition.back => 3,
      FacePosition.left => 4,
      FacePosition.right => 5,
    };
  }

  /// Apply a move to this cube (in CFOP orientation)
  void applyMove(Move move) {
    _rotateFace(move.face, move.direction);
    _rotateAdjacentStickers(move.face, move.direction);
  }

  void _rotateFace(FacePosition face, MoveDirection direction) {
    final faceColors = getFace(face);
    final rotated = _rotateMatrix(faceColors, direction);
    setFace(face, rotated);
  }

  List<List<CubeColor>> _rotateMatrix(List<List<CubeColor>> matrix, MoveDirection direction) {
    final result = List.generate(3, (_) => List<CubeColor>.filled(3, CubeColor.white));

    switch (direction) {
      case MoveDirection.clockwise:
        for (int i = 0; i < 3; i++) {
          for (int j = 0; j < 3; j++) {
            result[j][2 - i] = matrix[i][j];
          }
        }
      case MoveDirection.counterClockwise:
        for (int i = 0; i < 3; i++) {
          for (int j = 0; j < 3; j++) {
            result[2 - j][i] = matrix[i][j];
          }
        }
      case MoveDirection.double:
        for (int i = 0; i < 3; i++) {
          for (int j = 0; j < 3; j++) {
            result[2 - i][2 - j] = matrix[i][j];
          }
        }
    }

    return result;
  }

  void _rotateAdjacentStickers(FacePosition face, MoveDirection direction) {
    final adj = _getAdjacentPositions(face);
    // Note: the shift direction in this loop is opposite to clockwise,
    // so we need 3 shifts for CW and 1 shift for CCW
    final times = switch (direction) {
      MoveDirection.clockwise => 3,
      MoveDirection.counterClockwise => 1,
      MoveDirection.double => 2,
    };

    for (int t = 0; t < times; t++) {
      // Save first edge
      final temp = [
        getColor(adj[0][0].$1, adj[0][0].$2, adj[0][0].$3),
        getColor(adj[0][1].$1, adj[0][1].$2, adj[0][1].$3),
        getColor(adj[0][2].$1, adj[0][2].$2, adj[0][2].$3),
      ];

      // Shift edges
      for (int i = 0; i < 3; i++) {
        for (int j = 0; j < 3; j++) {
          final src = adj[(i + 1) % 4][j];
          final dst = adj[i][j];
          setColor(dst.$1, dst.$2, dst.$3, getColor(src.$1, src.$2, src.$3));
        }
      }

      // Place saved edge
      for (int j = 0; j < 3; j++) {
        final dst = adj[3][j];
        setColor(dst.$1, dst.$2, dst.$3, temp[j]);
      }
    }
  }

  List<List<(FacePosition, int, int)>> _getAdjacentPositions(FacePosition face) {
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

  /// Check if the cube is solved (in CFOP orientation)
  bool get isSolved {
    // Check each face has uniform color
    for (final face in FacePosition.values) {
      final centerColor = getColor(face, 1, 1);
      for (int row = 0; row < 3; row++) {
        for (int col = 0; col < 3; col++) {
          if (getColor(face, row, col) != centerColor) {
            return false;
          }
        }
      }
    }
    return true;
  }

  /// Apply a y rotation (whole cube rotation around Y axis)
  /// y = clockwise when looking from top: F->L, L->B, B->R, R->F
  void applyYRotation(MoveDirection direction) {
    final times = switch (direction) {
      MoveDirection.clockwise => 1,
      MoveDirection.counterClockwise => 3,
      MoveDirection.double => 2,
    };

    for (int t = 0; t < times; t++) {
      // Save front face
      final frontFace = getFace(FacePosition.front);

      // Cycle side faces: F <- R <- B <- L <- F
      setFace(FacePosition.front, getFace(FacePosition.right));
      setFace(FacePosition.right, getFace(FacePosition.back));
      setFace(FacePosition.back, getFace(FacePosition.left));
      setFace(FacePosition.left, frontFace);

      // Rotate U face clockwise
      final uFace = getFace(FacePosition.up);
      setFace(FacePosition.up, _rotateMatrix(uFace, MoveDirection.clockwise));

      // Rotate D face counter-clockwise
      final dFace = getFace(FacePosition.down);
      setFace(FacePosition.down, _rotateMatrix(dFace, MoveDirection.counterClockwise));
    }
  }

  /// Apply an x rotation (whole cube rotation around X axis)
  /// x = clockwise when looking from right: F->U, U->B, B->D, D->F
  void applyXRotation(MoveDirection direction) {
    final times = switch (direction) {
      MoveDirection.clockwise => 1,
      MoveDirection.counterClockwise => 3,
      MoveDirection.double => 2,
    };

    for (int t = 0; t < times; t++) {
      // Save front face
      final frontFace = getFace(FacePosition.front);

      // Cycle vertical faces: F <- D <- B(rotated 180) <- U <- F
      setFace(FacePosition.front, getFace(FacePosition.down));
      setFace(FacePosition.down, _rotateMatrix(getFace(FacePosition.back), MoveDirection.double));
      setFace(FacePosition.back, _rotateMatrix(getFace(FacePosition.up), MoveDirection.double));
      setFace(FacePosition.up, frontFace);

      // Rotate R face clockwise
      final rFace = getFace(FacePosition.right);
      setFace(FacePosition.right, _rotateMatrix(rFace, MoveDirection.clockwise));

      // Rotate L face counter-clockwise
      final lFace = getFace(FacePosition.left);
      setFace(FacePosition.left, _rotateMatrix(lFace, MoveDirection.counterClockwise));
    }
  }

  /// Convert a CFOP move to standard notation
  /// CFOP (yellow-up): U=yellow, D=white, L=red, R=orange
  /// Standard (white-up): U=white, D=yellow, L=orange, R=red
  /// After x2 rotation: CFOP R -> Standard L, CFOP L -> Standard R
  static Move cfopToStandardMove(Move cfopMove) {
    final standardFace = switch (cfopMove.face) {
      FacePosition.up => FacePosition.down,
      FacePosition.down => FacePosition.up,
      FacePosition.front => FacePosition.front,
      FacePosition.back => FacePosition.back,
      FacePosition.left => FacePosition.right,
      FacePosition.right => FacePosition.left,
    };
    return Move(standardFace, cfopMove.direction);
  }
}
