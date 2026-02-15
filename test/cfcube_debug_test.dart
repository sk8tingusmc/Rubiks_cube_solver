import 'package:flutter_test/flutter_test.dart';
import 'package:rubix_solver/domain/models/cube_model.dart';
import 'package:rubix_solver/domain/models/cf_cube_model.dart';
import 'package:rubix_solver/domain/models/move.dart';
import 'package:rubix_solver/core/constants/cube_colors.dart';
import 'package:rubix_solver/domain/algorithms/cfop/cross_solver.dart';

void main() {
  test('CFCubeModel conversion debug', () {
    // Create a solved cube
    final cube = CubeModel.solved(3);
    print('Standard solved cube centers:');
    print('U: ${cube.getColor(FacePosition.up, 1, 1)}');
    print('D: ${cube.getColor(FacePosition.down, 1, 1)}');
    print('F: ${cube.getColor(FacePosition.front, 1, 1)}');
    print('B: ${cube.getColor(FacePosition.back, 1, 1)}');
    print('L: ${cube.getColor(FacePosition.left, 1, 1)}');
    print('R: ${cube.getColor(FacePosition.right, 1, 1)}');

    // Convert to CFOP
    final cfCube = CFCubeModel.fromStandard(cube);
    print('\nCFOP cube centers (should be: U=yellow, D=white, F=green, B=blue, L=red, R=orange):');
    print('U: ${cfCube.getColor(FacePosition.up, 1, 1)}');
    print('D: ${cfCube.getColor(FacePosition.down, 1, 1)}');
    print('F: ${cfCube.getColor(FacePosition.front, 1, 1)}');
    print('B: ${cfCube.getColor(FacePosition.back, 1, 1)}');
    print('L: ${cfCube.getColor(FacePosition.left, 1, 1)}');
    print('R: ${cfCube.getColor(FacePosition.right, 1, 1)}');

    // Check cross edges (should all be white and matching colors)
    print('\nCross edges on D face (should be white):');
    print('D(0,1): ${cfCube.getColor(FacePosition.down, 0, 1)}');
    print('D(1,2): ${cfCube.getColor(FacePosition.down, 1, 2)}');
    print('D(2,1): ${cfCube.getColor(FacePosition.down, 2, 1)}');
    print('D(1,0): ${cfCube.getColor(FacePosition.down, 1, 0)}');

    print('\nSide stickers adjacent to cross (F/R/B/L bottom row middle):');
    print('F(2,1): ${cfCube.getColor(FacePosition.front, 2, 1)} (should be green)');
    print('R(2,1): ${cfCube.getColor(FacePosition.right, 2, 1)} (should be orange)');
    print('B(2,1): ${cfCube.getColor(FacePosition.back, 2, 1)} (should be blue)');
    print('L(2,1): ${cfCube.getColor(FacePosition.left, 2, 1)} (should be red)');

    print('\nisSolved: ${cfCube.isSolved}');

    // Verify the conversion is correct
    expect(cfCube.getColor(FacePosition.up, 1, 1), CubeColor.yellow);
    expect(cfCube.getColor(FacePosition.down, 1, 1), CubeColor.white);
    expect(cfCube.getColor(FacePosition.front, 1, 1), CubeColor.green);
    expect(cfCube.getColor(FacePosition.back, 1, 1), CubeColor.blue);
    expect(cfCube.getColor(FacePosition.left, 1, 1), CubeColor.red);
    expect(cfCube.getColor(FacePosition.right, 1, 1), CubeColor.orange);

    // Cross edges should be white
    expect(cfCube.getColor(FacePosition.down, 0, 1), CubeColor.white);
    expect(cfCube.getColor(FacePosition.down, 1, 2), CubeColor.white);
    expect(cfCube.getColor(FacePosition.down, 2, 1), CubeColor.white);
    expect(cfCube.getColor(FacePosition.down, 1, 0), CubeColor.white);

    // Adjacent stickers should match their face colors
    expect(cfCube.getColor(FacePosition.front, 2, 1), CubeColor.green);
    expect(cfCube.getColor(FacePosition.right, 2, 1), CubeColor.orange);
    expect(cfCube.getColor(FacePosition.back, 2, 1), CubeColor.blue);
    expect(cfCube.getColor(FacePosition.left, 2, 1), CubeColor.red);
  });

  test('Cross solver on solved cube', () {
    final cube = CubeModel.solved(3);
    final cfCube = CFCubeModel.fromStandard(cube);

    final crossSolver = CrossSolver();
    final moves = crossSolver.solve(cfCube);

    print('Cross solver on solved cube: ${moves.length} moves');
    expect(moves.length, 0, reason: 'Solved cube cross should need 0 moves');
  });

  test('Cross solver with R U R\' U\' scramble', () {
    final cube = CubeModel.solved(3);

    // Use the same scramble method as CFOP test
    final scrambleMoves = parseMoveSequence("R U R' U'");
    _applyMovesToCube(cube, scrambleMoves);

    print('After "R U R\' U\'" scramble:');

    final cfCube = CFCubeModel.fromStandard(cube);

    print('CFOP D edges: ${cfCube.getColor(FacePosition.down, 0, 1)}, ${cfCube.getColor(FacePosition.down, 1, 2)}, ${cfCube.getColor(FacePosition.down, 2, 1)}, ${cfCube.getColor(FacePosition.down, 1, 0)}');
    print('CFOP Side edges: F(2,1)=${cfCube.getColor(FacePosition.front, 2, 1)}, R(2,1)=${cfCube.getColor(FacePosition.right, 2, 1)}, B(2,1)=${cfCube.getColor(FacePosition.back, 2, 1)}, L(2,1)=${cfCube.getColor(FacePosition.left, 2, 1)}');

    // Find where white-blue edge is
    print('\nSearching for white-blue edge:');
    _printAllEdges(cfCube);

    final crossSolver = CrossSolver();
    final moves = crossSolver.solve(cfCube);

    print('Cross solver result: ${moves.length} moves');
    if (moves.length < 20) {
      print('Moves: ${moves.map((m) => m.notation).join(" ")}');
    }

    print('\nAfter cross solve:');
    print('D edges: ${cfCube.getColor(FacePosition.down, 0, 1)}, ${cfCube.getColor(FacePosition.down, 1, 2)}, ${cfCube.getColor(FacePosition.down, 2, 1)}, ${cfCube.getColor(FacePosition.down, 1, 0)}');
    print('Side edges: F(2,1)=${cfCube.getColor(FacePosition.front, 2, 1)}, R(2,1)=${cfCube.getColor(FacePosition.right, 2, 1)}, B(2,1)=${cfCube.getColor(FacePosition.back, 2, 1)}, L(2,1)=${cfCube.getColor(FacePosition.left, 2, 1)}');

    // Should be reasonable number of moves
    expect(moves.length, lessThan(15), reason: 'Cross should take < 15 moves');
  });

  test('Cross solver on simple scramble', () {
    final cube = CubeModel.solved(3);

    // Apply R move to standard cube
    final faceColors = cube.getFace(FacePosition.right);
    final rotated = _rotateMatrix(faceColors, MoveDirection.clockwise);
    cube.setFace(FacePosition.right, rotated);
    _rotateAdjacent(cube, FacePosition.right, MoveDirection.clockwise);

    print('After R move on standard cube:');
    print('U(2,2): ${cube.getColor(FacePosition.up, 2, 2)}');
    print('F(0,2): ${cube.getColor(FacePosition.front, 0, 2)}');

    final cfCube = CFCubeModel.fromStandard(cube);

    print('\nCFOP cube after conversion:');
    print('D edges: ${cfCube.getColor(FacePosition.down, 0, 1)}, ${cfCube.getColor(FacePosition.down, 1, 2)}, ${cfCube.getColor(FacePosition.down, 2, 1)}, ${cfCube.getColor(FacePosition.down, 1, 0)}');

    final crossSolver = CrossSolver();
    final moves = crossSolver.solve(cfCube);

    print('Cross solver result: ${moves.length} moves');
    print('Moves: ${moves.map((m) => m.notation).join(" ")}');

    // After solving, check if cross is done
    print('\nAfter cross solve:');
    print('D edges: ${cfCube.getColor(FacePosition.down, 0, 1)}, ${cfCube.getColor(FacePosition.down, 1, 2)}, ${cfCube.getColor(FacePosition.down, 2, 1)}, ${cfCube.getColor(FacePosition.down, 1, 0)}');
    print('Side edges: F(2,1)=${cfCube.getColor(FacePosition.front, 2, 1)}, R(2,1)=${cfCube.getColor(FacePosition.right, 2, 1)}, B(2,1)=${cfCube.getColor(FacePosition.back, 2, 1)}, L(2,1)=${cfCube.getColor(FacePosition.left, 2, 1)}');

    // Cross should be solved
    expect(cfCube.getColor(FacePosition.down, 0, 1), CubeColor.white);
    expect(cfCube.getColor(FacePosition.down, 1, 2), CubeColor.white);
    expect(cfCube.getColor(FacePosition.down, 2, 1), CubeColor.white);
    expect(cfCube.getColor(FacePosition.down, 1, 0), CubeColor.white);
  });
}

