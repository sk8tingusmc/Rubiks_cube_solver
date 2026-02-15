import '../models/cube_model.dart';
import '../models/move.dart';
import '../models/solution.dart';
import 'beginner_solver.dart';

/// Optimized Beginner Method solver.
///
/// Currently uses the Beginner solver's approach and applies additional
/// solution simplification (cancelling/combining adjacent face turns).
class BeginnerOptimizedSolver {
  String get name => 'Beginner Optimized';

  Future<SolveResult> solve(CubeModel cube) async {
    final result = await BeginnerSolver().solve(cube);
    if (!result.hasSolution) return result;

    final solution = result.solution!;
    final simplified = _simplify(solution.moves);

    return SolveResult.success(
      Solution(
        moves: simplified,
        algorithm: name,
        computeTime: solution.computeTime,
      ),
    );
  }

  List<Move> _simplify(List<Move> moves) {
    if (moves.isEmpty) return moves;

    final simplified = <Move>[];
    for (final move in moves) {
      if (simplified.isEmpty) {
        simplified.add(move);
        continue;
      }

      final last = simplified.last;
      if (last.face == move.face) {
        final combined = _combineMoves(last, move);
        simplified.removeLast();
        if (combined != null) simplified.add(combined);
      } else {
        simplified.add(move);
      }
    }

    if (simplified.length < moves.length) {
      return _simplify(simplified);
    }

    return simplified;
  }

  Move? _combineMoves(Move m1, Move m2) {
    final total =
        (_directionValue(m1.direction) + _directionValue(m2.direction)) % 4;
    if (total == 0) return null;
    if (total == 1) return Move(m1.face, MoveDirection.clockwise);
    if (total == 2) return Move(m1.face, MoveDirection.double);
    return Move(m1.face, MoveDirection.counterClockwise);
  }

  int _directionValue(MoveDirection d) => switch (d) {
        MoveDirection.clockwise => 1,
        MoveDirection.double => 2,
        MoveDirection.counterClockwise => 3,
      };
}

