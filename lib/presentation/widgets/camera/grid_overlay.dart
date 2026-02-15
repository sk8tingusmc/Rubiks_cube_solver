import 'package:flutter/material.dart';
import '../../../core/constants/cube_colors.dart';
import '../../../domain/services/color_detection_service.dart';

/// Grid overlay widget for camera scanning
/// Shows a 3x3 grid with detected colors in each cell
class GridOverlay extends StatelessWidget {
  final double size;
  final List<List<DetectedColor>>? detectedColors;

  const GridOverlay({
    super.key,
    required this.size,
    this.detectedColors,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter: _GridOverlayPainter(
          detectedColors: detectedColors,
        ),
        child: _buildColorGrid(),
      ),
    );
  }

  Widget _buildColorGrid() {
    return Padding(
      padding: const EdgeInsets.all(4),
      child: Column(
        children: List.generate(3, (row) {
          return Expanded(
            child: Row(
              children: List.generate(3, (col) {
                return Expanded(
                  child: Padding(
                    padding: const EdgeInsets.all(2),
                    child: _buildCell(row, col),
                  ),
                );
              }),
            ),
          );
        }),
      ),
    );
  }

  Widget _buildCell(int row, int col) {
    final detected = detectedColors != null &&
            row < detectedColors!.length &&
            col < detectedColors![row].length
        ? detectedColors![row][col]
        : null;

    if (detected == null || detected.color == null) {
      // No detection or uncertain - show semi-transparent
      return Container(
        decoration: BoxDecoration(
          color: Colors.black26,
          borderRadius: BorderRadius.circular(4),
          border: Border.all(
            color: Colors.white30,
            width: 1,
          ),
        ),
        child: detected != null
            ? Center(
                child: Icon(
                  Icons.help_outline,
                  color: Colors.white54,
                  size: 20,
                ),
              )
            : null,
      );
    }

    // Show detected color
    return Container(
      decoration: BoxDecoration(
        color: detected.color!.color,
        borderRadius: BorderRadius.circular(4),
        border: Border.all(
          color: detected.confidence > 0.7 ? Colors.white : Colors.orange,
          width: detected.confidence > 0.7 ? 2 : 3,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black26,
            blurRadius: 2,
            offset: const Offset(1, 1),
          ),
        ],
      ),
      child: detected.confidence < 0.7
          ? Center(
              child: Icon(
                Icons.warning_amber,
                color: Colors.black54,
                size: 16,
              ),
            )
          : null,
    );
  }
}

/// Custom painter for grid lines
class _GridOverlayPainter extends CustomPainter {
  final List<List<DetectedColor>>? detectedColors;

  _GridOverlayPainter({this.detectedColors});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.white
      ..strokeWidth = 3
      ..style = PaintingStyle.stroke;

    // Draw outer border
    final rect = Rect.fromLTWH(0, 0, size.width, size.height);
    canvas.drawRect(rect, paint);

    // Draw corner markers for alignment
    final cornerSize = size.width * 0.1;
    final cornerPaint = Paint()
      ..color = Colors.white
      ..strokeWidth = 4
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    // Top-left corner
    canvas.drawLine(
      Offset(0, cornerSize),
      Offset.zero,
      cornerPaint,
    );
    canvas.drawLine(
      Offset.zero,
      Offset(cornerSize, 0),
      cornerPaint,
    );

    // Top-right corner
    canvas.drawLine(
      Offset(size.width - cornerSize, 0),
      Offset(size.width, 0),
      cornerPaint,
    );
    canvas.drawLine(
      Offset(size.width, 0),
      Offset(size.width, cornerSize),
      cornerPaint,
    );

    // Bottom-left corner
    canvas.drawLine(
      Offset(0, size.height - cornerSize),
      Offset(0, size.height),
      cornerPaint,
    );
    canvas.drawLine(
      Offset(0, size.height),
      Offset(cornerSize, size.height),
      cornerPaint,
    );

    // Bottom-right corner
    canvas.drawLine(
      Offset(size.width - cornerSize, size.height),
      Offset(size.width, size.height),
      cornerPaint,
    );
    canvas.drawLine(
      Offset(size.width, size.height - cornerSize),
      Offset(size.width, size.height),
      cornerPaint,
    );
  }

  @override
  bool shouldRepaint(covariant _GridOverlayPainter oldDelegate) {
    return detectedColors != oldDelegate.detectedColors;
  }
}