List<List<CubeColor>> _rotateMatrix(List<List<CubeColor>> matrix, MoveDirection direction) {
  final n = matrix.length;
  final result = List.generate(n, (i) => List<CubeColor>.filled(n, CubeColor.white));
  switch (direction) {
    case MoveDirection.clockwise:
      for (int i = 0; i < n; i++) {
        for (int j = 0; j < n; j++) {
          result[j][n - 1 - i] = matrix[i][j];
        }
      }
    case MoveDirection.counterClockwise:
      for (int i = 0; i < n; i++) {
        for (int j = 0; j < n; j++) {
          result[n - 1 - j][i] = matrix[i][j];
        }
      }
    case MoveDirection.double:
      for (int i = 0; i < n; i++) {
        for (int j = 0; j < n; j++) {
          result[n - 1 - i][n - 1 - j] = matrix[i][j];
        }
      }
  }
  return result;
}

void _rotateAdjacent(CubeModel c, FacePosition face, MoveDirection direction) {
  final adj = _getAdjacentList(face);
  final rotations = switch (direction) {
    MoveDirection.clockwise => 3,
    MoveDirection.counterClockwise => 1,
    MoveDirection.double => 2,
  };
  for (int r = 0; r < rotations; r++) {
    final temp = <CubeColor>[];
    for (final pos in adj[0]) {
      temp.add(c.getColor(pos.$1, pos.$2, pos.$3));
    }
    for (int i = 0; i < 3; i++) {
      for (int j = 0; j < 3; j++) {
        final source = adj[i + 1][j];
        final destination = adj[i][j];
        c.setColor(destination.$1, destination.$2, destination.$3, c.getColor(source.$1, source.$2, source.$3));
      }
    }
    for (int j = 0; j < 3; j++) {
      final dest = adj[3][j];
      c.setColor(dest.$1, dest.$2, dest.$3, temp[j]);
    }
  }
}

