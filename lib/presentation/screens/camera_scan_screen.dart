import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:image/image.dart' as img;
import 'package:provider/provider.dart';
import '../../app/theme/app_theme.dart';
import '../../core/constants/cube_colors.dart';
import '../../domain/services/color_detection_service.dart';
import '../providers/cube_provider.dart';
import '../widgets/camera/color_confirmation.dart';

/// Face capture order with instructions
class FaceScanInfo {
  final FacePosition face;
  final String name;
  final String instruction;
  final CubeColor centerColor;

  const FaceScanInfo({
    required this.face,
    required this.name,
    required this.instruction,
    required this.centerColor,
  });
}

/// Camera scan screen for capturing cube faces
class CameraScanScreen extends StatefulWidget {
  const CameraScanScreen({super.key});

  @override
  State<CameraScanScreen> createState() => _CameraScanScreenState();
}

class _CameraScanScreenState extends State<CameraScanScreen> {
  final ImagePicker _picker = ImagePicker();
  final ColorDetectionService _colorService = ColorDetectionService();

  // Face scanning state
  int _currentFaceIndex = 0;
  final Map<FacePosition, List<List<CubeColor>>> _scannedFaces = {};

  // Current capture state
  bool _isProcessing = false;
  File? _capturedImage;
  List<List<CubeColor?>>? _detectedColors;
  List<List<double>>? _confidenceScores; // Confidence for each cell
  String? _errorMessage;

  // Face order with instructions
  static const List<FaceScanInfo> _faceOrder = [
    FaceScanInfo(
      face: FacePosition.front,
      name: 'FRONT',
      instruction: 'Green center facing you',
      centerColor: CubeColor.green,
    ),
    FaceScanInfo(
      face: FacePosition.right,
      name: 'RIGHT',
      instruction: 'Rotate cube left - Red center',
      centerColor: CubeColor.red,
    ),
    FaceScanInfo(
      face: FacePosition.back,
      name: 'BACK',
      instruction: 'Continue rotating - Blue center',
      centerColor: CubeColor.blue,
    ),
    FaceScanInfo(
      face: FacePosition.left,
      name: 'LEFT',
      instruction: 'Continue rotating - Orange center',
      centerColor: CubeColor.orange,
    ),
    FaceScanInfo(
      face: FacePosition.up,
      name: 'TOP',
      instruction: 'Tilt cube back - White center',
      centerColor: CubeColor.white,
    ),
    FaceScanInfo(
      face: FacePosition.down,
      name: 'BOTTOM',
      instruction: 'Flip cube over - Yellow center',
      centerColor: CubeColor.yellow,
    ),
  ];

  Future<void> _captureImage() async {
    setState(() {
      _isProcessing = true;
      _errorMessage = null;
    });

    try {
      final XFile? photo = await _picker.pickImage(
        source: ImageSource.camera,
        preferredCameraDevice: CameraDevice.rear,
        imageQuality: 85, // Slightly higher quality for better color detection
      );

      if (photo == null) {
        setState(() {
          _isProcessing = false;
        });
        return;
      }

      // Load and analyze the image
      final bytes = await photo.readAsBytes();
      final image = img.decodeImage(bytes);

      if (image == null) {
        setState(() {
          _errorMessage = 'Failed to decode image';
          _isProcessing = false;
        });
        return;
      }

      // Detect colors from the center region (assuming cube is centered)
      // Pass expected center color so we can calibrate BEFORE classifying
      final faceInfo = _faceOrder[_currentFaceIndex];
      final result = _analyzeImage(image, faceInfo.centerColor);

      setState(() {
        _capturedImage = File(photo.path);
        _detectedColors = result.colors;
        _confidenceScores = result.confidences;
        _isProcessing = false;
      });
    } catch (e) {
      setState(() {
        _errorMessage = 'Error capturing image: $e';
        _isProcessing = false;
      });
    }
  }

