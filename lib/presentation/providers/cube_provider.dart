import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../core/constants/cube_colors.dart';
import '../../core/utils/cube_validator.dart';
import '../../domain/models/cube_model.dart';
import '../../domain/models/move.dart';
import '../../domain/models/solution.dart';
import '../../domain/algorithms/cuber_solver.dart';
import '../../domain/algorithms/kociemba_solver.dart';
import '../../domain/algorithms/all_solvers.dart';

/// State for the cube input and solving
class CubeProvider extends ChangeNotifier {
  CubeModel _cube = CubeModel.blank(3);
  CubeColor _selectedColor = CubeColor.white;
  CubeValidationResult? _validationResult;
  Solution? _solution;
  bool _isSolving = false;
  String? _solveError;
  int _currentStep = 0;
  bool _isPlaying = false;
  SolverType _selectedSolver = SolverType.kociemba;

  // Getters
  CubeModel get cube => _cube;
  CubeColor get selectedColor => _selectedColor;
  CubeValidationResult? get validationResult => _validationResult;
  Solution? get solution => _solution;
  bool get isSolving => _isSolving;
  String? get solveError => _solveError;
  int get currentStep => _currentStep;
  bool get isPlaying => _isPlaying;
  SolverType get selectedSolver => _selectedSolver;

  bool get hasValidCube => _validationResult?.isValid ?? false;
  bool get hasSolution => _solution != null;
  bool get canSolve => !_isSolving && _cube.hasValidColorCounts;
  Move? get currentMove => _solution?.getMoveAt(_currentStep);
  int get totalSteps => _solution?.moveCount ?? 0;
  bool get isAtStart => _currentStep == 0;
  bool get isAtEnd => _solution == null || _currentStep >= totalSteps;

  /// Reset to a blank cube
  void resetCube() {
    _cube = CubeModel.blank(3);
    _validationResult = null;
    _solution = null;
    _solveError = null;
    _currentStep = 0;
    _isPlaying = false;
    notifyListeners();
  }

  /// Reset to a solved cube (for testing)
  void setSolvedCube() {
    _cube = CubeModel.solved(3);
    _validationResult = null;
    _solution = null;
    _solveError = null;
    _currentStep = 0;
    _isPlaying = false;
    notifyListeners();
  }

  /// Select a color for painting
  void selectColor(CubeColor color) {
    _selectedColor = color;
    notifyListeners();
  }

  /// Select a solving algorithm
  void selectSolver(SolverType solver) {
    _selectedSolver = solver;
    notifyListeners();
  }

  /// Set color at a specific position
  /// Note: Center stickers are protected and cannot be changed
  void setColorAt(FacePosition face, int row, int col, CubeColor color) {
    // Block changing center stickers
    if (_cube.isCenterPosition(row, col)) {
      return; // Centers are locked
    }

    _cube.setColor(face, row, col, color);
    _validationResult = null; // Invalidate validation
    _solution = null; // Clear any previous solution
    _solveError = null;
    notifyListeners();
  }

  /// Paint with selected color (allows overpainting to fix mistakes)
  /// Center stickers are LOCKED and cannot be changed
  void paintAt(FacePosition face, int row, int col) {
    // Block painting on center stickers - they are locked
    if (_cube.isCenterPosition(row, col)) {
      return; // Centers are pre-set and cannot be changed
    }

    final currentColor = _cube.getColor(face, row, col);
    if (currentColor == _selectedColor) {
      // Same color, nothing to do
      return;
    }

    // Always allow painting - user needs to be able to fix mistakes
    // Even if a color is at 9/9, they may need to overpaint to correct errors
    // The solve button is disabled until all colors are exactly 9
    setColorAt(face, row, col, _selectedColor);
  }

  /// Validate the current cube state
  void validateCube() {
    _validationResult = CubeValidator.validate3x3(_cube);
    notifyListeners();
  }

  /// Solve the cube using the selected algorithm
  Future<void> solveCube() async {
    if (_isSolving) return;

    _isSolving = true;
    _solveError = null;
    _solution = null;
    _currentStep = 0;
    notifyListeners();

    // First validate
    _validationResult = CubeValidator.validate3x3(_cube);
    if (!_validationResult!.isValid) {
      _isSolving = false;
      _solveError = _validationResult!.errors.join('\n');
      notifyListeners();
      return;
    }

    // Solve using the selected algorithm
    final result = await SolverFactory.solve(_selectedSolver, _cube);

    _isSolving = false;

    if (result.hasSolution) {
      // Update the algorithm name in the solution to match selected solver
      _solution = Solution(
        moves: result.solution!.moves,
        algorithm: _selectedSolver.displayName,
        computeTime: result.solution!.computeTime,
      );
      _solveError = null;
    } else {
      _solution = null;
      _solveError = result.error ?? 'Unknown error';
    }

    notifyListeners();
  }

  /// Go to next step
  void nextStep() {
    if (_solution != null && _currentStep < _solution!.moveCount) {
      _currentStep++;
      notifyListeners();
    }
  }

  /// Go to previous step
  void previousStep() {
    if (_currentStep > 0) {
      _currentStep--;
      notifyListeners();
    }
  }