List<List<(FacePosition, int, int)>> _getAdjacentList(FacePosition face) {
  return switch (face) {
    FacePosition.up => [
      [(FacePosition.back, 0, 2), (FacePosition.back, 0, 1), (FacePosition.back, 0, 0)],
      [(FacePosition.right, 0, 2), (FacePosition.right, 0, 1), (FacePosition.right, 0, 0)],
      [(FacePosition.front, 0, 2), (FacePosition.front, 0, 1), (FacePosition.front, 0, 0)],
      [(FacePosition.left, 0, 2), (FacePosition.left, 0, 1), (FacePosition.left, 0, 0)],
    ],
    FacePosition.right => [
      [(FacePosition.up, 2, 2), (FacePosition.up, 1, 2), (FacePosition.up, 0, 2)],
      [(FacePosition.back, 0, 0), (FacePosition.back, 1, 0), (FacePosition.back, 2, 0)],
      [(FacePosition.down, 2, 2), (FacePosition.down, 1, 2), (FacePosition.down, 0, 2)],
      [(FacePosition.front, 2, 2), (FacePosition.front, 1, 2), (FacePosition.front, 0, 2)],
    ],
    FacePosition.front => [
      [(FacePosition.up, 2, 0), (FacePosition.up, 2, 1), (FacePosition.up, 2, 2)],
      [(FacePosition.right, 0, 0), (FacePosition.right, 1, 0), (FacePosition.right, 2, 0)],
      [(FacePosition.down, 0, 2), (FacePosition.down, 0, 1), (FacePosition.down, 0, 0)],
      [(FacePosition.left, 2, 2), (FacePosition.left, 1, 2), (FacePosition.left, 0, 2)],
    ],
    FacePosition.left => [
      [(FacePosition.up, 0, 0), (FacePosition.up, 1, 0), (FacePosition.up, 2, 0)],
      [(FacePosition.front, 0, 0), (FacePosition.front, 1, 0), (FacePosition.front, 2, 0)],
      [(FacePosition.down, 0, 0), (FacePosition.down, 1, 0), (FacePosition.down, 2, 0)],
      [(FacePosition.back, 2, 2), (FacePosition.back, 1, 2), (FacePosition.back, 0, 2)],
    ],
    FacePosition.back => [
      [(FacePosition.up, 0, 2), (FacePosition.up, 0, 1), (FacePosition.up, 0, 0)],
      [(FacePosition.left, 0, 0), (FacePosition.left, 1, 0), (FacePosition.left, 2, 0)],
      [(FacePosition.down, 2, 0), (FacePosition.down, 2, 1), (FacePosition.down, 2, 2)],
      [(FacePosition.right, 2, 2), (FacePosition.right, 1, 2), (FacePosition.right, 0, 2)],
    ],
    FacePosition.down => [
      [(FacePosition.front, 2, 0), (FacePosition.front, 2, 1), (FacePosition.front, 2, 2)],
      [(FacePosition.right, 2, 0), (FacePosition.right, 2, 1), (FacePosition.right, 2, 2)],
      [(FacePosition.back, 2, 0), (FacePosition.back, 2, 1), (FacePosition.back, 2, 2)],
      [(FacePosition.left, 2, 0), (FacePosition.left, 2, 1), (FacePosition.left, 2, 2)],
    ],
  };
}