  ({
    List<List<CubeColor?>> colors,
    List<List<double>> confidences,
    ({int r, int g, int b})? centerRgb,
  }) _analyzeImage(img.Image image, CubeColor expectedCenterColor) {
    // Calculate the center square region (assuming cube fills most of frame)
    final size = image.width < image.height ? image.width : image.height;
    final centerX = image.width ~/ 2;
    final centerY = image.height ~/ 2;
    final gridSize = (size * 0.6).toInt(); // 60% of smaller dimension
    final startX = centerX - gridSize ~/ 2;
    final startY = centerY - gridSize ~/ 2;
    final cellSize = gridSize ~/ 3;

    // 1) First pass: sample all 9 RGBs
    // Use dynamic radius based on cell size (reduces cross-sticker contamination)
    final radius = (cellSize * 0.16).round().clamp(5, 10);

    final samples = List.generate(
      3,
      (_) => List.generate(3, (_) => (r: 0, g: 0, b: 0)),
    );

    for (int row = 0; row < 3; row++) {
      for (int col = 0; col < 3; col++) {
        final sampleX = startX + (col * cellSize) + (cellSize ~/ 2);
        final sampleY = startY + (row * cellSize) + (cellSize ~/ 2);
        samples[row][col] = _sampleRegionMedian(image, sampleX, sampleY, radius);
      }
    }

    final centerRgb = samples[1][1];

    // 2) Calibrate the expected center color BEFORE classifying
    _colorService.calibrateColor(
      expectedCenterColor,
      centerRgb.r,
      centerRgb.g,
      centerRgb.b,
    );

    // 3) Second pass: classify (force center to known color)
    const lowConfidenceThreshold = 0.7; // same threshold UI uses for warnings

    final colors = <List<CubeColor?>>[];
    final confidences = <List<double>>[];

    for (int row = 0; row < 3; row++) {
      final rowColors = <CubeColor?>[];
      final rowConfidences = <double>[];

      for (int col = 0; col < 3; col++) {
        // Center is known and fixed - don't guess it
        if (row == 1 && col == 1) {
          rowColors.add(expectedCenterColor);
          rowConfidences.add(1.0);
          continue;
        }

        final rgb = samples[row][col];

        // Always use classifyColor (hybrid calibrated+defaults)
        // Don't use classifyWithCalibration until all 6 are calibrated
        final detected = _colorService.classifyColor(rgb.r, rgb.g, rgb.b);

        // If low confidence, show as "uncertain" instead of a wrong color
        final shownColor =
            (detected.color != null && detected.confidence >= lowConfidenceThreshold)
                ? detected.color
                : null;

        rowColors.add(shownColor);
        rowConfidences.add(detected.confidence);
      }

      colors.add(rowColors);
      confidences.add(rowConfidences);
    }

    return (
      colors: colors,
      confidences: confidences,
      centerRgb: centerRgb,
    );
  }

  /// Sample a region using median RGB values (more robust to noise/highlights)
  /// Filters out glare pixels, falls back to unfiltered median if too many filtered
  ({int r, int g, int b}) _sampleRegionMedian(
    img.Image image,
    int centerX,
    int centerY,
    int radius,
  ) {
    // Keep both filtered and unfiltered sets
    final rAll = <int>[], gAll = <int>[], bAll = <int>[];
    final rFilt = <int>[], gFilt = <int>[], bFilt = <int>[];

    for (int dy = -radius; dy <= radius; dy++) {
      for (int dx = -radius; dx <= radius; dx++) {
        final x = (centerX + dx).clamp(0, image.width - 1);
        final y = (centerY + dy).clamp(0, image.height - 1);

        final pixel = image.getPixel(x, y);
        final r = pixel.r.toInt();
        final g = pixel.g.toInt();
        final b = pixel.b.toInt();

        // Always add to unfiltered set
        rAll.add(r);
        gAll.add(g);
        bAll.add(b);

        // Filter glare pixels: high brightness + low saturation
        final maxC = [r, g, b].reduce((a, b) => a > b ? a : b);
        final minC = [r, g, b].reduce((a, b) => a < b ? a : b);
        final brightness = maxC / 255.0;
        final saturation = maxC > 0 ? (maxC - minC) / maxC : 0.0;

        // Only add to filtered set if not glare
        if (!(brightness > 0.9 && saturation < 0.2)) {
          rFilt.add(r);
          gFilt.add(g);
          bFilt.add(b);
        }
      }
    }

    // Use filtered set if we kept at least 25% of pixels, otherwise use all
    final useFiltered = rFilt.length >= (rAll.length * 0.25);
    final rValues = useFiltered ? rFilt : rAll;
    final gValues = useFiltered ? gFilt : gAll;
    final bValues = useFiltered ? bFilt : bAll;

    // Sort and take median
    rValues.sort();
    gValues.sort();
    bValues.sort();

    final mid = rValues.length ~/ 2;
    return (
      r: rValues[mid],
      g: gValues[mid],
      b: bValues[mid],
    );
  }

