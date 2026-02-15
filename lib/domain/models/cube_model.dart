import 'dart:typed_data';
import '../../core/constants/cube_colors.dart';

/// Represents a Rubik's cube state
/// Uses efficient Uint8List storage (each byte = one sticker color index)
class CubeModel {
  /// Cube size (3 for 3x3)
  final int size;

  /// Flattened state: 6 * size * size stickers
  /// Order: U, D, F, B, L, R
  /// Each face reads left-to-right, top-to-bottom
  final Uint8List _state;

  CubeModel._internal(this.size, this._state);

  /// Create a blank cube with centers pre-set to correct colors
  /// Centers are locked and cannot be changed by the user
  factory CubeModel.blank(int size) {
    final state = Uint8List(6 * size * size);
    // Default to white (index 0) for all stickers

    // Pre-set center stickers to correct colors (for 3x3)
    if (size == 3) {
      final center = size ~/ 2; // = 1 for 3x3
      final faceSize = size * size; // = 9 for 3x3

      for (int face = 0; face < 6; face++) {
        final position = FacePosition.values[face];
        final centerColor = position.solvedCenterColor;
        final centerIndex = face * faceSize + center * size + center;
        state[centerIndex] = centerColor.index;
      }
    }

    return CubeModel._internal(size, state);
  }

  /// Create a solved cube with standard colors
  factory CubeModel.solved(int size) {
    final state = Uint8List(6 * size * size);
    final faceSize = size * size;

    for (int face = 0; face < 6; face++) {
      final position = FacePosition.values[face];
      final colorIndex = position.solvedCenterColor.index;
      for (int i = 0; i < faceSize; i++) {
        state[face * faceSize + i] = colorIndex;
      }
    }

    return CubeModel._internal(size, state);
  }

  /// Create a copy of this cube
  CubeModel copy() {
    return CubeModel._internal(size, Uint8List.fromList(_state));
  }

  /// Get stickers per face
  int get stickersPerFace => size * size;

  /// Total stickers
  int get totalStickers => 6 * stickersPerFace;

  /// Get color at position
  CubeColor getColor(FacePosition face, int row, int col) {
    final index = _getIndex(face, row, col);
    return CubeColor.values[_state[index]];
  }

  /// Set color at position
  void setColor(FacePosition face, int row, int col, CubeColor color) {
    final index = _getIndex(face, row, col);
    _state[index] = color.index;
  }

  /// Get entire face as 2D list
  List<List<CubeColor>> getFace(FacePosition face) {
    final result = <List<CubeColor>>[];
    for (int row = 0; row < size; row++) {
      final rowColors = <CubeColor>[];
      for (int col = 0; col < size; col++) {
        rowColors.add(getColor(face, row, col));
      }
      result.add(rowColors);
    }
    return result;
  }

  /// Set entire face from 2D list
  void setFace(FacePosition face, List<List<CubeColor>> colors) {
    for (int row = 0; row < size; row++) {
      for (int col = 0; col < size; col++) {
        setColor(face, row, col, colors[row][col]);
      }
    }
  }

  /// Get center color of a face (for validation)
  CubeColor getCenterColor(FacePosition face) {
    final center = size ~/ 2;
    return getColor(face, center, center);
  }

  /// Check if position is the center sticker (which is locked)
  bool isCenterPosition(int row, int col) {
    final center = size ~/ 2;
    return row == center && col == center;
  }

  /// Check if all stickers have been assigned valid colors (9 of each color)
  bool get isComplete {
    return hasValidColorCounts;
  }

  /// Count stickers of each color
  Map<CubeColor, int> get colorCounts {
    final counts = <CubeColor, int>{};
    for (final color in CubeColor.values) {
      counts[color] = 0;
    }
    for (int i = 0; i < _state.length; i++) {
      final color = CubeColor.values[_state[i]];
      counts[color] = counts[color]! + 1;
    }
    return counts;
  }

  /// Check if cube has valid color counts (9 of each color for 3x3)
  bool get hasValidColorCounts {
    final counts = colorCounts;
    final expectedCount = stickersPerFace;
    return counts.values.every((count) => count == expectedCount);
  }

  /// Convert to Kociemba-style notation string
  /// Order: URFDLB (Up, Right, Front, Down, Left, Back)
  String toKociembaString() {
    final buffer = StringBuffer();

    // Kociemba order: U, R, F, D, L, B
    final kociembaOrder = [
      FacePosition.up,
      FacePosition.right,
      FacePosition.front,
      FacePosition.down,
      FacePosition.left,
      FacePosition.back,
    ];

    for (final face in kociembaOrder) {
      for (int row = 0; row < size; row++) {
        for (int col = 0; col < size; col++) {
          final color = getColor(face, row, col);
          // Map color to face character based on center
          buffer.write(_colorToFaceChar(color));
        }
      }
    }

    return buffer.toString();
  }

  String _colorToFaceChar(CubeColor color) {
    // Map color to the face that has that color in solved state
    switch (color) {
      case CubeColor.white:
        return 'U';
      case CubeColor.yellow:
        return 'D';
      case CubeColor.green:
        return 'F';
      case CubeColor.blue:
        return 'B';
      case CubeColor.orange:
        return 'L';
      case CubeColor.red:
        return 'R';
    }
  }

  /// Check if cube is in solved state
  bool get isSolved {
    for (final face in FacePosition.values) {
      final expectedColor = face.solvedCenterColor;
      for (int row = 0; row < size; row++) {
        for (int col = 0; col < size; col++) {
          if (getColor(face, row, col) != expectedColor) {
            return false;
          }
        }
      }
    }
    return true;
  }

  int _getIndex(FacePosition face, int row, int col) {
    return face.index * stickersPerFace + row * size + col;
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other is! CubeModel) return false;
    if (size != other.size) return false;
    for (int i = 0; i < _state.length; i++) {
      if (_state[i] != other._state[i]) return false;
    }
    return true;
  }

  @override
  int get hashCode => Object.hash(size, Object.hashAll(_state));
}
