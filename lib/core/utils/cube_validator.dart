import '../../domain/models/cube_model.dart';
import '../constants/cube_colors.dart';

/// Validation result for a cube state
class CubeValidationResult {
  final bool isValid;
  final List<String> errors;
  final List<ValidationIssue> issues;

  const CubeValidationResult({
    required this.isValid,
    this.errors = const [],
    this.issues = const [],
  });

  factory CubeValidationResult.valid() =>
      const CubeValidationResult(isValid: true);

  factory CubeValidationResult.invalid(List<String> errors,
      [List<ValidationIssue> issues = const []]) =>
      CubeValidationResult(isValid: false, errors: errors, issues: issues);
}

/// Represents a specific validation issue at a position
class ValidationIssue {
  final FacePosition face;
  final int row;
  final int col;
  final String message;

  const ValidationIssue({
    required this.face,
    required this.row,
    required this.col,
    required this.message,
  });
}

/// Validates Rubik's cube states
class CubeValidator {
  /// Validate a 3x3 cube state
  static CubeValidationResult validate3x3(CubeModel cube) {
    if (cube.size != 3) {
      return CubeValidationResult.invalid(['Cube must be 3x3']);
    }

    final errors = <String>[];
    final issues = <ValidationIssue>[];

    // Check color counts (must have exactly 9 of each color)
    final counts = cube.colorCounts;
    for (final color in CubeColor.values) {
      final count = counts[color] ?? 0;
      if (count != 9) {
        errors.add('${color.displayName}: $count stickers (expected 9)');
      }
    }

    if (errors.isNotEmpty) {
      return CubeValidationResult.invalid(errors, issues);
    }

    // Check center pieces match standard configuration
    // Centers define the orientation of the cube
    final centerErrors = _validateCenters(cube);
    if (centerErrors.isNotEmpty) {
      errors.addAll(centerErrors);
    }

    // Check edge piece validity
    final edgeResult = _validateEdges(cube);
    errors.addAll(edgeResult.errors);
    issues.addAll(edgeResult.issues);

    // Check corner piece validity
    final cornerResult = _validateCorners(cube);
    errors.addAll(cornerResult.errors);
    issues.addAll(cornerResult.issues);

    if (errors.isEmpty) {
      return CubeValidationResult.valid();
    }

    return CubeValidationResult.invalid(errors, issues);
  }

  /// Validate center pieces
  /// Enforces standard orientation: White on Up, Green on Front
  static List<String> _validateCenters(CubeModel cube) {
    final errors = <String>[];

    // Get all center colors
    final centerMap = <FacePosition, CubeColor>{};
    for (final face in FacePosition.values) {
      centerMap[face] = cube.getCenterColor(face);
    }

    // ENFORCE STANDARD ORIENTATION:
    // White MUST be on Up face, Green MUST be on Front face
    // This is required for the Kociemba solver to work correctly

    final upCenter = centerMap[FacePosition.up];
    final frontCenter = centerMap[FacePosition.front];

    if (upCenter != CubeColor.white) {
      errors.add('Top face center must be WHITE. Currently: ${upCenter?.displayName ?? "unknown"}. '
          'Hold your cube with the white center facing up.');
    }

    if (frontCenter != CubeColor.green) {
      errors.add('Front face center must be GREEN. Currently: ${frontCenter?.displayName ?? "unknown"}. '
          'Hold your cube with the green center facing you.');
    }

    // If orientation is wrong, don't check further
    if (errors.isNotEmpty) {
      return errors;
    }

    // Also verify all other centers are correct for this orientation
    final expectedCenters = <FacePosition, CubeColor>{
      FacePosition.up: CubeColor.white,
      FacePosition.down: CubeColor.yellow,
      FacePosition.front: CubeColor.green,
      FacePosition.back: CubeColor.blue,
      FacePosition.left: CubeColor.orange,
      FacePosition.right: CubeColor.red,
    };

    for (final entry in expectedCenters.entries) {
      if (centerMap[entry.key] != entry.value) {
        errors.add('${entry.key.name.toUpperCase()} face center must be ${entry.value.displayName}. '
            'Currently: ${centerMap[entry.key]?.displayName ?? "unknown"}');
      }
    }

    return errors;
  }

