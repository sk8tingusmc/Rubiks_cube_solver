import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../../core/constants/cube_colors.dart';

/// Result of detecting a single color
class DetectedColor {
  final CubeColor? color; // null if uncertain
  final double confidence; // 0.0 to 1.0
  final Color rawRgb; // Original sampled color
  final double deltaE; // Distance to matched color (lower = better match)

  DetectedColor({
    required this.color,
    required this.confidence,
    required this.rawRgb,
    this.deltaE = 0.0,
  });
}

/// CIE Lab color representation
class LabColor {
  final double l; // Lightness: 0-100
  final double a; // Green-Red: -128 to 127
  final double b; // Blue-Yellow: -128 to 127

  const LabColor(this.l, this.a, this.b);

  @override
  String toString() => 'Lab($l, $a, $b)';
}

/// HSV color representation
class HsvColor {
  final double h; // Hue: 0-360
  final double s; // Saturation: 0-100
  final double v; // Value/Brightness: 0-100

  HsvColor(this.h, this.s, this.v);

  @override
  String toString() => 'HSV($h, $s, $v)';
}

/// Calibrated color prototype from center sticker
class ColorPrototype {
  final CubeColor cubeColor;
  final LabColor labColor;
  final Color rgbColor;

  ColorPrototype({
    required this.cubeColor,
    required this.labColor,
    required this.rgbColor,
  });
}

/// Service for detecting Rubik's cube colors from images
/// Uses CIE Lab color space with deltaE for accurate color matching
class ColorDetectionService {
  /// Calibrated color prototypes from center stickers
  final Map<CubeColor, ColorPrototype> _calibratedPrototypes = {};

  /// Default Lab color prototypes for standard Rubik's cube colors
  /// These are used before calibration or as fallback
  /// Tuned for better green/orange separation under various lighting
  static const Map<CubeColor, LabColor> _defaultLabColors = {
    CubeColor.white: LabColor(95.0, 0.0, 0.0),    // Near-white
    CubeColor.yellow: LabColor(90.0, -5.0, 85.0), // Bright yellow
    CubeColor.orange: LabColor(62.0, 50.0, 60.0), // Rubik's orange - higher +a (more red)
    CubeColor.red: LabColor(42.0, 68.0, 42.0),    // Rubik's red - higher +a
    CubeColor.green: LabColor(50.0, -65.0, 25.0), // Rubik's green - more negative a, less yellow
    CubeColor.blue: LabColor(32.0, 20.0, -60.0),  // Rubik's blue
  };

  /// Check if we have calibrated prototypes
  bool get isCalibrated => _calibratedPrototypes.isNotEmpty;

  /// Clear calibration data
  void clearCalibration() {
    _calibratedPrototypes.clear();
  }

  /// Calibrate with center sticker color
  /// Rejects washed-out samples for strongly colored stickers
  /// Uses exponential smoothing to reduce jitter from frame-to-frame variation
  void calibrateColor(CubeColor cubeColor, int r, int g, int b) {
    final hsv = rgbToHsv(r, g, b);

    // For strongly colored stickers, reject washed-out samples (glare)
    final isStrongColor = cubeColor == CubeColor.green ||
        cubeColor == CubeColor.blue ||
        cubeColor == CubeColor.red ||
        cubeColor == CubeColor.orange;

    if (isStrongColor && (hsv.s < 15 || hsv.v < 20)) {
      // Don't overwrite prototype with a bad (washed-out or too dark) sample
      return;
    }

    final lab = rgbToLab(r, g, b);

    // Smooth updates: blend with previous calibration to reduce jitter
    final prev = _calibratedPrototypes[cubeColor];
    final blended = prev == null
        ? lab
        : LabColor(
            prev.labColor.l * 0.7 + lab.l * 0.3,
            prev.labColor.a * 0.7 + lab.a * 0.3,
            prev.labColor.b * 0.7 + lab.b * 0.3,
          );

    _calibratedPrototypes[cubeColor] = ColorPrototype(
      cubeColor: cubeColor,
      labColor: blended,
      rgbColor: Color.fromARGB(255, r, g, b),
    );
  }