List<Move> parseMoveSequence(String sequence) {
  return sequence.split(' ').where((s) => s.isNotEmpty).map((s) => Move.fromNotation(s)).toList();
}

void _applyMovesToCube(CubeModel cube, List<Move> moves) {
  for (final move in moves) {
    final faceColors = cube.getFace(move.face);
    final rotated = _rotateMatrix(faceColors, move.direction);
    cube.setFace(move.face, rotated);
    _rotateAdjacent(cube, move.face, move.direction);
  }
}

void _printAllEdges(CFCubeModel cube) {
  final edges = [
    // U layer
    ('UB', FacePosition.up, 0, 1, FacePosition.back, 0, 1),
    ('UR', FacePosition.up, 1, 2, FacePosition.right, 0, 1),
    ('UF', FacePosition.up, 2, 1, FacePosition.front, 0, 1),
    ('UL', FacePosition.up, 1, 0, FacePosition.left, 0, 1),
    // D layer
    ('DF', FacePosition.down, 0, 1, FacePosition.front, 2, 1),
    ('DR', FacePosition.down, 1, 2, FacePosition.right, 2, 1),
    ('DB', FacePosition.down, 2, 1, FacePosition.back, 2, 1),
    ('DL', FacePosition.down, 1, 0, FacePosition.left, 2, 1),
    // Middle layer
    ('FL', FacePosition.front, 1, 0, FacePosition.left, 1, 2),
    ('FR', FacePosition.front, 1, 2, FacePosition.right, 1, 0),
    ('BR', FacePosition.back, 1, 0, FacePosition.right, 1, 2),
    ('BL', FacePosition.back, 1, 2, FacePosition.left, 1, 0),
  ];

  for (final e in edges) {
    final c1 = cube.getColor(e.$2, e.$3, e.$4);
    final c2 = cube.getColor(e.$5, e.$6, e.$7);
    if (c1 == CubeColor.white || c1 == CubeColor.blue || c2 == CubeColor.white || c2 == CubeColor.blue) {
      print('${e.$1}: $c1-$c2');
    }
  }
}
