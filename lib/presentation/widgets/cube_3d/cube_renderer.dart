import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:vector_math/vector_math_64.dart' hide Colors;
import '../../../app/theme/app_theme.dart';
import '../../../core/constants/cube_colors.dart';
import '../../../domain/models/cube_model.dart';
import '../../../domain/models/cf_cube_model.dart';
import '../../../domain/models/move.dart';
import '../../../domain/algorithms/all_solvers.dart';

/// Data class for storing rendered sticker info for hit testing
class RenderedSticker {
  final Path path;
  final FacePosition face;
  final int row;
  final int col;
  final double zDepth;

  RenderedSticker({
    required this.path,
    required this.face,
    required this.row,
    required this.col,
    required this.zDepth,
  });
}

/// 3D Cube renderer with tap-to-place sticker support
class CubeRenderer extends StatefulWidget {
  final CubeModel cube;
  final Move? animatingMove;
  final double animationProgress;
  final bool reverseDoubleMove; // If true, animate double moves in opposite direction
  final double size;
  final double rotationX;
  final double rotationY;
  final FacePosition? targetFace; // If set, animate rotation to show this face
  final void Function(FacePosition face, int row, int col)? onStickerTap;
  final void Function(FacePosition face)? onFacingFaceChanged;
  final SolverType solverType; // CFOP vs Kociemba for orientation

  const CubeRenderer({
    super.key,
    required this.cube,
    this.animatingMove,
    this.animationProgress = 0,
    this.reverseDoubleMove = false,
    this.size = 200,
    this.rotationX = -25,
    this.rotationY = 35,
    this.targetFace,
    this.onStickerTap,
    this.onFacingFaceChanged,
    this.solverType = SolverType.kociemba,
  });

  @override
  State<CubeRenderer> createState() => _CubeRendererState();
}

