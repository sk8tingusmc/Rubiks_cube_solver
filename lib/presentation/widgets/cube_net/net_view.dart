import 'package:flutter/material.dart';
import '../../../app/theme/app_theme.dart';
import '../../../core/constants/cube_colors.dart';
import '../../../domain/models/cube_model.dart';
import '../../../domain/algorithms/all_solvers.dart';
import 'face_grid.dart';

/// 2D net view of a Rubik's cube (cross layout)
/// Layout:
///       [U]
///    [L][F][R][B]
///       [D]
class CubeNetView extends StatelessWidget {
  final CubeModel cube;
  final double faceSize;
  final void Function(FacePosition face, int row, int col)? onStickerTap;
  final bool interactive;
  final SolverType solverType;

  const CubeNetView({
    super.key,
    required this.cube,
    this.faceSize = 80,
    this.onStickerTap,
    this.interactive = true,
    this.solverType = SolverType.kociemba,
  });

  @override
  Widget build(BuildContext context) {
    final spacing = AppTheme.spacingXs;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        // Top row: Up face
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(width: faceSize + spacing), // Spacer for L
            _buildFace(FacePosition.up),
            SizedBox(width: (faceSize + spacing) * 2), // Spacer for R, B
          ],
        ),
        SizedBox(height: spacing),
        // Middle row: Left, Front, Right, Back
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            _buildFace(FacePosition.left),
            SizedBox(width: spacing),
            _buildFace(FacePosition.front),
            SizedBox(width: spacing),
            _buildFace(FacePosition.right),
            SizedBox(width: spacing),
            _buildFace(FacePosition.back),
          ],
        ),
        SizedBox(height: spacing),
        // Bottom row: Down face
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(width: faceSize + spacing), // Spacer for L
            _buildFace(FacePosition.down),
            SizedBox(width: (faceSize + spacing) * 2), // Spacer for R, B
          ],
        ),
      ],
    );
  }

  Widget _buildFace(FacePosition face) {
    return FaceGrid(
      cube: cube,
      face: face,
      size: faceSize,
      interactive: interactive,
      solverType: solverType,
      onStickerTap: onStickerTap != null
          ? (row, col) => onStickerTap!(face, row, col)
          : null,
    );
  }
}

/// Scrollable net view for smaller screens
class ScrollableCubeNetView extends StatelessWidget {
  final CubeModel cube;
  final double faceSize;
  final void Function(FacePosition face, int row, int col)? onStickerTap;
  final FacePosition? highlightedFace;

  const ScrollableCubeNetView({
    super.key,
    required this.cube,
    this.faceSize = 100,
    this.onStickerTap,
    this.highlightedFace,
  });

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.all(AppTheme.spacingMd),
          child: CubeNetView(
            cube: cube,
            faceSize: faceSize,
            onStickerTap: onStickerTap,
          ),
        ),
      ),
    );
  }
}

/// Face selector with tabs for each face
class FaceSelectorView extends StatefulWidget {
  final CubeModel cube;
  final void Function(FacePosition face, int row, int col)? onStickerTap;
  final SolverType solverType;

  const FaceSelectorView({
    super.key,
    required this.cube,
    this.onStickerTap,
    this.solverType = SolverType.kociemba,
  });

  @override
  State<FaceSelectorView> createState() => _FaceSelectorViewState();
}

class _FaceSelectorViewState extends State<FaceSelectorView> {
  FacePosition _selectedFace = FacePosition.front;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        // Face tabs
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: FacePosition.values.map((face) {
              final isSelected = face == _selectedFace;
              return Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                child: FilterChip(
                  label: Text(face.displayName),
                  selected: isSelected,
                  onSelected: (_) => setState(() => _selectedFace = face),
                  backgroundColor: AppTheme.surface,
                  selectedColor: AppTheme.primary.withValues(alpha: 0.3),
                  labelStyle: TextStyle(
                    color: isSelected ? AppTheme.primary : AppTheme.textSecondary,
                  ),
                ),
              );
            }).toList(),
          ),
        ),
        const SizedBox(height: AppTheme.spacingMd),
        // Selected face
        FaceGrid(
          cube: widget.cube,
          face: _selectedFace,
          size: 200,
          showLabel: true,
          solverType: widget.solverType,
          onStickerTap: widget.onStickerTap != null
              ? (row, col) => widget.onStickerTap!(_selectedFace, row, col)
              : null,
        ),
        const SizedBox(height: AppTheme.spacingMd),
        // Mini preview of all faces
        _buildMiniPreview(),
      ],
    );
  }

  Widget _buildMiniPreview() {
    return Wrap(
      spacing: AppTheme.spacingSm,
      runSpacing: AppTheme.spacingSm,
      alignment: WrapAlignment.center,
      children: FacePosition.values.map((face) {
        final isSelected = face == _selectedFace;
        return GestureDetector(
          onTap: () => setState(() => _selectedFace = face),
          child: Container(
            padding: const EdgeInsets.all(2),
            decoration: BoxDecoration(
              border: Border.all(
                color: isSelected ? AppTheme.primary : Colors.transparent,
                width: 2,
              ),
              borderRadius: BorderRadius.circular(4),
            ),
            child: FacePreview(
              cube: widget.cube,
              face: face,
              size: 40,
              solverType: widget.solverType,
            ),
          ),
        );
      }).toList(),
    );
  }
}
