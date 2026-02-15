import 'package:flutter/material.dart';
import '../../../app/theme/app_theme.dart';
import '../../../core/constants/cube_colors.dart';

/// Widget for confirming and correcting detected colors
class ColorConfirmation extends StatefulWidget {
  final List<List<CubeColor?>> colors;
  final List<List<double>>? confidences; // Optional confidence scores
  final String faceName;
  final void Function(int row, int col, CubeColor color) onColorChanged;
  final VoidCallback onRetake;
  final VoidCallback onConfirm;

  const ColorConfirmation({
    super.key,
    required this.colors,
    this.confidences,
    required this.faceName,
    required this.onColorChanged,
    required this.onRetake,
    required this.onConfirm,
  });

  @override
  State<ColorConfirmation> createState() => _ColorConfirmationState();
}

class _ColorConfirmationState extends State<ColorConfirmation> {
  int? _selectedRow;
  int? _selectedCol;

  /// Threshold below which we show a warning indicator
  static const double _lowConfidenceThreshold = 0.7;

  int get _lowConfidenceCount {
    if (widget.confidences == null) return 0;
    int count = 0;
    for (int row = 0; row < 3; row++) {
      for (int col = 0; col < 3; col++) {
        if (widget.confidences![row][col] < _lowConfidenceThreshold) {
          count++;
        }
      }
    }
    return count;
  }

  @override
  Widget build(BuildContext context) {
    final lowConfCount = _lowConfidenceCount;

    return Column(
      children: [
        // Header
        Container(
          padding: const EdgeInsets.all(16),
          color: Colors.black87,
          child: Column(
            children: [
              Text(
                'Confirm ${widget.faceName} colors',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 4),
              if (lowConfCount > 0) ...[
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(Icons.warning_amber, color: Colors.orange, size: 18),
                    const SizedBox(width: 6),
                    Text(
                      '$lowConfCount cell${lowConfCount > 1 ? 's' : ''} may need correction',
                      style: const TextStyle(color: Colors.orange),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
              ],
              const Text(
                'Tap any cell to correct the color',
                style: TextStyle(color: Colors.white70),
              ),
            ],
          ),
        ),

        // Color grid
        Expanded(
          child: Center(
            child: _buildColorGrid(),
          ),
        ),

        // Color palette for corrections
        if (_selectedRow != null && _selectedCol != null)
          Container(
            padding: const EdgeInsets.all(16),
            color: Colors.black87,
            child: Column(
              children: [
                const Text(
                  'Select correct color:',
                  style: TextStyle(color: Colors.white70),
                ),
                const SizedBox(height: 12),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: CubeColor.values.map((color) {
                    return GestureDetector(
                      onTap: () {
                        widget.onColorChanged(_selectedRow!, _selectedCol!, color);
                        setState(() {
                          _selectedRow = null;
                          _selectedCol = null;
                        });
                      },
                      child: Container(
                        width: 48,
                        height: 48,
                        decoration: BoxDecoration(
                          color: color.color,
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: Colors.white, width: 2),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black26,
                              blurRadius: 4,
                              offset: const Offset(2, 2),
                            ),
                          ],
                        ),
                      ),
                    );
                  }).toList(),
                ),
              ],
            ),
          ),

        // Action buttons
        Container(
          padding: const EdgeInsets.all(24),
          color: Colors.black87,
          child: Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: widget.onRetake,
                  icon: const Icon(Icons.refresh),
                  label: const Text('RETAKE'),
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.all(16),
                    foregroundColor: Colors.white,
                    side: const BorderSide(color: Colors.white),
                  ),
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: _allColorsSet() ? widget.onConfirm : null,
                  icon: const Icon(Icons.check),
                  label: const Text('CONFIRM'),
                  style: ElevatedButton.styleFrom(
                    padding: const EdgeInsets.all(16),
                    backgroundColor: AppTheme.primary,
                    foregroundColor: Colors.white,
                    disabledBackgroundColor: Colors.grey,
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  bool _allColorsSet() {
    for (final row in widget.colors) {
      for (final color in row) {
        if (color == null) return false;
      }
    }
    return true;
  }

  Widget _buildColorGrid() {
    final size = MediaQuery.of(context).size.width * 0.7;

    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        border: Border.all(color: Colors.white, width: 3),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Column(
        children: List.generate(3, (row) {
          return Expanded(
            child: Row(
              children: List.generate(3, (col) {
                final color = widget.colors[row][col];
                final isSelected = _selectedRow == row && _selectedCol == col;
                final confidence = widget.confidences?[row][col] ?? 1.0;
                final isLowConfidence = confidence < _lowConfidenceThreshold;
                final isUncertain = color == null;

                // Determine border color and style
                Color borderColor;
                double borderWidth;

                if (isSelected) {
                  borderColor = Colors.cyan;
                  borderWidth = 4;
                } else if (isUncertain) {
                  borderColor = Colors.red;
                  borderWidth = 3;
                } else if (isLowConfidence) {
                  borderColor = Colors.orange;
                  borderWidth = 3;
                } else {
                  borderColor = Colors.white;
                  borderWidth = 2;
                }

                return Expanded(
                  child: GestureDetector(
                    onTap: () {
                      setState(() {
                        if (isSelected) {
                          _selectedRow = null;
                          _selectedCol = null;
                        } else {
                          _selectedRow = row;
                          _selectedCol = col;
                        }
                      });
                    },
                    child: Stack(
                      children: [
                        Container(
                          margin: const EdgeInsets.all(4),
                          decoration: BoxDecoration(
                            color: color?.color ?? Colors.grey.shade800,
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(
                              color: borderColor,
                              width: borderWidth,
                            ),
                            boxShadow: isSelected
                                ? [
                                    BoxShadow(
                                      color: Colors.cyan.withValues(alpha: 0.5),
                                      blurRadius: 8,
                                      spreadRadius: 2,
                                    ),
                                  ]
                                : null,
                          ),
                          child: isUncertain
                              ? const Center(
                                  child: Icon(
                                    Icons.help_outline,
                                    color: Colors.white54,
                                    size: 32,
                                  ),
                                )
                              : null,
                        ),
                        // Warning indicator for low confidence
                        if (isLowConfidence && !isUncertain && !isSelected)
                          Positioned(
                            top: 2,
                            right: 2,
                            child: Container(
                              padding: const EdgeInsets.all(2),
                              decoration: BoxDecoration(
                                color: Colors.orange,
                                shape: BoxShape.circle,
                              ),
                              child: const Icon(
                                Icons.warning,
                                color: Colors.white,
                                size: 14,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                );
              }),
            ),
          );
        }),
      ),
    );
  }
}