class _CubeRendererState extends State<CubeRenderer>
    with SingleTickerProviderStateMixin {
  // Use a rotation matrix instead of Euler angles to avoid gimbal lock
  Matrix4 _rotationMatrix = Matrix4.identity();
  Offset? _lastPanPosition;
  Offset? _tapStartPosition;
  bool _isDragging = false;
  DateTime? _pointerDownTime;
  FacePosition? _lastFacingFace;
  FacePosition? _lastTargetFace;

  // Animation for rotating to target face
  AnimationController? _rotationAnimController;
  Matrix4 _startRotationMatrix = Matrix4.identity();
  Matrix4 _targetRotationMatrix = Matrix4.identity();

  // Store rendered stickers for hit testing
  List<RenderedSticker> _renderedStickers = [];

  @override
  void initState() {
    super.initState();
    // Initialize rotation matrix from widget's Euler angles
    // Note: CFCubeModel handles orientation remapping for CFOP/Beginner solvers
    // so we don't need visual flipping here
    _rotationMatrix = _eulerToMatrix(widget.rotationX, widget.rotationY);
    _rotationAnimController = AnimationController(
      duration: const Duration(milliseconds: 600), // Slower cube rotation to next face
      vsync: this,
    )..addListener(_onRotationAnimationUpdate);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _updateFacingFace();
    });
  }

  /// Convert Euler angles (degrees) to a rotation matrix
  Matrix4 _eulerToMatrix(double rotationX, double rotationY) {
    return Matrix4.identity()
      ..rotateX(rotationX * math.pi / 180)
      ..rotateY(rotationY * math.pi / 180);
  }

  @override
  void didUpdateWidget(CubeRenderer oldWidget) {
    super.didUpdateWidget(oldWidget);
    // If targetFace changed, animate to it
    if (widget.targetFace != null && widget.targetFace != _lastTargetFace) {
      _lastTargetFace = widget.targetFace;
      _animateToFace(widget.targetFace!);
    }
  }

  void _animateToFace(FacePosition face) {
    final (targetX, targetY) = _getFaceRotation(face);
    _startRotationMatrix = _rotationMatrix.clone();
    _targetRotationMatrix = _eulerToMatrix(targetX, targetY);
    _rotationAnimController?.forward(from: 0);
  }

  (double, double) _getFaceRotation(FacePosition face) {
    // Return rotation angles that show each face diagonally (visible but tilted)
    // Format: (rotationX, rotationY) in degrees
    switch (face) {
      case FacePosition.front:
        return (-20.0, 25.0); // Slight tilt to show front
      case FacePosition.back:
        return (-20.0, 205.0); // Rotated 180° + tilt
      case FacePosition.left:
        return (-20.0, 115.0); // 90° + tilt
      case FacePosition.right:
        return (-20.0, -65.0); // -90° + tilt
      case FacePosition.up:
        return (-65.0, 25.0); // Looking more from above
      case FacePosition.down:
        return (45.0, 25.0); // Looking more from below
    }
  }

  void _onRotationAnimationUpdate() {
    final t = _rotationAnimController!.value;
    setState(() {
      // Interpolate between matrices using quaternion slerp for smooth rotation
      final startQuat = Quaternion.fromRotation(_startRotationMatrix.getRotation());
      final targetQuat = Quaternion.fromRotation(_targetRotationMatrix.getRotation());

      // Slerp between quaternions
      final interpolatedQuat = _slerpQuaternion(startQuat, targetQuat, t);

      // Convert back to matrix
      _rotationMatrix = Matrix4.identity()..setRotation(interpolatedQuat.asRotationMatrix());
    });
    // DON'T update facing face during target animation - the target is already set
    // Only update when animation completes or when user drags manually
  }

  /// Spherical linear interpolation between two quaternions
  Quaternion _slerpQuaternion(Quaternion a, Quaternion b, double t) {
    // Compute the cosine of the angle between the two quaternions
    double dot = a.x * b.x + a.y * b.y + a.z * b.z + a.w * b.w;

    // If the dot product is negative, negate one quaternion to take the shorter path
    Quaternion bAdjusted = b;
    if (dot < 0) {
      bAdjusted = Quaternion(-b.x, -b.y, -b.z, -b.w);
      dot = -dot;
    }

    // If quaternions are very close, use linear interpolation
    if (dot > 0.9995) {
      return Quaternion(
        a.x + t * (bAdjusted.x - a.x),
        a.y + t * (bAdjusted.y - a.y),
        a.z + t * (bAdjusted.z - a.z),
        a.w + t * (bAdjusted.w - a.w),
      ).normalized();
    }

    // Compute slerp
    final theta0 = math.acos(dot);
    final theta = theta0 * t;
    final sinTheta = math.sin(theta);
    final sinTheta0 = math.sin(theta0);

    final s0 = math.cos(theta) - dot * sinTheta / sinTheta0;
    final s1 = sinTheta / sinTheta0;

    return Quaternion(
      s0 * a.x + s1 * bAdjusted.x,
      s0 * a.y + s1 * bAdjusted.y,
      s0 * a.z + s1 * bAdjusted.z,
      s0 * a.w + s1 * bAdjusted.w,
    ).normalized();
  }

  @override
  void dispose() {
    _rotationAnimController?.dispose();
    super.dispose();
  }

  void _handlePointerDown(Offset localPosition) {
    _lastPanPosition = localPosition;
    _tapStartPosition = localPosition;
    _pointerDownTime = DateTime.now();
    _isDragging = false;
  }

  void _handlePointerMove(Offset localPosition) {
    if (_lastPanPosition == null) return;

    final delta = localPosition - _lastPanPosition!;
    final totalMovement = (localPosition - (_tapStartPosition ?? localPosition)).distance;

    // Start dragging if moved more than threshold
    if (totalMovement > 10) {
      _isDragging = true;
    }

    if (_isDragging) {
      setState(() {
        // Create incremental rotation from drag delta in screen space
        // Scale factor controls sensitivity
        final deltaX = delta.dy * -0.5 * math.pi / 180; // Vertical drag rotates around X
        final deltaY = delta.dx * 0.5 * math.pi / 180;  // Horizontal drag rotates around Y

        // Build incremental rotation in screen space
        final increment = Matrix4.identity()
          ..rotateX(deltaX)
          ..rotateY(deltaY);

        // PRE-MULTIPLY to apply rotation in screen space, not object space
        // This eliminates gimbal lock - drag always feels natural regardless of orientation
        _rotationMatrix = increment.multiplied(_rotationMatrix);
      });
      _updateFacingFace();
    }

    _lastPanPosition = localPosition;
  }

  void _handlePointerUp(Offset localPosition) {
    final tapDuration = _pointerDownTime != null
        ? DateTime.now().difference(_pointerDownTime!).inMilliseconds
        : 1000;
    final totalMovement = _tapStartPosition != null
        ? (localPosition - _tapStartPosition!).distance
        : 100;

    // Detect tap: short duration and minimal movement
    if (!_isDragging && tapDuration < 300 && totalMovement < 15) {
      _handleTap(localPosition);
    }

    _lastPanPosition = null;
    _tapStartPosition = null;
    _pointerDownTime = null;
    _isDragging = false;
  }

  void _handleTap(Offset tapPosition) {
    if (widget.onStickerTap == null) return;

    // Find tapped sticker by iterating rendered stickers in reverse (front to back)
    for (int i = _renderedStickers.length - 1; i >= 0; i--) {
      final sticker = _renderedStickers[i];
      if (sticker.path.contains(tapPosition)) {
        widget.onStickerTap!(sticker.face, sticker.row, sticker.col);
        return;
      }
    }
  }

  void _updateFacingFace() {
    final facingFace = _calculateFacingFace();
    if (facingFace != _lastFacingFace) {
      _lastFacingFace = facingFace;
      widget.onFacingFaceChanged?.call(facingFace);
    }
  }

  FacePosition _calculateFacingFace() {
    // Determine which face is most facing the camera based on rotation
    // Camera looks at -Z direction, so we check which face normal points most towards +Z after rotation

    // Transform each face normal through the rotation matrix and check Z component
    final faceNormals = <FacePosition, double>{};

    // Face normals in object space (w=0 for direction vectors)
    final normals = {
      FacePosition.front: Vector4(0, 0, 1, 0),
      FacePosition.back: Vector4(0, 0, -1, 0),
      FacePosition.right: Vector4(1, 0, 0, 0),
      FacePosition.left: Vector4(-1, 0, 0, 0),
      FacePosition.up: Vector4(0, -1, 0, 0),
      FacePosition.down: Vector4(0, 1, 0, 0),
    };

    for (final entry in normals.entries) {
      final transformed = _rotationMatrix.transform(entry.value);
      // Z component indicates how much the face points toward camera
      faceNormals[entry.key] = transformed.z;
    }

    // Return face with highest Z (most facing camera)
    return faceNormals.entries.reduce((a, b) => a.value > b.value ? a : b).key;
  }

  @override
  Widget build(BuildContext context) {
    return Listener(
      onPointerDown: (event) => _handlePointerDown(event.localPosition),
      onPointerMove: (event) => _handlePointerMove(event.localPosition),
      onPointerUp: (event) => _handlePointerUp(event.localPosition),
      onPointerCancel: (_) {
        _lastPanPosition = null;
        _tapStartPosition = null;
        _isDragging = false;
      },
      behavior: HitTestBehavior.opaque,
      child: Container(
        width: widget.size,
        height: widget.size,
        decoration: BoxDecoration(
          color: AppTheme.surfaceVariant,
          borderRadius: BorderRadius.circular(AppTheme.radiusLg),
        ),
        child: CustomPaint(
          size: Size(widget.size, widget.size),
          painter: _CubePainter(
            cube: widget.cube,
            rotationMatrix: _rotationMatrix,
            animatingMove: widget.animatingMove,
            animationProgress: widget.animationProgress,
            reverseDoubleMove: widget.reverseDoubleMove,
            solverType: widget.solverType,
            onStickersRendered: (stickers) {
              _renderedStickers = stickers;
            },
          ),
        ),
      ),
    );
  }
}