  /// Convert RGB to XYZ (intermediate for Lab conversion)
  ({double x, double y, double z}) rgbToXyz(int r, int g, int b) {
    // Normalize to 0-1 and apply sRGB gamma correction
    double rf = r / 255.0;
    double gf = g / 255.0;
    double bf = b / 255.0;

    // Apply inverse sRGB companding
    rf = rf > 0.04045 ? math.pow((rf + 0.055) / 1.055, 2.4).toDouble() : rf / 12.92;
    gf = gf > 0.04045 ? math.pow((gf + 0.055) / 1.055, 2.4).toDouble() : gf / 12.92;
    bf = bf > 0.04045 ? math.pow((bf + 0.055) / 1.055, 2.4).toDouble() : bf / 12.92;

    // Scale to 0-100
    rf *= 100;
    gf *= 100;
    bf *= 100;

    // Convert to XYZ using D65 illuminant matrix
    final x = rf * 0.4124564 + gf * 0.3575761 + bf * 0.1804375;
    final y = rf * 0.2126729 + gf * 0.7151522 + bf * 0.0721750;
    final z = rf * 0.0193339 + gf * 0.1191920 + bf * 0.9503041;

    return (x: x, y: y, z: z);
  }

  /// Convert XYZ to Lab
  LabColor xyzToLab(double x, double y, double z) {
    // D65 reference white point
    const refX = 95.047;
    const refY = 100.000;
    const refZ = 108.883;

    double fx = x / refX;
    double fy = y / refY;
    double fz = z / refZ;

    // Apply f function
    const epsilon = 0.008856;
    const kappa = 903.3;

    fx = fx > epsilon ? math.pow(fx, 1 / 3).toDouble() : (kappa * fx + 16) / 116;
    fy = fy > epsilon ? math.pow(fy, 1 / 3).toDouble() : (kappa * fy + 16) / 116;
    fz = fz > epsilon ? math.pow(fz, 1 / 3).toDouble() : (kappa * fz + 16) / 116;

    final l = 116 * fy - 16;
    final a = 500 * (fx - fy);
    final b = 200 * (fy - fz);

    return LabColor(l, a, b);
  }

  /// Convert RGB directly to Lab
  LabColor rgbToLab(int r, int g, int b) {
    final xyz = rgbToXyz(r, g, b);
    return xyzToLab(xyz.x, xyz.y, xyz.z);
  }

  /// Calculate deltaE2000 (CIEDE2000) - most accurate color difference formula
  double deltaE2000(LabColor lab1, LabColor lab2) {
    final l1 = lab1.l, a1 = lab1.a, b1 = lab1.b;
    final l2 = lab2.l, a2 = lab2.a, b2 = lab2.b;

    // Calculate C and h
    final c1 = math.sqrt(a1 * a1 + b1 * b1);
    final c2 = math.sqrt(a2 * a2 + b2 * b2);
    final cAvg = (c1 + c2) / 2;

    final cAvg7 = math.pow(cAvg, 7);
    final g = 0.5 * (1 - math.sqrt(cAvg7 / (cAvg7 + math.pow(25, 7))));

    final a1Prime = a1 * (1 + g);
    final a2Prime = a2 * (1 + g);

    final c1Prime = math.sqrt(a1Prime * a1Prime + b1 * b1);
    final c2Prime = math.sqrt(a2Prime * a2Prime + b2 * b2);

    double h1Prime = math.atan2(b1, a1Prime) * 180 / math.pi;
    if (h1Prime < 0) h1Prime += 360;

    double h2Prime = math.atan2(b2, a2Prime) * 180 / math.pi;
    if (h2Prime < 0) h2Prime += 360;

    // Calculate differences
    final deltaL = l2 - l1;
    final deltaC = c2Prime - c1Prime;

    double deltaH;
    if (c1Prime * c2Prime == 0) {
      deltaH = 0;
    } else {
      double dhPrime = h2Prime - h1Prime;
      if (dhPrime > 180) dhPrime -= 360;
      if (dhPrime < -180) dhPrime += 360;
      deltaH = 2 * math.sqrt(c1Prime * c2Prime) * math.sin(dhPrime * math.pi / 360);
    }

    // Calculate averages
    final lAvg = (l1 + l2) / 2;
    final cAvgPrime = (c1Prime + c2Prime) / 2;

    double hAvgPrime;
    if (c1Prime * c2Prime == 0) {
      hAvgPrime = h1Prime + h2Prime;
    } else {
      if ((h1Prime - h2Prime).abs() <= 180) {
        hAvgPrime = (h1Prime + h2Prime) / 2;
      } else if (h1Prime + h2Prime < 360) {
        hAvgPrime = (h1Prime + h2Prime + 360) / 2;
      } else {
        hAvgPrime = (h1Prime + h2Prime - 360) / 2;
      }
    }

    // Calculate T
    final t = 1 -
        0.17 * math.cos((hAvgPrime - 30) * math.pi / 180) +
        0.24 * math.cos(2 * hAvgPrime * math.pi / 180) +
        0.32 * math.cos((3 * hAvgPrime + 6) * math.pi / 180) -
        0.20 * math.cos((4 * hAvgPrime - 63) * math.pi / 180);

    // Calculate weighting functions
    final lAvgMinus50Sq = (lAvg - 50) * (lAvg - 50);
    final sl = 1 + (0.015 * lAvgMinus50Sq) / math.sqrt(20 + lAvgMinus50Sq);
    final sc = 1 + 0.045 * cAvgPrime;
    final sh = 1 + 0.015 * cAvgPrime * t;

    final cAvgPrime7 = math.pow(cAvgPrime, 7);
    final rc = 2 * math.sqrt(cAvgPrime7 / (cAvgPrime7 + math.pow(25, 7)));

    // Δθ = 30 * exp(-((h̄' - 275) / 25)^2)
    final deltaTheta = 30.0 *
        math.exp(-math.pow((hAvgPrime - 275.0) / 25.0, 2).toDouble());

    // Rt = -sin(2Δθ) * Rc   (Δθ is in degrees)
    final rt = -math.sin(2.0 * deltaTheta * math.pi / 180.0) * rc;

    // Calculate final deltaE2000
    final deltaE = math.sqrt(
      math.pow(deltaL / sl, 2) +
      math.pow(deltaC / sc, 2) +
      math.pow(deltaH / sh, 2) +
      rt * (deltaC / sc) * (deltaH / sh)
    );

    return deltaE;
  }

