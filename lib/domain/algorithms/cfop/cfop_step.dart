import '../../models/move.dart';
import '../../models/cf_cube_model.dart';

/// Interface for a single step of the CFOP method (Cross, F2L, OLL, PLL)
abstract class CfopStep {
  /// The name of this step
  String get name;

  /// Solve this specific step
  /// Returns a list of moves to complete the step
  /// Modifies the passed [cube] model in place as it calculates
  List<Move> solve(CFCubeModel cube);
}
