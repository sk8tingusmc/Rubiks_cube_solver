import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// App settings provider
class SettingsProvider extends ChangeNotifier {
  static const String _keyAnimationSpeed = 'animation_speed';
  static const String _keyShowNotation = 'show_notation';
  static const String _keyShowDescription = 'show_description';
  static const String _keyIsPremium = 'is_premium';

  double _animationSpeed = 1.0; // 0.5 = slow, 1.0 = normal, 2.0 = fast
  bool _showNotation = true;
  bool _showDescription = true;
  bool _isPremium = false;

  // Getters
  double get animationSpeed => _animationSpeed;
  bool get showNotation => _showNotation;
  bool get showDescription => _showDescription;
  bool get isPremium => _isPremium;

  /// Animation duration per move (base: 500ms)
  Duration get moveDuration =>
      Duration(milliseconds: (500 / _animationSpeed).round());

  /// Load settings from storage
  Future<void> loadSettings() async {
    final prefs = await SharedPreferences.getInstance();
    _animationSpeed = prefs.getDouble(_keyAnimationSpeed) ?? 1.0;
    _showNotation = prefs.getBool(_keyShowNotation) ?? true;
    _showDescription = prefs.getBool(_keyShowDescription) ?? true;
    _isPremium = prefs.getBool(_keyIsPremium) ?? false;
    notifyListeners();
  }

  /// Set animation speed
  Future<void> setAnimationSpeed(double speed) async {
    _animationSpeed = speed.clamp(0.25, 4.0);
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setDouble(_keyAnimationSpeed, _animationSpeed);
  }

  /// Toggle notation display
  Future<void> toggleNotation() async {
    _showNotation = !_showNotation;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_keyShowNotation, _showNotation);
  }

  /// Toggle description display
  Future<void> toggleDescription() async {
    _showDescription = !_showDescription;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_keyShowDescription, _showDescription);
  }

  /// Set premium status (placeholder for IAP)
  Future<void> setPremium(bool value) async {
    _isPremium = value;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_keyIsPremium, value);
  }
}
