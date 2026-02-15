import 'package:flutter/material.dart';
import '../../../app/theme/app_theme.dart';
import '../../../core/constants/cube_colors.dart';

/// Shared face selector widget for consistent UI between 2D and 3D views
class FaceSelector extends StatelessWidget {
  final FacePosition selectedFace;
  final ValueChanged<FacePosition> onFaceSelected;
  final ScrollController? scrollController;

  const FaceSelector({
    super.key,
    required this.selectedFace,
    required this.onFaceSelected,
    this.scrollController,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 44,
      decoration: BoxDecoration(
        color: AppTheme.surfaceVariant,
        borderRadius: BorderRadius.circular(AppTheme.radiusMd),
      ),
      child: ListView.builder(
        controller: scrollController,
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 8),
        itemCount: FacePosition.values.length,
        itemBuilder: (context, index) {
          final face = FacePosition.values[index];
          final isSelected = face == selectedFace;

          return GestureDetector(
            onTap: () => onFaceSelected(face),
            child: Container(
              margin: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
              padding: const EdgeInsets.symmetric(horizontal: 16),
              decoration: BoxDecoration(
                color: isSelected
                    ? AppTheme.primary
                    : Colors.transparent,
                borderRadius: BorderRadius.circular(AppTheme.radiusSm),
              ),
              alignment: Alignment.center,
              child: Text(
                _getFaceDisplayName(face),
                style: TextStyle(
                  color: isSelected ? Colors.white : AppTheme.textSecondary,
                  fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                  fontSize: 13,
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  String _getFaceDisplayName(FacePosition face) {
    switch (face) {
      case FacePosition.front:
        return 'FRONT';
      case FacePosition.back:
        return 'BACK';
      case FacePosition.left:
        return 'LEFT';
      case FacePosition.right:
        return 'RIGHT';
      case FacePosition.up:
        return 'UP';
      case FacePosition.down:
        return 'DOWN';
    }
  }
}

/// Returns the rotation angles to show a specific face
(double rotationX, double rotationY) getFaceRotation(FacePosition face) {
  switch (face) {
    case FacePosition.front:
      return (0.0, 0.0);
    case FacePosition.back:
      return (0.0, 180.0);
    case FacePosition.left:
      return (0.0, 90.0);
    case FacePosition.right:
      return (0.0, -90.0);
    case FacePosition.up:
      return (-90.0, 0.0);
    case FacePosition.down:
      return (90.0, 0.0);
  }
}