  /// Converts RGB to HSV (still useful for some checks)
  HsvColor rgbToHsv(int r, int g, int b) {
    final rf = r / 255.0;
    final gf = g / 255.0;
    final bf = b / 255.0;

    final maxC = math.max(rf, math.max(gf, bf));
    final minC = math.min(rf, math.min(gf, bf));
    final delta = maxC - minC;

    double h = 0;
    if (delta != 0) {
      if (maxC == rf) {
        h = 60 * (((gf - bf) / delta) % 6);
      } else if (maxC == gf) {
        h = 60 * ((bf - rf) / delta + 2);
      } else {
        h = 60 * ((rf - gf) / delta + 4);
      }
    }
    if (h < 0) h += 360;

    final s = maxC == 0 ? 0.0 : (delta / maxC) * 100;
    final v = maxC * 100;

    return HsvColor(h, s, v);
  }

  /// Classifies an RGB color to a CubeColor using Lab color space and deltaE2000
  DetectedColor classifyColor(int r, int g, int b) {
    final rawRgb = Color.fromARGB(255, r, g, b);
    final sampleLab = rgbToLab(r, g, b);
    final hsv = rgbToHsv(r, g, b);

    // Quick check for very dark colors (unreliable)
    if (hsv.v < 15) {
      return DetectedColor(
        color: null,
        confidence: 0.0,
        rawRgb: rawRgb,
        deltaE: 100.0,
      );
    }

    // Find best matching color using deltaE2000
    CubeColor? bestColor;
    double bestDeltaE = double.infinity;
    double secondBestDeltaE = double.infinity;
    CubeColor? secondBestColor;

    for (final cubeColor in CubeColor.values) {
      // Use calibrated prototype if available, otherwise default
      final prototype = _calibratedPrototypes[cubeColor];
      final refLab = prototype?.labColor ?? _defaultLabColors[cubeColor]!;

      final dE = deltaE2000(sampleLab, refLab);

      if (dE < bestDeltaE) {
        secondBestDeltaE = bestDeltaE;
        secondBestColor = bestColor;
        bestDeltaE = dE;
        bestColor = cubeColor;
      } else if (dE < secondBestDeltaE) {
        secondBestDeltaE = dE;
        secondBestColor = cubeColor;
      }
    }

    // Helper to swap best with second-best (keeps deltaE values meaningful)
    void swapBestWithSecond() {
      final tmpColor = bestColor;
      bestColor = secondBestColor;
      secondBestColor = tmpColor;
      final tmpDE = bestDeltaE;
      bestDeltaE = secondBestDeltaE;
      secondBestDeltaE = tmpDE;
    }

    // Green/Orange disambiguation (common under warm lighting)
    final marginGO = secondBestDeltaE - bestDeltaE;
    final isGreenOrangePair =
        (bestColor == CubeColor.green && secondBestColor == CubeColor.orange) ||
        (bestColor == CubeColor.orange && secondBestColor == CubeColor.green);

    if (isGreenOrangePair && marginGO < 12) {
      // Hue hint: green ~ 60-170, orange ~ 10-50
      final hue = hsv.h;
      // RGB hint: green has more G channel than R
      bool preferGreen = (hue >= 60 && hue <= 170) || (g > r * 1.2);
      bool preferOrange = (hue <= 50 || hue >= 340) || (r > g * 1.1 && hue < 50);

      if (preferGreen && bestColor != CubeColor.green) {
        swapBestWithSecond();
      } else if (preferOrange && !preferGreen && bestColor != CubeColor.orange) {
        swapBestWithSecond();
      }
    }

    // Orange/Red disambiguation (very common under warm light)
    final marginOR = secondBestDeltaE - bestDeltaE;
    final isOrangeRedPair =
        (bestColor == CubeColor.orange && secondBestColor == CubeColor.red) ||
        (bestColor == CubeColor.red && secondBestColor == CubeColor.orange);

    if (isOrangeRedPair && marginOR < 12) {
      // Hue hint: orange ~ 12-60, red ~ near 0 (or 350+)
      final hue = hsv.h;
      // Lab hint: orange has higher +b (more yellow) than red
      final bLab = sampleLab.b;

      bool preferOrange = (hue >= 12 && hue <= 60) || (bLab >= 55);
      bool preferRed = (hue <= 8 || hue >= 350) || (bLab <= 45);

      if (preferOrange && bestColor != CubeColor.orange) {
        swapBestWithSecond();
      } else if (preferRed && !preferOrange && bestColor != CubeColor.red) {
        swapBestWithSecond();
      }
    }

    // Calculate confidence based on:
    // 1. Absolute deltaE (lower = better)
    // 2. Margin between best and second best (larger = more confident)
    final margin = secondBestDeltaE - bestDeltaE; // Recalculate after swaps
    double confidence;

    if (bestDeltaE < 10) {
      // Excellent match
      confidence = 0.95;
    } else if (bestDeltaE < 20) {
      // Good match
      confidence = 0.85 - (bestDeltaE - 10) * 0.02;
    } else if (bestDeltaE < 35) {
      // Acceptable match
      confidence = 0.65 - (bestDeltaE - 20) * 0.02;
    } else {
      // Poor match
      confidence = 0.3;
    }

    // Boost confidence if margin is large
    if (margin > 15) {
      confidence = math.min(1.0, confidence + 0.1);
    } else if (margin < 5) {
      // Colors are too close - reduce confidence
      confidence *= 0.7;
    }

    // If confidence is too low, mark as uncertain
    if (confidence < 0.5 || bestDeltaE > 45) {
      return DetectedColor(
        color: null, // Uncertain
        confidence: confidence,
        rawRgb: rawRgb,
        deltaE: bestDeltaE,
      );
    }

    return DetectedColor(
      color: bestColor,
      confidence: confidence.clamp(0.0, 1.0),
      rawRgb: rawRgb,
      deltaE: bestDeltaE,
    );
  }

