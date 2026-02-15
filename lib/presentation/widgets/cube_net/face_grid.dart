import 'package:flutter/material.dart';
import '../../../app/theme/app_theme.dart';
import '../../../core/constants/cube_colors.dart';
import '../../../domain/models/cube_model.dart';
import '../../../domain/models/cf_cube_model.dart';
import '../../../domain/algorithms/all_solvers.dart';

/// Renders a single face of the cube as a grid
class FaceGrid extends StatelessWidget {
  final CubeModel cube;
  final FacePosition face;
  final double size;
  final void Function(int row, int col)? onStickerTap;
  final bool showLabel;
  final bool interactive;
  final SolverType solverType;

  const FaceGrid({
    super.key,
    required this.cube,
    required this.face,
    this.size = 100,
    this.onStickerTap,
    this.showLabel = false,
    this.interactive = true,
    this.solverType = SolverType.kociemba,
  });

  @override
  Widget build(BuildContext context) {
    final n = cube.size;
    final stickerSize = (size - (n + 1) * 2) / n; // Account for gaps

    // Create CFCubeModel wrapper for yellow-top orientation (CFOP/Beginner)
    final cfCubeModel = solverType.usesYellowTopOrientation
        ? CFCubeModel.fromStandard(cube)
        : null;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (showLabel)
          Padding(
            padding: const EdgeInsets.only(bottom: AppTheme.spacingXs),
            child: Text(
              face.displayName,
              style: const TextStyle(
                color: AppTheme.textSecondary,
                fontSize: 12,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        CustomPaint(
          painter: _OrientationIndicatorPainter(
            face: face,
            cube: cube,
            solverType: solverType,
          ),
          child: Container(
            width: size,
            height: size,
            decoration: BoxDecoration(
              color: Colors.black,
              borderRadius: BorderRadius.circular(4),
            ),
            padding: const EdgeInsets.all(2),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: List.generate(n, (row) {
                return Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: List.generate(n, (col) {
                    // Use CFCubeModel for color lookup when yellow-top orientation
                    final color = cfCubeModel != null
                        ? cfCubeModel.getColor(face, row, col)
                        : cube.getColor(face, row, col);
                    return GestureDetector(
                      onTap: interactive && onStickerTap != null
                          ? () => onStickerTap!(row, col)
                          : null,
                      child: _Sticker(
                        color: color.color,
                        size: stickerSize,
                      ),
                    );
                  }),
                );
              }),
            ),
          ),
        ),
      ],
    );
  }
}

class _Sticker extends StatelessWidget {
  final Color color;
  final double size;

  const _Sticker({
    required this.color,
    required this.size,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(3),
        border: Border.all(
          color: Colors.black26,
          width: 0.5,
        ),
      ),
    );
  }
}

/// Small preview face for status display
class FacePreview extends StatelessWidget {
  final CubeModel cube;
  final FacePosition face;
  final double size;
  final SolverType solverType;

  const FacePreview({
    super.key,
    required this.cube,
    required this.face,
    this.size = 40,
    this.solverType = SolverType.kociemba,
  });

  @override
  Widget build(BuildContext context) {
    return FaceGrid(
      cube: cube,
      face: face,
      size: size,
      interactive: false,
      solverType: solverType,
    );
  }
}

/// Custom painter for orientation indicator lines around each face
class _OrientationIndicatorPainter extends CustomPainter {
  final FacePosition face;
  final CubeModel cube;
  final SolverType solverType;

  _OrientationIndicatorPainter({
    required this.face,
    required this.cube,
    this.solverType = SolverType.kociemba,
  });