  void _retake() {
    setState(() {
      _capturedImage = null;
      _detectedColors = null;
      _confidenceScores = null;
      _errorMessage = null;
    });
  }

  void _correctColor(int row, int col, CubeColor color) {
    if (_detectedColors == null) return;
    setState(() {
      _detectedColors![row][col] = color;
      // Mark as high confidence since user manually set it
      _confidenceScores?[row][col] = 1.0;
    });
  }

  void _confirmFace() {
    if (_detectedColors == null) return;

    // Check all colors are set
    for (final row in _detectedColors!) {
      for (final color in row) {
        if (color == null) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Please set all colors before confirming'),
            ),
          );
          return;
        }
      }
    }

    // Store the scanned face
    final faceInfo = _faceOrder[_currentFaceIndex];
    _scannedFaces[faceInfo.face] = _detectedColors!.map((row) {
      return row.map((c) => c!).toList();
    }).toList();

    // Move to next face or finish
    if (_currentFaceIndex < _faceOrder.length - 1) {
      setState(() {
        _currentFaceIndex++;
        _capturedImage = null;
        _detectedColors = null;
        _confidenceScores = null;
      });
    } else {
      _finishScanning();
    }
  }

  void _finishScanning() {
    // Apply all scanned faces to the cube
    final cubeProvider = context.read<CubeProvider>();

    for (final entry in _scannedFaces.entries) {
      final face = entry.key;
      final colors = entry.value;

      for (int row = 0; row < 3; row++) {
        for (int col = 0; col < 3; col++) {
          cubeProvider.setColorAt(face, row, col, colors[row][col]);
        }
      }
    }

    Navigator.of(context).pop(true);
  }

  @override
  Widget build(BuildContext context) {
    final faceInfo = _faceOrder[_currentFaceIndex];

    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        title: Text(_detectedColors != null ? 'Confirm Colors' : 'Scan Cube'),
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
        actions: [
          if (_colorService.isCalibrated)
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: Chip(
                label: Text(
                  '${_colorService.isCalibrated ? _currentFaceIndex : 0} calibrated',
                  style: const TextStyle(fontSize: 12),
                ),
                backgroundColor: Colors.green.withValues(alpha: 0.3),
              ),
            ),
          IconButton(
            icon: const Icon(Icons.help_outline),
            onPressed: _showHelp,
          ),
        ],
      ),
      body: _detectedColors != null
          ? _buildConfirmationView()
          : _buildCaptureView(faceInfo),
    );
  }

  Widget _buildCaptureView(FaceScanInfo faceInfo) {
    return Column(
      children: [
        // Instructions
        Container(
          padding: const EdgeInsets.all(16),
          color: Colors.black87,
          child: Column(
            children: [
              Text(
                'Scan ${faceInfo.name} face',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 8),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    width: 24,
                    height: 24,
                    decoration: BoxDecoration(
                      color: faceInfo.centerColor.color,
                      border: Border.all(color: Colors.white, width: 2),
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    faceInfo.instruction,
                    style: const TextStyle(color: Colors.white70, fontSize: 16),
                  ),
                ],
              ),
              if (_colorService.isCalibrated) ...[
                const SizedBox(height: 8),
                const Text(
                  'Calibration active - detection accuracy improved',
                  style: TextStyle(color: Colors.green, fontSize: 12),
                ),
              ],
            ],
          ),
        ),

        // Main content area
        Expanded(
          child: Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (_errorMessage != null) ...[
                  Icon(Icons.error_outline, color: Colors.red, size: 48),
                  const SizedBox(height: 16),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 32),
                    child: Text(
                      _errorMessage!,
                      style: const TextStyle(color: Colors.red),
                      textAlign: TextAlign.center,
                    ),
                  ),
                  const SizedBox(height: 24),
                ] else ...[
                  // Grid guide preview
                  Container(
                    width: 200,
                    height: 200,
                    decoration: BoxDecoration(
                      border: Border.all(color: Colors.white, width: 3),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Column(
                      children: List.generate(3, (row) {
                        return Expanded(
                          child: Row(
                            children: List.generate(3, (col) {
                              final isCenter = row == 1 && col == 1;
                              return Expanded(
                                child: Container(
                                  margin: const EdgeInsets.all(2),
                                  decoration: BoxDecoration(
                                    color: isCenter
                                        ? faceInfo.centerColor.color.withValues(alpha: 0.5)
                                        : Colors.white10,
                                    borderRadius: BorderRadius.circular(4),
                                    border: Border.all(
                                      color: Colors.white30,
                                      width: 1,
                                    ),
                                  ),
                                ),
                              );
                            }),
                          ),
                        );
                      }),
                    ),
                  ),
                  const SizedBox(height: 24),
                  const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 32),
                    child: Text(
                      'Position the cube face so it fills the grid\nGood lighting helps accuracy',
                      style: TextStyle(color: Colors.white70),
                      textAlign: TextAlign.center,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),

        // Progress and capture button
        Container(
          padding: const EdgeInsets.all(24),
          color: Colors.black87,
          child: Column(
            children: [
              // Progress indicator
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(_faceOrder.length, (index) {
                  final isComplete = _scannedFaces.containsKey(_faceOrder[index].face);
                  final isCurrent = index == _currentFaceIndex;
                  return Container(
                    width: 12,
                    height: 12,
                    margin: const EdgeInsets.symmetric(horizontal: 4),
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: isComplete
                          ? Colors.green
                          : isCurrent
                              ? Colors.white
                              : Colors.grey,
                      border: isCurrent
                          ? Border.all(color: Colors.white, width: 2)
                          : null,
                    ),
                  );
                }),
              ),
              const SizedBox(height: 8),
              Text(
                '${_currentFaceIndex + 1} of ${_faceOrder.length}',
                style: const TextStyle(color: Colors.white70),
              ),
              const SizedBox(height: 16),

              // Capture button
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: _isProcessing ? null : _captureImage,
                  icon: _isProcessing
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Icon(Icons.camera_alt),
                  label: Text(_isProcessing ? 'PROCESSING...' : 'TAKE PHOTO'),
                  style: ElevatedButton.styleFrom(
                    padding: const EdgeInsets.all(16),
                    backgroundColor: AppTheme.primary,
                    foregroundColor: Colors.white,
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildConfirmationView() {
    return ColorConfirmation(
      colors: _detectedColors!,
      confidences: _confidenceScores,
      faceName: _faceOrder[_currentFaceIndex].name,
      onColorChanged: _correctColor,
      onRetake: _retake,
      onConfirm: _confirmFace,
    );
  }

  void _showHelp() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('How to Scan'),
        content: const Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('1. Hold the cube so one face is clearly visible'),
            SizedBox(height: 8),
            Text('2. Make sure lighting is even (no shadows or glare)'),
            SizedBox(height: 8),
            Text('3. Center the cube face in frame'),
            SizedBox(height: 8),
            Text('4. Tap TAKE PHOTO to capture'),
            SizedBox(height: 8),
            Text('5. Cells with yellow borders have low confidence - tap to correct'),
            SizedBox(height: 8),
            Text('6. Tap CONFIRM to save and move to next face'),
            SizedBox(height: 12),
            Text(
              'Tip: The app calibrates using center stickers for better accuracy on subsequent faces.',
              style: TextStyle(fontStyle: FontStyle.italic, fontSize: 12),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Got it'),
          ),
        ],
      ),
    );
  }
}