  /// Classify using only calibrated prototypes (for use after calibration)
  DetectedColor classifyWithCalibration(int r, int g, int b) {
    if (!isCalibrated) {
      return classifyColor(r, g, b);
    }

    final rawRgb = Color.fromARGB(255, r, g, b);
    final sampleLab = rgbToLab(r, g, b);

    CubeColor? bestColor;
    double bestDeltaE = double.infinity;
    double secondBestDeltaE = double.infinity;

    for (final entry in _calibratedPrototypes.entries) {
      final dE = deltaE2000(sampleLab, entry.value.labColor);
      if (dE < bestDeltaE) {
        secondBestDeltaE = bestDeltaE;
        bestDeltaE = dE;
        bestColor = entry.key;
      } else if (dE < secondBestDeltaE) {
        secondBestDeltaE = dE;
      }
    }

    // With calibration, we can be more strict - colors should match well
    final margin = secondBestDeltaE - bestDeltaE;
    double confidence;

    if (bestDeltaE < 15) {
      confidence = 0.95;
    } else if (bestDeltaE < 25) {
      confidence = 0.80;
    } else if (bestDeltaE < 40) {
      confidence = 0.60;
    } else {
      confidence = 0.30;
    }

    // Margin boost
    if (margin > 10) {
      confidence = math.min(1.0, confidence + 0.1);
    }

    return DetectedColor(
      color: bestColor,
      confidence: confidence.clamp(0.0, 1.0),
      rawRgb: rawRgb,
      deltaE: bestDeltaE,
    );
  }
}