class _CubePainter extends CustomPainter {
  final CubeModel cube;
  final Matrix4 rotationMatrix;
  final Move? animatingMove;
  final double animationProgress;
  final bool reverseDoubleMove;
  final void Function(List<RenderedSticker>)? onStickersRendered;
  final SolverType solverType;

  _CubePainter({
    required this.cube,
    required this.rotationMatrix,
    this.animatingMove,
    this.animationProgress = 0,
    this.reverseDoubleMove = false,
    this.onStickersRendered,
    this.solverType = SolverType.kociemba,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final cubeSize = size.width * 0.45;

    // Use the provided rotation matrix directly
    final matrix = rotationMatrix;

    // Calculate layer rotation animation if active
    Matrix4? layerRotationMatrix;
    if (animatingMove != null && animationProgress < 1.0) {
      layerRotationMatrix = _getLayerRotationMatrix(
        animatingMove!.face,
        animatingMove!.direction,
        animationProgress,
        reverseDoubleMove,
      );
    }

    // Create CFCubeModel wrapper for yellow-top orientation (CFOP/Beginner)
    final cfCubeModel = solverType.usesYellowTopOrientation
        ? CFCubeModel.fromStandard(cube)
        : null;

    // Collect all stickers with their data
    final stickersToRender = <_StickerRenderData>[];

    for (final face in FacePosition.values) {
      final n = cube.size;
      final stickerSize = cubeSize / n;
      final halfSize = cubeSize / 2;
      final gap = stickerSize * 0.08;

      for (int row = 0; row < n; row++) {
        for (int col = 0; col < n; col++) {
          // Use CFCubeModel for color lookup when yellow-top orientation
          final color = cfCubeModel != null
              ? cfCubeModel.getColor(face, row, col)
              : cube.getColor(face, row, col);
          final corners = _getStickerCorners(
            face, row, col, n, stickerSize, halfSize, gap,
          );

          // Apply layer rotation animation for ALL stickers in the rotating layer
          List<Vector3> animatedCorners = corners;
          if (layerRotationMatrix != null &&
              _isInAnimatingLayer(face, row, col, animatingMove!.face, n)) {
            animatedCorners = corners.map((v) {
              final v4 = Vector4(v.x, v.y, v.z, 1);
              final transformed = layerRotationMatrix!.transform(v4);
              return Vector3(transformed.x, transformed.y, transformed.z);
            }).toList();
          }

          // Transform corners through rotation matrix
          final transformedCorners = animatedCorners.map((v) {
            final v4 = Vector4(v.x, v.y, v.z, 1);
            final transformed = matrix.transform(v4);
            return Vector3(transformed.x, transformed.y, transformed.z);
          }).toList();

          // Check if face is visible (backface culling)
          if (!_isFaceVisible(transformedCorners)) continue;

          // Calculate average z for sorting
          final avgZ = transformedCorners.fold<double>(
              0, (sum, v) => sum + v.z) / transformedCorners.length;

          stickersToRender.add(_StickerRenderData(
            corners: transformedCorners,
            color: color,
            zDepth: avgZ,
            face: face,
            row: row,
            col: col,
          ));
        }
      }
    }

    // Sort by z-depth (back to front)
    stickersToRender.sort((a, b) => a.zDepth.compareTo(b.zDepth));

    // Scale factor for projection
    final scale = size.width * 0.8 / cubeSize;

    // Store rendered stickers for hit testing
    final renderedStickers = <RenderedSticker>[];

    // Render all stickers and collect center sticker info for labels
    final centerStickers = <_StickerRenderData>[];

    for (final sticker in stickersToRender) {
      // Project to 2D
      final points = sticker.corners.map((v) {
        return Offset(
          center.dx + v.x * scale,
          center.dy + v.y * scale,
        );
      }).toList();

      // Create path
      final path = Path()
        ..moveTo(points[0].dx, points[0].dy)
        ..lineTo(points[1].dx, points[1].dy)
        ..lineTo(points[2].dx, points[2].dy)
        ..lineTo(points[3].dx, points[3].dy)
        ..close();

      // Store for hit testing
      renderedStickers.add(RenderedSticker(
        path: path,
        face: sticker.face,
        row: sticker.row,
        col: sticker.col,
        zDepth: sticker.zDepth,
      ));

      // Fill
      final paint = Paint()
        ..color = sticker.color.color
        ..style = PaintingStyle.fill;
      canvas.drawPath(path, paint);

      // Border
      final borderPaint = Paint()
        ..color = Colors.black
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.0;
      canvas.drawPath(path, borderPaint);

      // Track center stickers for labels (row 1, col 1 for 3x3)
      if (sticker.row == 1 && sticker.col == 1) {
        centerStickers.add(sticker);
      }
    }

    // Draw face labels on center stickers (painted on the 3D surface)
    for (final sticker in centerStickers) {
      // Get the 4 projected corner points of the sticker
      // points[0]=top-left, points[1]=top-right, points[2]=bottom-right, points[3]=bottom-left
      final points = sticker.corners.map((v) {
        return Offset(
          center.dx + v.x * scale,
          center.dy + v.y * scale,
        );
      }).toList();

      // Get label for this face
      final label = _getFaceLabel(sticker.face);

      // Draw text that follows the 3D perspective of the face
      // Use a perspective transform matrix derived from the 4 corner points
      final textPainter = TextPainter(
        text: TextSpan(
          text: label,
          style: TextStyle(
            color: Colors.black.withValues(alpha: 0.5),
            fontSize: 24, // Base font size, will be scaled by transform
            fontWeight: FontWeight.bold,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();

      // Compute the perspective transform that maps a rectangle to the quadrilateral
      final transform = _computePerspectiveTransform(
        // Source: rectangle sized to fit text with padding
        Rect.fromLTWH(0, 0, textPainter.width, textPainter.height),
        // Destination: the center area of the sticker quadrilateral
        points,
      );

      if (transform != null) {
        canvas.save();
        canvas.transform(transform.storage);
        textPainter.paint(canvas, Offset.zero);
        canvas.restore();
      }
    }

    // Report rendered stickers for hit testing
    onStickersRendered?.call(renderedStickers);
  }

  String _getFaceLabel(FacePosition face) {
    // Standard notation - CFCubeModel handles orientation remapping
    // so labels are always F, B, L, R, U, D
    switch (face) {
      case FacePosition.front:
        return 'F';
      case FacePosition.back:
        return 'B';
      case FacePosition.left:
        return 'L';
      case FacePosition.right:
        return 'R';
      case FacePosition.up:
        return 'U';
      case FacePosition.down:
        return 'D';
    }
  }

  /// Computes a perspective transform matrix that maps a source rectangle
  /// to a destination quadrilateral (the 4 projected sticker corners).
  /// Returns null if the transform cannot be computed.
  Matrix4? _computePerspectiveTransform(Rect src, List<Offset> dst) {
    if (dst.length != 4) return null;

    // Shrink the destination quad to center the text with padding
    final padding = 0.25; // 25% padding on each side
    final shrunkDst = <Offset>[];
    final cx = (dst[0].dx + dst[1].dx + dst[2].dx + dst[3].dx) / 4;
    final cy = (dst[0].dy + dst[1].dy + dst[2].dy + dst[3].dy) / 4;
    for (final p in dst) {
      shrunkDst.add(Offset(
        cx + (p.dx - cx) * (1 - padding * 2),
        cy + (p.dy - cy) * (1 - padding * 2),
      ));
    }

    // Source corners: top-left, top-right, bottom-right, bottom-left
    final sx0 = src.left, sy0 = src.top;
    final sx1 = src.right, sy1 = src.top;
    final sx2 = src.right, sy2 = src.bottom;
    final sx3 = src.left, sy3 = src.bottom;

    // Destination corners (from shrunk quad)
    final dx0 = shrunkDst[0].dx, dy0 = shrunkDst[0].dy;
    final dx1 = shrunkDst[1].dx, dy1 = shrunkDst[1].dy;
    final dx2 = shrunkDst[2].dx, dy2 = shrunkDst[2].dy;
    final dx3 = shrunkDst[3].dx, dy3 = shrunkDst[3].dy;

    // Compute the perspective transform using the standard algorithm
    // First, compute transform from unit square to destination
    final ax = dx0 - dx1 + dx2 - dx3;
    final ay = dy0 - dy1 + dy2 - dy3;

    // Check if it's approximately an affine transform (parallelogram)
    if (ax.abs() < 0.001 && ay.abs() < 0.001) {
      // Affine transform (simpler case)
      final m = Matrix4.identity();
      m.setEntry(0, 0, dx1 - dx0);
      m.setEntry(0, 1, dx3 - dx0);
      m.setEntry(0, 3, dx0);
      m.setEntry(1, 0, dy1 - dy0);
      m.setEntry(1, 1, dy3 - dy0);
      m.setEntry(1, 3, dy0);

      // Now compose with source to unit square transform
      final srcToUnit = Matrix4.identity();
      srcToUnit.setEntry(0, 0, 1 / (sx1 - sx0));
      srcToUnit.setEntry(0, 3, -sx0 / (sx1 - sx0));
      srcToUnit.setEntry(1, 1, 1 / (sy2 - sy0));
      srcToUnit.setEntry(1, 3, -sy0 / (sy2 - sy0));

      return m.multiplied(srcToUnit);
    }

    // Full perspective transform
    final bx = dx1 - dx2;
    final by = dy1 - dy2;
    final cx2 = dx3 - dx2;
    final cy2 = dy3 - dy2;

    final denom = bx * cy2 - cx2 * by;
    if (denom.abs() < 0.0001) return null;

    final g = (ax * cy2 - cx2 * ay) / denom;
    final h = (bx * ay - ax * by) / denom;

    final a = dx1 - dx0 + g * dx1;
    final b = dx3 - dx0 + h * dx3;
    final c = dx0;
    final d = dy1 - dy0 + g * dy1;
    final e = dy3 - dy0 + h * dy3;
    final f = dy0;

    // Unit square to destination perspective matrix
    final unitToDst = Matrix4(
      a, d, 0, g,
      b, e, 0, h,
      0, 0, 1, 0,
      c, f, 0, 1,
    );

    // Source rectangle to unit square
    final srcToUnit = Matrix4.identity();
    srcToUnit.setEntry(0, 0, 1 / (sx1 - sx0));
    srcToUnit.setEntry(0, 3, -sx0 / (sx1 - sx0));
    srcToUnit.setEntry(1, 1, 1 / (sy2 - sy0));
    srcToUnit.setEntry(1, 3, -sy0 / (sy2 - sy0));

    return unitToDst.multiplied(srcToUnit);
  }

  List<Vector3> _getStickerCorners(
    FacePosition face,
    int row,
    int col,
    int n,
    double stickerSize,
    double halfSize,
    double gap,
  ) {
    final x = col * stickerSize - halfSize + gap;
    final y = row * stickerSize - halfSize + gap;
    final w = stickerSize - gap * 2;
    final h = stickerSize - gap * 2;

    switch (face) {
      case FacePosition.front:
        return [
          Vector3(x, y, halfSize),
          Vector3(x + w, y, halfSize),
          Vector3(x + w, y + h, halfSize),
          Vector3(x, y + h, halfSize),
        ];
      case FacePosition.back:
        // Mirror the back face so it matches the 2D unfolded view
        // Use mirrored column: (n - 1 - col) instead of col
        final mirroredCol = n - 1 - col;
        final mx = mirroredCol * stickerSize - halfSize + gap;
        return [
          Vector3(mx + w, y, -halfSize),
          Vector3(mx, y, -halfSize),
          Vector3(mx, y + h, -halfSize),
          Vector3(mx + w, y + h, -halfSize),
        ];
      case FacePosition.right:
        return [
          Vector3(halfSize, y, halfSize - col * stickerSize - gap),
          Vector3(halfSize, y, halfSize - (col + 1) * stickerSize + gap),
          Vector3(halfSize, y + h, halfSize - (col + 1) * stickerSize + gap),
          Vector3(halfSize, y + h, halfSize - col * stickerSize - gap),
        ];
      case FacePosition.left:
        return [
          Vector3(-halfSize, y, -halfSize + col * stickerSize + gap),
          Vector3(-halfSize, y, -halfSize + (col + 1) * stickerSize - gap),
          Vector3(-halfSize, y + h, -halfSize + (col + 1) * stickerSize - gap),
          Vector3(-halfSize, y + h, -halfSize + col * stickerSize + gap),
        ];
      case FacePosition.up:
        return [
          Vector3(x, -halfSize, -halfSize + row * stickerSize + gap),
          Vector3(x + w, -halfSize, -halfSize + row * stickerSize + gap),
          Vector3(x + w, -halfSize, -halfSize + (row + 1) * stickerSize - gap),
          Vector3(x, -halfSize, -halfSize + (row + 1) * stickerSize - gap),
        ];
      case FacePosition.down:
        return [
          Vector3(x, halfSize, halfSize - row * stickerSize - gap),
          Vector3(x + w, halfSize, halfSize - row * stickerSize - gap),
          Vector3(x + w, halfSize, halfSize - (row + 1) * stickerSize + gap),
          Vector3(x, halfSize, halfSize - (row + 1) * stickerSize + gap),
        ];
    }
  }

  bool _isFaceVisible(List<Vector3> corners) {
    final v1 = corners[1] - corners[0];
    final v2 = corners[3] - corners[0];
    final normal = v1.cross(v2);
    return normal.z > 0;
  }

  /// Determines if a sticker is part of the rotating layer for a given move
  /// For example, when Right face rotates, all stickers at x=+halfSize are in the layer
  bool _isInAnimatingLayer(
    FacePosition stickerFace,
    int row,
    int col,
    FacePosition animatingFace,
    int n,
  ) {
    // The sticker on the animating face is always in the layer
    if (stickerFace == animatingFace) return true;

    // Check adjacent faces based on which face is rotating
    switch (animatingFace) {
      case FacePosition.right:
        // Right layer: rightmost column of front, up, down; leftmost of back
        if (stickerFace == FacePosition.front && col == n - 1) return true;
        if (stickerFace == FacePosition.up && col == n - 1) return true;
        if (stickerFace == FacePosition.down && col == n - 1) return true;
        if (stickerFace == FacePosition.back && col == 0) return true;
        break;
      case FacePosition.left:
        // Left layer: leftmost column of front, up, down; rightmost of back
        if (stickerFace == FacePosition.front && col == 0) return true;
        if (stickerFace == FacePosition.up && col == 0) return true;
        if (stickerFace == FacePosition.down && col == 0) return true;
        if (stickerFace == FacePosition.back && col == n - 1) return true;
        break;
      case FacePosition.up:
        // Up layer: top row of front, right, back, left
        if (stickerFace == FacePosition.front && row == 0) return true;
        if (stickerFace == FacePosition.right && row == 0) return true;
        if (stickerFace == FacePosition.back && row == 0) return true;
        if (stickerFace == FacePosition.left && row == 0) return true;
        break;
      case FacePosition.down:
        // Down layer: bottom row of front, right, back, left
        if (stickerFace == FacePosition.front && row == n - 1) return true;
        if (stickerFace == FacePosition.right && row == n - 1) return true;
        if (stickerFace == FacePosition.back && row == n - 1) return true;
        if (stickerFace == FacePosition.left && row == n - 1) return true;
        break;
      case FacePosition.front:
        // Front layer: front column of right, left; bottom of up; top of down
        if (stickerFace == FacePosition.right && col == 0) return true;
        if (stickerFace == FacePosition.left && col == n - 1) return true;
        if (stickerFace == FacePosition.up && row == n - 1) return true;
        if (stickerFace == FacePosition.down && row == 0) return true;
        break;
      case FacePosition.back:
        // Back layer: back column of right, left; top of up; bottom of down
        if (stickerFace == FacePosition.right && col == n - 1) return true;
        if (stickerFace == FacePosition.left && col == 0) return true;
        if (stickerFace == FacePosition.up && row == 0) return true;
        if (stickerFace == FacePosition.down && row == n - 1) return true;
        break;
    }
    return false;
  }

  /// Creates rotation matrix for animating a layer rotation
  /// The cube state shows the result AFTER the move, so we rotate backwards from
  /// the final position. At progress=0, show "before" state (rotated back),
  /// at progress=1, show current "after" state (no extra rotation).
  Matrix4 _getLayerRotationMatrix(
    FacePosition face,
    MoveDirection direction,
    double progress,
    bool reverseDouble,
  ) {
    // totalAngle = UNDO angle (inverse of the forward move)
    // CW forward = -90° about face normal, so undo = +90°
    // CCW forward = +90° about face normal, so undo = -90°
    // For double moves: undo = 180°, but if reverseDouble is true, use -180°
    double totalAngle = switch (direction) {
      MoveDirection.clockwise => 90.0,        // Undo CW = +90°
      MoveDirection.counterClockwise => -90.0, // Undo CCW = -90°
      MoveDirection.double => reverseDouble ? -180.0 : 180.0, // Reverse direction when going backward
    };

    // At progress=0, apply full undo angle; at progress=1, no rotation
    final angle = totalAngle * (1.0 - progress) * math.pi / 180;

    final matrix = Matrix4.identity();

    // Rotate around the face's axis
    // Note: Screen coordinates have +Y pointing DOWN, making this left-handed.
    // Compensation: flip sign for X and Z rotations, keep Y as-is.
    switch (face) {
      case FacePosition.front:
        matrix.rotateZ(-angle);  // F: flip sign (left-handed compensation)
        break;
      case FacePosition.back:
        matrix.rotateZ(angle);   // B: flip sign
        break;
      case FacePosition.right:
        matrix.rotateX(-angle);  // R: flip sign
        break;
      case FacePosition.left:
        matrix.rotateX(angle);   // L: flip sign
        break;
      case FacePosition.up:
        matrix.rotateY(angle);   // U: keep (Y-axis correct)
        break;
      case FacePosition.down:
        matrix.rotateY(-angle);  // D: keep (Y-axis correct)
        break;
    }

    return matrix;
  }

  @override
  bool shouldRepaint(covariant _CubePainter oldDelegate) {
    return cube != oldDelegate.cube ||
        rotationMatrix != oldDelegate.rotationMatrix ||
        animatingMove != oldDelegate.animatingMove ||
        animationProgress != oldDelegate.animationProgress;
  }
}

/// Helper class to store sticker render data for sorting
class _StickerRenderData {
  final List<Vector3> corners;
  final CubeColor color;
  final double zDepth;
  final FacePosition face;
  final int row;
  final int col;

  _StickerRenderData({
    required this.corners,
    required this.color,
    required this.zDepth,
    required this.face,
    required this.row,
    required this.col,
  });
}

/// Interactive 3D cube with tap-to-place and rotation
class InteractiveCubeView extends StatelessWidget {
  final CubeModel cube;
  final double size;
  final void Function(FacePosition face, int row, int col)? onStickerTap;
  final void Function(FacePosition face)? onFacingFaceChanged;

  const InteractiveCubeView({
    super.key,
    required this.cube,
    this.size = 280,
    this.onStickerTap,
    this.onFacingFaceChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        CubeRenderer(
          cube: cube,
          size: size,
          onStickerTap: onStickerTap,
          onFacingFaceChanged: onFacingFaceChanged,
        ),
        const SizedBox(height: AppTheme.spacingSm),
        Text(
          'Tap squares to paint \u2022 Drag to rotate',
          style: Theme.of(context).textTheme.bodySmall,
        ),
      ],
    );
  }
}
