import 'move.dart';

/// Represents a complete solution to a Rubik's cube
class Solution {
  /// The sequence of moves to solve the cube
  final List<Move> moves;

  /// Name of the algorithm used
  final String algorithm;

  /// Time taken to compute the solution
  final Duration computeTime;

  const Solution({
    required this.moves,
    required this.algorithm,
    required this.computeTime,
  });

  /// Number of moves in the solution
  int get moveCount => moves.length;

  /// Get the solution as notation string
  String get notation => movesToNotation(moves);

  /// Estimated time to execute manually (assuming 1 second per move)
  Duration get estimatedExecutionTime => Duration(seconds: moveCount);

  /// Check if this is an optimal solution (20 moves or less for 3x3)
  bool get isOptimal => moveCount <= 20;

  /// Get a subset of moves for preview
  List<Move> preview(int count) {
    if (count >= moves.length) return moves;
    return moves.sublist(0, count);
  }

  /// Get move at specific step (0-indexed)
  Move? getMoveAt(int step) {
    if (step < 0 || step >= moves.length) return null;
    return moves[step];
  }

  /// Get inverse solution (to scramble back)
  Solution get inverse {
    final inverseMoves = moves.reversed.map((m) => m.inverse).toList();
    return Solution(
      moves: inverseMoves,
      algorithm: '$algorithm (inverse)',
      computeTime: Duration.zero,
    );
  }

  /// Split solution into phases (for display)
  /// Returns list of (phaseName, moves) pairs
  List<SolutionPhase> get phases {
    // For now, return single phase
    // Could be enhanced to show cross, F2L, OLL, PLL for CFOP
    return [
      SolutionPhase(name: 'Solution', moves: moves),
    ];
  }

  @override
  String toString() => 'Solution(${moves.length} moves: $notation)';
}

/// A phase within a solution (e.g., cross, F2L, OLL, PLL)
class SolutionPhase {
  final String name;
  final List<Move> moves;

  const SolutionPhase({
    required this.name,
    required this.moves,
  });

  int get moveCount => moves.length;
  String get notation => movesToNotation(moves);
}

/// Result of attempting to solve a cube
class SolveResult {
  final Solution? solution;
  final String? error;
  final bool isValid;

  const SolveResult.success(this.solution)
      : error = null,
        isValid = true;

  const SolveResult.failure(this.error)
      : solution = null,
        isValid = false;

  const SolveResult.invalidCube(this.error)
      : solution = null,
        isValid = false;

  bool get hasSolution => solution != null;
}
