import '../../core/constants/cube_colors.dart';

/// Direction of a cube move
enum MoveDirection {
  clockwise,        // 90 degrees clockwise (no suffix)
  counterClockwise, // 90 degrees counter-clockwise (')
  double,           // 180 degrees (2)
}

/// Represents a single move on a Rubik's cube
class Move {
  /// Which face to rotate
  final FacePosition face;

  /// Direction of rotation
  final MoveDirection direction;

  const Move(this.face, this.direction);

  /// Parse from standard notation (e.g., "R", "R'", "R2", "U", "U'", "U2")
  factory Move.fromNotation(String notation) {
    if (notation.isEmpty) {
      throw ArgumentError('Empty move notation');
    }

    final faceChar = notation[0].toUpperCase();
    final face = FacePositionExtension.fromNotation(faceChar);

    MoveDirection direction;
    if (notation.length == 1) {
      direction = MoveDirection.clockwise;
    } else if (notation.endsWith("'") || notation.endsWith("'")) {
      direction = MoveDirection.counterClockwise;
    } else if (notation.endsWith('2')) {
      direction = MoveDirection.double;
    } else {
      throw ArgumentError('Unknown move notation: $notation');
    }

    return Move(face, direction);
  }

  /// Standard notation string
  String get notation {
    final suffix = switch (direction) {
      MoveDirection.clockwise => '',
      MoveDirection.counterClockwise => "'",
      MoveDirection.double => '2',
    };
    return '${face.notation}$suffix';
  }

  /// Human-readable description
  String get description {
    final directionText = switch (direction) {
      MoveDirection.clockwise => 'clockwise',
      MoveDirection.counterClockwise => 'counter-clockwise',
      MoveDirection.double => '180 degrees',
    };
    return 'Rotate ${face.displayName} face $directionText';
  }

  /// Short description for UI
  String get shortDescription {
    final directionText = switch (direction) {
      MoveDirection.clockwise => 'CW',
      MoveDirection.counterClockwise => 'CCW',
      MoveDirection.double => '180°',
    };
    return '${face.displayName} $directionText';
  }

  /// Get the inverse move
  Move get inverse {
    final newDirection = switch (direction) {
      MoveDirection.clockwise => MoveDirection.counterClockwise,
      MoveDirection.counterClockwise => MoveDirection.clockwise,
      MoveDirection.double => MoveDirection.double,
    };
    return Move(face, newDirection);
  }

  /// Alias for inverse - used for animation reversal
  Move get reversed => inverse;

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is Move && face == other.face && direction == other.direction;
  }

  @override
  int get hashCode => Object.hash(face, direction);

  @override
  String toString() => 'Move($notation)';
}

/// Parse a sequence of moves from notation string
/// e.g., "R U R' U'" or "R U R' U' R' F R2 U' R' U' R U R' F'"
List<Move> parseMoveSequence(String notation) {
  final moves = <Move>[];
  final parts = notation.trim().split(RegExp(r'\s+'));

  for (final part in parts) {
    if (part.isEmpty) continue;
    moves.add(Move.fromNotation(part));
  }

  return moves;
}

/// Convert a list of moves to notation string
String movesToNotation(List<Move> moves) {
  return moves.map((m) => m.notation).join(' ');
}
