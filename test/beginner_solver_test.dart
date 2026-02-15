import 'dart:math';
import 'package:flutter_test/flutter_test.dart';
import 'package:rubix_solver/domain/algorithms/all_solvers.dart';
import 'package:rubix_solver/domain/algorithms/kociemba_solver.dart';
import 'package:rubix_solver/domain/models/cube_model.dart';
import 'package:rubix_solver/domain/models/move.dart';
import 'package:rubix_solver/core/constants/cube_colors.dart';

void main() {
  test('Beginner solver solves 100 random scrambles', () async {
    final random = Random(42);
    final faces = FacePosition.values.where(
      (f) => f != FacePosition.up && f != FacePosition.down ||
             f == FacePosition.up || f == FacePosition.down
    ).toList(); // all faces
    final dirs = MoveDirection.values;

    int passed = 0;
    int failed = 0;

    for (int i = 0; i < 100; i++) {
      // Generate random scramble
      final cube = CubeModel.solved(3);
      final scrambleLen = 20;
      FacePosition? prevFace;
      for (int j = 0; j < scrambleLen; j++) {
        FacePosition face;
        do {
          face = FacePosition.values[random.nextInt(6)];
        } while (face == prevFace);
        final dir = dirs[random.nextInt(3)];
        applyMove(cube, Move(face, dir));
        prevFace = face;
      }

      // Solve with beginner method
      final result = await SolverFactory.solve(SolverType.beginner, cube);

      if (result.hasSolution) {
        // Verify by applying solution to the scrambled cube
        final verify = cube.copy();
        for (final move in result.solution!.moves) {
          applyMove(verify, move);
        }

        if (verify.isSolved) {
          passed++;
        } else {
          failed++;
          print('FAIL test $i: solution did not solve cube (${result.solution!.moves.length} moves)');
        }
      } else {
        failed++;
        print('FAIL test $i: ${result.error}');
      }
    }

    print('Results: $passed/100 passed, $failed failed');
    expect(failed, equals(0), reason: '$failed out of 100 scrambles failed');
  });
}