  /// Go to specific step
  void goToStep(int step) {
    if (_solution != null && step >= 0 && step <= _solution!.moveCount) {
      _currentStep = step;
      notifyListeners();
    }
  }

  /// Start/stop auto-play
  void togglePlay() {
    _isPlaying = !_isPlaying;
    notifyListeners();
  }

  /// Stop playing
  void stopPlay() {
    _isPlaying = false;
    notifyListeners();
  }

  /// Get cube state at current step (for 3D visualization)
  CubeModel getCubeAtCurrentStep() {
    if (_solution == null || _currentStep == 0) {
      return _cube;
    }

    // Apply moves up to current step
    var result = _cube.copy();
    for (int i = 0; i < _currentStep; i++) {
      final move = _solution!.moves[i];
      result = applyMove(result, move);
    }
    return result;
  }

  /// Generate a random scramble
  void generateScramble() {
    _cube = CubeModel.solved(3);

    // Apply 20 random moves
    final random = DateTime.now().millisecondsSinceEpoch;
    final faces = FacePosition.values;
    final directions = MoveDirection.values;

    FacePosition? lastFace;
    for (int i = 0; i < 20; i++) {
      FacePosition face;
      do {
        face = faces[(random + i * 7) % 6];
      } while (face == lastFace);

      final direction = directions[(random + i * 11) % 3];
      final move = Move(face, direction);
      _cube = applyMove(_cube, move);
      lastFace = face;
    }

    _validationResult = null;
    _solution = null;
    _solveError = null;
    _currentStep = 0;
    notifyListeners();
  }

  /// Save current cube state to persistent storage
  Future<bool> saveCubeState({String name = 'default'}) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final stateString = _cubeToString(_cube);
      await prefs.setString('saved_cube_$name', stateString);
      print('DEBUG: Saved cube state "$name": $stateString');
      return true;
    } catch (e) {
      print('DEBUG: Failed to save cube: $e');
      return false;
    }
  }

  /// Load cube state from persistent storage
  Future<bool> loadCubeState({String name = 'default'}) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final stateString = prefs.getString('saved_cube_$name');
      if (stateString == null) {
        print('DEBUG: No saved cube found with name "$name"');
        return false;
      }
      _cube = _stringToCube(stateString);

      // Fix centers to correct colors (in case old saves have wrong centers)
      _fixCenterColors();

      _validationResult = null;
      _solution = null;
      _solveError = null;
      _currentStep = 0;
      print('DEBUG: Loaded cube state "$name": $stateString');
      notifyListeners();
      return true;
    } catch (e) {
      print('DEBUG: Failed to load cube: $e');
      return false;
    }
  }

  /// Ensure all center stickers have the correct colors
  void _fixCenterColors() {
    if (_cube.size != 3) return;

    final center = _cube.size ~/ 2;
    for (final face in FacePosition.values) {
      final correctColor = face.solvedCenterColor;
      // Directly set the center (bypass the protection for internal use)
      _cube.setColor(face, center, center, correctColor);
    }
  }

  /// Get list of saved cube names
  Future<List<String>> getSavedCubeNames() async {
    final prefs = await SharedPreferences.getInstance();
    final keys = prefs.getKeys();
    return keys
        .where((k) => k.startsWith('saved_cube_'))
        .map((k) => k.replaceFirst('saved_cube_', ''))
        .toList();
  }

  /// Delete a saved cube state
  Future<bool> deleteSavedCube(String name) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove('saved_cube_$name');
      return true;
    } catch (e) {
      return false;
    }
  }

  /// Debug: Print facelet string for current cube
  void debugPrintFaceletString() {
    final solver = CuberSolver();
    final faceletString = solver.debugGetFaceletString(_cube);
    print('=== DEBUG FACELET STRING ===');
    print('Current cube facelet: $faceletString');
    print('Expected solved:      UUUUUUUUURRRRRRRRRFFFFFFFFFDDDDDDDDDLLLLLLLLLBBBBBBBBB');
    print('');
    // Print face by face
    print('U face: ${faceletString.substring(0, 9)}');
    print('R face: ${faceletString.substring(9, 18)}');
    print('F face: ${faceletString.substring(18, 27)}');
    print('D face: ${faceletString.substring(27, 36)}');
    print('L face: ${faceletString.substring(36, 45)}');
    print('B face: ${faceletString.substring(45, 54)}');
    print('============================');
  }

  /// Convert cube to string for storage (54 color indices)
  String _cubeToString(CubeModel cube) {
    final buffer = StringBuffer();
    for (final face in FacePosition.values) {
      for (int row = 0; row < 3; row++) {
        for (int col = 0; col < 3; col++) {
          buffer.write(cube.getColor(face, row, col).index);
        }
      }
    }
    return buffer.toString();
  }

  /// Convert string back to cube
  CubeModel _stringToCube(String s) {
    final cube = CubeModel.blank(3);
    int i = 0;
    for (final face in FacePosition.values) {
      for (int row = 0; row < 3; row++) {
        for (int col = 0; col < 3; col++) {
          final colorIndex = int.parse(s[i]);
          cube.setColor(face, row, col, CubeColor.values[colorIndex]);
          i++;
        }
      }
    }
    return cube;
  }
}