  /// Validate edge pieces
  static _ValidationErrors _validateEdges(CubeModel cube) {
    final errors = <String>[];
    final issues = <ValidationIssue>[];

    // For a valid cube, each edge piece must exist exactly once
    // and edge orientation parity must be correct

    // Get all 12 edge pieces with their positions
    final edges = _getEdgePiecesWithPositions(cube);

    // Check for duplicate edges
    final seenEdges = <String, _EdgePieceWithPosition>{};
    for (final edge in edges) {
      final normalized = _normalizeEdge(edge.piece);
      if (seenEdges.containsKey(normalized)) {
        final first = seenEdges[normalized]!;
        errors.add(
          'Duplicate edge ${edge.piece.color1.displayName}/${edge.piece.color2.displayName}: '
          'found at ${first.position} and ${edge.position}'
        );
      } else {
        seenEdges[normalized] = edge;
      }
    }

    // Check edge orientation parity (sum of orientations must be even)
    // This is a simplified check - full validation is complex

    return _ValidationErrors(errors, issues);
  }

  /// Validate corner pieces
  static _ValidationErrors _validateCorners(CubeModel cube) {
    final errors = <String>[];
    final issues = <ValidationIssue>[];

    // Get all 8 corner pieces with positions
    final corners = _getCornerPiecesWithPositions(cube);

    // Check for duplicate corners
    final seenCorners = <String, _CornerPieceWithPosition>{};
    for (final corner in corners) {
      final normalized = _normalizeCorner(corner.piece);
      if (seenCorners.containsKey(normalized)) {
        final first = seenCorners[normalized]!;
        errors.add(
          'Duplicate corner ${corner.piece.color1.displayName}/${corner.piece.color2.displayName}/${corner.piece.color3.displayName}: '
          'found at ${first.position} and ${corner.position}'
        );
      } else {
        seenCorners[normalized] = corner;
      }
    }

    // Check for invalid corner combinations
    // (e.g., two opposite colors can't be on the same corner)
    for (final corner in corners) {
      final opposites = _getOppositeColorsInCorner(corner.piece);
      if (opposites != null) {
        errors.add(
          'Invalid corner at ${corner.position}: '
          '${opposites.$1.displayName} and ${opposites.$2.displayName} are opposite colors and cannot be on the same piece'
        );
      }
    }

    return _ValidationErrors(errors, issues);
  }

  /// Get all 12 edge pieces with position info
  static List<_EdgePieceWithPosition> _getEdgePiecesWithPositions(CubeModel cube) {
    return [
      // Top layer edges
      _EdgePieceWithPosition(
        _EdgePiece(cube.getColor(FacePosition.up, 0, 1), cube.getColor(FacePosition.back, 0, 1)),
        'TOP-BACK',
      ),
      _EdgePieceWithPosition(
        _EdgePiece(cube.getColor(FacePosition.up, 1, 2), cube.getColor(FacePosition.right, 0, 1)),
        'TOP-RIGHT',
      ),
      _EdgePieceWithPosition(
        _EdgePiece(cube.getColor(FacePosition.up, 2, 1), cube.getColor(FacePosition.front, 0, 1)),
        'TOP-FRONT',
      ),
      _EdgePieceWithPosition(
        _EdgePiece(cube.getColor(FacePosition.up, 1, 0), cube.getColor(FacePosition.left, 0, 1)),
        'TOP-LEFT',
      ),
      // Middle layer edges
      _EdgePieceWithPosition(
        _EdgePiece(cube.getColor(FacePosition.front, 1, 2), cube.getColor(FacePosition.right, 1, 0)),
        'FRONT-RIGHT',
      ),
      _EdgePieceWithPosition(
        _EdgePiece(cube.getColor(FacePosition.front, 1, 0), cube.getColor(FacePosition.left, 1, 2)),
        'FRONT-LEFT',
      ),
      _EdgePieceWithPosition(
        _EdgePiece(cube.getColor(FacePosition.back, 1, 0), cube.getColor(FacePosition.right, 1, 2)),
        'BACK-RIGHT',
      ),
      _EdgePieceWithPosition(
        _EdgePiece(cube.getColor(FacePosition.back, 1, 2), cube.getColor(FacePosition.left, 1, 0)),
        'BACK-LEFT',
      ),
      // Bottom layer edges
      _EdgePieceWithPosition(
        _EdgePiece(cube.getColor(FacePosition.down, 0, 1), cube.getColor(FacePosition.front, 2, 1)),
        'BOTTOM-FRONT',
      ),
      _EdgePieceWithPosition(
        _EdgePiece(cube.getColor(FacePosition.down, 1, 2), cube.getColor(FacePosition.right, 2, 1)),
        'BOTTOM-RIGHT',
      ),
      _EdgePieceWithPosition(
        _EdgePiece(cube.getColor(FacePosition.down, 2, 1), cube.getColor(FacePosition.back, 2, 1)),
        'BOTTOM-BACK',
      ),
      _EdgePieceWithPosition(
        _EdgePiece(cube.getColor(FacePosition.down, 1, 0), cube.getColor(FacePosition.left, 2, 1)),
        'BOTTOM-LEFT',
      ),
    ];
  }

