import 'package:flutter/material.dart';
import '../../app/theme/app_theme.dart';

/// Standard Rubik's cube colors
enum CubeColor {
  white,
  yellow,
  green,
  blue,
  red,
  orange,
}

extension CubeColorExtension on CubeColor {
  /// Get the display color for this cube color
  Color get color {
    switch (this) {
      case CubeColor.white:
        return AppTheme.cubeWhite;
      case CubeColor.yellow:
        return AppTheme.cubeYellow;
      case CubeColor.green:
        return AppTheme.cubeGreen;
      case CubeColor.blue:
        return AppTheme.cubeBlue;
      case CubeColor.red:
        return AppTheme.cubeRed;
      case CubeColor.orange:
        return AppTheme.cubeOrange;
    }
  }

  /// Get the single character notation for this color
  String get notation {
    switch (this) {
      case CubeColor.white:
        return 'W';
      case CubeColor.yellow:
        return 'Y';
      case CubeColor.green:
        return 'G';
      case CubeColor.blue:
        return 'B';
      case CubeColor.red:
        return 'R';
      case CubeColor.orange:
        return 'O';
    }
  }

  /// Get the display name
  String get displayName {
    switch (this) {
      case CubeColor.white:
        return 'White';
      case CubeColor.yellow:
        return 'Yellow';
      case CubeColor.green:
        return 'Green';
      case CubeColor.blue:
        return 'Blue';
      case CubeColor.red:
        return 'Red';
      case CubeColor.orange:
        return 'Orange';
    }
  }

  /// Parse from notation character
  static CubeColor fromNotation(String char) {
    switch (char.toUpperCase()) {
      case 'W':
        return CubeColor.white;
      case 'Y':
        return CubeColor.yellow;
      case 'G':
        return CubeColor.green;
      case 'B':
        return CubeColor.blue;
      case 'R':
        return CubeColor.red;
      case 'O':
        return CubeColor.orange;
      default:
        throw ArgumentError('Unknown color notation: $char');
    }
  }
}

/// Face positions on a Rubik's cube
enum FacePosition {
  up,    // U - White (top)
  down,  // D - Yellow (bottom)
  front, // F - Green
  back,  // B - Blue
  left,  // L - Orange
  right, // R - Red
}

extension FacePositionExtension on FacePosition {
  /// Standard notation character
  String get notation {
    switch (this) {
      case FacePosition.up:
        return 'U';
      case FacePosition.down:
        return 'D';
      case FacePosition.front:
        return 'F';
      case FacePosition.back:
        return 'B';
      case FacePosition.left:
        return 'L';
      case FacePosition.right:
        return 'R';
    }
  }

  /// Display name
  String get displayName {
    switch (this) {
      case FacePosition.up:
        return 'Up';
      case FacePosition.down:
        return 'Down';
      case FacePosition.front:
        return 'Front';
      case FacePosition.back:
        return 'Back';
      case FacePosition.left:
        return 'Left';
      case FacePosition.right:
        return 'Right';
    }
  }

  /// Standard solved center color for this face
  CubeColor get solvedCenterColor {
    switch (this) {
      case FacePosition.up:
        return CubeColor.white;
      case FacePosition.down:
        return CubeColor.yellow;
      case FacePosition.front:
        return CubeColor.green;
      case FacePosition.back:
        return CubeColor.blue;
      case FacePosition.left:
        return CubeColor.orange;
      case FacePosition.right:
        return CubeColor.red;
    }
  }

  /// Opposite face
  FacePosition get opposite {
    switch (this) {
      case FacePosition.up:
        return FacePosition.down;
      case FacePosition.down:
        return FacePosition.up;
      case FacePosition.front:
        return FacePosition.back;
      case FacePosition.back:
        return FacePosition.front;
      case FacePosition.left:
        return FacePosition.right;
      case FacePosition.right:
        return FacePosition.left;
    }
  }

  /// Parse from notation character
  static FacePosition fromNotation(String char) {
    switch (char.toUpperCase()) {
      case 'U':
        return FacePosition.up;
      case 'D':
        return FacePosition.down;
      case 'F':
        return FacePosition.front;
      case 'B':
        return FacePosition.back;
      case 'L':
        return FacePosition.left;
      case 'R':
        return FacePosition.right;
      default:
        throw ArgumentError('Unknown face notation: $char');
    }
  }
}