  @override
  void paint(Canvas canvas, Size size) {
    const lineWidth = 2.0;
    const gap = 2.0;

    // Get adjacent face colors based on the current face
    final (topColor, rightColor, bottomColor, leftColor) = _getAdjacentColors();

    // Top line (horizontal)
    if (topColor != null) {
      final paint = Paint()
        ..color = topColor
        ..strokeWidth = lineWidth
        ..style = PaintingStyle.stroke;

      canvas.drawLine(
        Offset(size.width * 0.3, -gap),
        Offset(size.width * 0.7, -gap),
        paint,
      );
    }

    // Right line (vertical)
    if (rightColor != null) {
      final paint = Paint()
        ..color = rightColor
        ..strokeWidth = lineWidth
        ..style = PaintingStyle.stroke;

      canvas.drawLine(
        Offset(size.width + gap, size.height * 0.3),
        Offset(size.width + gap, size.height * 0.7),
        paint,
      );
    }

    // Bottom line (horizontal)
    if (bottomColor != null) {
      final paint = Paint()
        ..color = bottomColor
        ..strokeWidth = lineWidth
        ..style = PaintingStyle.stroke;

      canvas.drawLine(
        Offset(size.width * 0.3, size.height + gap),
        Offset(size.width * 0.7, size.height + gap),
        paint,
      );
    }

    // Left line (vertical)
    if (leftColor != null) {
      final paint = Paint()
        ..color = leftColor
        ..strokeWidth = lineWidth
        ..style = PaintingStyle.stroke;

      canvas.drawLine(
        Offset(-gap, size.height * 0.3),
        Offset(-gap, size.height * 0.7),
        paint,
      );
    }
  }

  /// Returns (top, right, bottom, left) adjacent face center colors
  (Color?, Color?, Color?, Color?) _getAdjacentColors() {
    // Create CFCubeModel wrapper for yellow-top orientation (CFOP/Beginner)
    final cfCubeModel = solverType.usesYellowTopOrientation
        ? CFCubeModel.fromStandard(cube)
        : null;

    // Helper to get center color with correct orientation
    Color getCenter(FacePosition f) {
      if (cfCubeModel != null) {
        return cfCubeModel.getColor(f, 1, 1).color;
      }
      return cube.getCenterColor(f).color;
    }

    // Standard Rubik's cube orientation:
    // When looking at each face, return the colors of adjacent faces
    switch (face) {
      case FacePosition.up:
        // Top face: back on top, right on right, front on bottom, left on left
        return (
          getCenter(FacePosition.back),
          getCenter(FacePosition.right),
          getCenter(FacePosition.front),
          getCenter(FacePosition.left),
        );
      case FacePosition.down:
        // Bottom face: front on top, right on right, back on bottom, left on left
        return (
          getCenter(FacePosition.front),
          getCenter(FacePosition.right),
          getCenter(FacePosition.back),
          getCenter(FacePosition.left),
        );
      case FacePosition.front:
        // Front face: up on top, right on right, down on bottom, left on left
        return (
          getCenter(FacePosition.up),
          getCenter(FacePosition.right),
          getCenter(FacePosition.down),
          getCenter(FacePosition.left),
        );
      case FacePosition.back:
        // Back face: up on top, left on right, down on bottom, right on left (mirrored)
        return (
          getCenter(FacePosition.up),
          getCenter(FacePosition.left),
          getCenter(FacePosition.down),
          getCenter(FacePosition.right),
        );
      case FacePosition.left:
        // Left face: up on top, front on right, down on bottom, back on left
        return (
          getCenter(FacePosition.up),
          getCenter(FacePosition.front),
          getCenter(FacePosition.down),
          getCenter(FacePosition.back),
        );
      case FacePosition.right:
        // Right face: up on top, back on right, down on bottom, front on left
        return (
          getCenter(FacePosition.up),
          getCenter(FacePosition.back),
          getCenter(FacePosition.down),
          getCenter(FacePosition.front),
        );
    }
  }

  @override
  bool shouldRepaint(covariant _OrientationIndicatorPainter oldDelegate) {
    return oldDelegate.face != face ||
           oldDelegate.cube != cube ||
           oldDelegate.solverType != solverType;
  }
}