  /// Get all 8 corner pieces with position info
  static List<_CornerPieceWithPosition> _getCornerPiecesWithPositions(CubeModel cube) {
    return [
      // Top layer corners
      _CornerPieceWithPosition(
        _CornerPiece(
          cube.getColor(FacePosition.up, 0, 0),
          cube.getColor(FacePosition.left, 0, 0),
          cube.getColor(FacePosition.back, 0, 2),
        ),
        'TOP-LEFT-BACK',
      ),
      _CornerPieceWithPosition(
        _CornerPiece(
          cube.getColor(FacePosition.up, 0, 2),
          cube.getColor(FacePosition.back, 0, 0),
          cube.getColor(FacePosition.right, 0, 2),
        ),
        'TOP-RIGHT-BACK',
      ),
      _CornerPieceWithPosition(
        _CornerPiece(
          cube.getColor(FacePosition.up, 2, 2),
          cube.getColor(FacePosition.right, 0, 0),
          cube.getColor(FacePosition.front, 0, 2),
        ),
        'TOP-RIGHT-FRONT',
      ),
      _CornerPieceWithPosition(
        _CornerPiece(
          cube.getColor(FacePosition.up, 2, 0),
          cube.getColor(FacePosition.front, 0, 0),
          cube.getColor(FacePosition.left, 0, 2),
        ),
        'TOP-LEFT-FRONT',
      ),
      // Bottom layer corners
      _CornerPieceWithPosition(
        _CornerPiece(
          cube.getColor(FacePosition.down, 0, 0),
          cube.getColor(FacePosition.front, 2, 0),
          cube.getColor(FacePosition.left, 2, 2),
        ),
        'BOTTOM-LEFT-FRONT',
      ),
      _CornerPieceWithPosition(
        _CornerPiece(
          cube.getColor(FacePosition.down, 0, 2),
          cube.getColor(FacePosition.right, 2, 0),
          cube.getColor(FacePosition.front, 2, 2),
        ),
        'BOTTOM-RIGHT-FRONT',
      ),
      _CornerPieceWithPosition(
        _CornerPiece(
          cube.getColor(FacePosition.down, 2, 2),
          cube.getColor(FacePosition.back, 2, 0),
          cube.getColor(FacePosition.right, 2, 2),
        ),
        'BOTTOM-RIGHT-BACK',
      ),
      _CornerPieceWithPosition(
        _CornerPiece(
          cube.getColor(FacePosition.down, 2, 0),
          cube.getColor(FacePosition.left, 2, 0),
          cube.getColor(FacePosition.back, 2, 2),
        ),
        'BOTTOM-LEFT-BACK',
      ),
    ];
  }

  static String _normalizeEdge(_EdgePiece edge) {
    final colors = [edge.color1.index, edge.color2.index];
    colors.sort();
    return colors.join('-');
  }

  static String _normalizeCorner(_CornerPiece corner) {
    final colors = [corner.color1.index, corner.color2.index, corner.color3.index];
    colors.sort();
    return colors.join('-');
  }

  /// Returns the pair of opposite colors if found in corner, null otherwise
  static (CubeColor, CubeColor)? _getOppositeColorsInCorner(_CornerPiece corner) {
    final colors = [corner.color1, corner.color2, corner.color3];

    // Check for opposite color pairs
    final opposites = [
      (CubeColor.white, CubeColor.yellow),
      (CubeColor.green, CubeColor.blue),
      (CubeColor.red, CubeColor.orange),
    ];

    for (final pair in opposites) {
      if (colors.contains(pair.$1) && colors.contains(pair.$2)) {
        return pair;
      }
    }
    return null;
  }
}

class _EdgePiece {
  final CubeColor color1;
  final CubeColor color2;

  _EdgePiece(this.color1, this.color2);
}

class _EdgePieceWithPosition {
  final _EdgePiece piece;
  final String position;

  _EdgePieceWithPosition(this.piece, this.position);
}

class _CornerPiece {
  final CubeColor color1;
  final CubeColor color2;
  final CubeColor color3;

  _CornerPiece(this.color1, this.color2, this.color3);
}

class _CornerPieceWithPosition {
  final _CornerPiece piece;
  final String position;

  _CornerPieceWithPosition(this.piece, this.position);
}

class _ValidationErrors {
  final List<String> errors;
  final List<ValidationIssue> issues;

  _ValidationErrors(this.errors, this.issues);
}
