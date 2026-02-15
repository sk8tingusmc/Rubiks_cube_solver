import '../models/cube_model.dart';
import '../models/solution.dart';

/// Abstract interface for cube solvers
abstract class CubeSolver {
  /// Name of the solving algorithm
  String get name;

  /// Supported cube sizes
  List<int> get supportedSizes;

  /// Solve the given cube state
  /// Returns a SolveResult with either a solution or error
  Future<SolveResult> solve(CubeModel cube);

  /// Check if this solver supports the given cube size
  bool supports(int size);
}
