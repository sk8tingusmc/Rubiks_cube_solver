import 'dart:collection';
import 'dart:typed_data';

import '../../core/constants/cube_colors.dart';
import '../models/cube_model.dart';
import '../models/move.dart';
import '../models/solution.dart';

/// Pure CFOP (Fridrich) solver.
///
/// This implementation is completely independent from kociemba and beginner
/// solvers. It uses a staged pipeline:
/// 1) Cross (exact BFS on cross-edge coordinate)
/// 2) F2L (pair-by-pair constrained IDA*)
/// 3) OLL (macro BFS)
/// 4) PLL (macro BFS)
class CfopSolver {
  String get name => 'CFOP (Fridrich)';

  Future<SolveResult> solve(CubeModel cube) async {
    if (cube.size != 3) {
      return const SolveResult.failure('CFOP solver only supports 3x3 cubes');
    }

    if (cube.isSolved) {
      return SolveResult.success(
        Solution(moves: const [], algorithm: name, computeTime: Duration.zero),
      );
    }

    final sw = Stopwatch()..start();
    try {
      final internalMoves = _PureCfopEngine.solve(cube.copy());
      final uiMoves = internalMoves
          .map(_PureCfopEngine.toStandardMove)
          .toList(growable: false);

      // Replay verification on a copy in standard orientation.
      final verifyCube = cube.copy();
      _Replay.applyMoves(verifyCube, uiMoves);
      if (!verifyCube.isSolved) {
        sw.stop();
        return const SolveResult.failure(
          'CFOP verification failed: generated solution did not solve cube.',
        );
      }

      sw.stop();
      return SolveResult.success(
        Solution(moves: uiMoves, algorithm: name, computeTime: sw.elapsed),
      );
    } catch (e) {
      sw.stop();
      return SolveResult.failure('CFOP error: $e');
    }
  }
}

class _F2LSlot {
  final String name;
  final List<int> corner;
  final List<int> edge;

  const _F2LSlot(this.name, this.corner, this.edge);
}

class _PureCfopEngine {
  // Internal face order matches Kociemba indexing: U R F D L B
  static const int U = 0;
  static const int R = 1;
  static const int F = 2;
  static const int D = 3;
  static const int L = 4;
  static const int B = 5;

  static const List<String> _allMoves = [
    'U',
    "U'",
    'U2',
    'R',
    "R'",
    'R2',
    'F',
    "F'",
    'F2',
    'D',
    "D'",
    'D2',
    'L',
    "L'",
    'L2',
    'B',
    "B'",
    'B2',
  ];

  static final List<String> _movesNoD = _allMoves
      .where((m) => m[0] != 'D')
      .toList(growable: false);

  static const Map<String, String> _oppositeFace = {
    'U': 'D',
    'D': 'U',
    'L': 'R',
    'R': 'L',
    'F': 'B',
    'B': 'F',
  };

  // Cross target specs: (sideFace, dPos, sidePos)
  static const List<(int, int, int)> _crossSpecs = [
    (F, 1, 7),
    (R, 5, 7),
    (B, 7, 7),
    (L, 3, 7),
  ];

  static const List<_F2LSlot> _f2lSlots = [
    _F2LSlot('FR', [29, 26, 15], [23, 12]),
    _F2LSlot('RB', [35, 17, 51], [14, 48]),
    _F2LSlot('BL', [33, 53, 42], [50, 39]),
    _F2LSlot('LF', [27, 44, 24], [41, 21]),
  ];

  // Edge indices in Kociemba indexing.
  static const List<(int, int)> _edges = [
    (5, 10), // UR
    (7, 19), // UF
    (3, 37), // UL
    (1, 46), // UB
    (32, 16), // DR
    (28, 25), // DF
    (30, 43), // DL
    (34, 52), // DB
    (23, 12), // FR
    (21, 41), // FL
    (50, 39), // BL
    (48, 14), // BR
  ];

  static const List<int> _crossTargetCoord = [
    28,
    25, // DF
    32,
    16, // DR
    34,
    52, // DB
    30,
    43, // DL
  ];

  static const Map<String, String> _ollMacrosRaw = {
    'U': 'U',
    'U2': 'U2',
    "U'": "U'",
    'EO': "F R U R' U' F'",
    'S': "R U R' U R U2 R'",
    'AS': "R U2 R' U' R U' R'",
  };

  static const Map<String, String> _pllMacrosRaw = {
    'U': 'U',
    'U2': 'U2',
    "U'": "U'",
    'Ua': "R U' R U R U R U' R' U' R2",
    'Ub': "R2 U R U R' U' R' U' R' U R'",
    'T': "R U R' U' R' F R2 U' R' U' R U R' F'",
    'Jb': "R U R' F' R U R' U' R' F R2 U' R'",
  };

  static final Map<String, List<String>> _ollMacros = _tokenizeMacros(
    _ollMacrosRaw,
  );
  static final Map<String, List<String>> _pllMacros = _tokenizeMacros(
    _pllMacrosRaw,
  );

  static final Map<String, List<int>> _movePerms = _buildMovePerms();
  static final Map<String, List<int>> _invIndex = _buildInverseIndex();

  static List<String> solve(CubeModel cube) {
    var state = _toInternalStateZ2(cube);
    final centers = _centers(state);

    final crossMoves = _solveCross(state, centers);
    for (final m in crossMoves) {
      state = _apply(state, m);
    }
    if (!_isCrossSolved(state, centers)) {
      throw StateError('Cross stage failed validation.');
    }

    final f2lResult = _solveF2L(state, centers);
    final f2lMoves = f2lResult.moves;
    state = f2lResult.state;
    if (!_isF2LSolved(state, centers)) {
      throw StateError('F2L stage failed validation.');
    }

    final ollMacroPath = _bfsMacros(
      start: state,
      centers: centers,
      macros: _ollMacros,
      goal: _isOLLSolved,
      maxDepth: 8,
      requireF2L: true,
      requireOLL: false,
    );
    if (ollMacroPath == null) {
      throw StateError('OLL stage search failed.');
    }
    final ollMoves = _expandMacros(ollMacroPath, _ollMacros);
    for (final m in ollMoves) {
      state = _apply(state, m);
    }
    if (!(_isF2LSolved(state, centers) && _isOLLSolved(state, centers))) {
      throw StateError('OLL stage failed validation.');
    }

    final pllMacroPath = _bfsMacros(
      start: state,
      centers: centers,
      macros: _pllMacros,
      goal: _isSolved,
      maxDepth: 8,
      requireF2L: true,
      requireOLL: true,
    );
    if (pllMacroPath == null) {
      throw StateError('PLL stage search failed.');
    }
    final pllMoves = _expandMacros(pllMacroPath, _pllMacros);
    for (final m in pllMoves) {
      state = _apply(state, m);
    }
    if (!_isSolved(state, centers)) {
      throw StateError('PLL stage failed validation.');
    }

    return [...crossMoves, ...f2lMoves, ...ollMoves, ...pllMoves];
  }

  /// Convert an internal CFOP move (on z2-rotated cube) to app-standard move.
  static Move toStandardMove(String internalToken) {
    final faceChar = internalToken[0];
    final mappedFace = switch (faceChar) {
      'U' => FacePosition.down,
      'D' => FacePosition.up,
      'F' => FacePosition.front,
      'B' => FacePosition.back,
      'L' => FacePosition.right,
      'R' => FacePosition.left,
      _ => throw ArgumentError('Unknown face token: $internalToken'),
    };

    final dir = internalToken.endsWith('2')
        ? MoveDirection.double
        : internalToken.endsWith("'")
        ? MoveDirection.counterClockwise
        : MoveDirection.clockwise;

    return Move(mappedFace, dir);
  }

  static Uint8List _toInternalStateZ2(CubeModel std) {
    // We solve in z2 orientation (yellow-up / white-down) while keeping front.
    final s = Uint8List(54);

    int colorToValue(CubeColor c) {
      return switch (c) {
        CubeColor.white => 0,
        CubeColor.red => 1,
        CubeColor.green => 2,
        CubeColor.yellow => 3,
        CubeColor.orange => 4,
        CubeColor.blue => 5,
      };
    }

    int idx(int face, int row, int col) => face * 9 + row * 3 + col;

    void setSticker(int face, int row, int col, CubeColor color) {
      s[idx(face, row, col)] = colorToValue(color);
    }

    for (int row = 0; row < 3; row++) {
      for (int col = 0; col < 3; col++) {
        final nr = 2 - row;
        final nc = 2 - col;

        // new U <- old D (rotated 180)
        setSticker(U, nr, nc, std.getColor(FacePosition.down, row, col));
        // new R <- old L (rotated 180)
        setSticker(R, nr, nc, std.getColor(FacePosition.left, row, col));
        // new F <- old F (rotated 180)
        setSticker(F, nr, nc, std.getColor(FacePosition.front, row, col));
        // new D <- old U (rotated 180)
        setSticker(D, nr, nc, std.getColor(FacePosition.up, row, col));
        // new L <- old R (rotated 180)
        setSticker(L, nr, nc, std.getColor(FacePosition.right, row, col));
        // new B <- old B (rotated 180)
        setSticker(B, nr, nc, std.getColor(FacePosition.back, row, col));
      }
    }

    return s;
  }

  static List<int> _centers(Uint8List state) {
    return List<int>.generate(6, (f) => state[f * 9 + 4], growable: false);
  }

  static bool _isCrossSolved(Uint8List state, List<int> centers) {
    for (final spec in _crossSpecs) {
      final face = spec.$1;
      final dPos = spec.$2;
      final sidePos = spec.$3;
      if (state[_idx(D, dPos)] != centers[D]) return false;
      if (state[_idx(face, sidePos)] != centers[face]) return false;
    }
    return true;
  }

  static bool _slotSolved(Uint8List state, _F2LSlot slot, List<int> centers) {
    for (final i in slot.corner) {
      if (state[i] != centers[i ~/ 9]) return false;
    }
    for (final i in slot.edge) {
      if (state[i] != centers[i ~/ 9]) return false;
    }
    return true;
  }

  static bool _isF2LSolved(Uint8List state, List<int> centers) {
    if (!_isCrossSolved(state, centers)) return false;
    return _f2lSlots.every((slot) => _slotSolved(state, slot, centers));
  }

  static bool _isOLLSolved(Uint8List state, List<int> centers) {
    final uColor = centers[U];
    for (int p = 0; p < 9; p++) {
      if (state[_idx(U, p)] != uColor) return false;
    }
    return true;
  }

  static bool _isSolved(Uint8List state, List<int> centers) {
    for (int face = 0; face < 6; face++) {
      final c = centers[face];
      final base = face * 9;
      for (int i = 0; i < 9; i++) {
        if (state[base + i] != c) return false;
      }
    }
    return true;
  }

  static int _idx(int face, int pos) => face * 9 + pos;

  static Uint8List _apply(Uint8List state, String move) {
    final perm = _movePerms[move]!;
    final out = Uint8List(54);
    for (int i = 0; i < 54; i++) {
      out[i] = state[perm[i]];
    }
    return out;
  }

  static Uint8List _applyMany(Uint8List state, List<String> moves) {
    var cur = state;
    for (final m in moves) {
      cur = _apply(cur, m);
    }
    return cur;
  }

  static List<int> _crossCoord(Uint8List state, List<int> centers) {
    final out = <int>[];
    final dCol = centers[D];
    for (final spec in _crossSpecs) {
      final sideCol = centers[spec.$1];
      bool found = false;
      for (final e in _edges) {
        final a = e.$1;
        final b = e.$2;
        final ca = state[a];
        final cb = state[b];
        if (ca == dCol && cb == sideCol) {
          out.add(a);
          out.add(b);
          found = true;
          break;
        }
        if (ca == sideCol && cb == dCol) {
          out.add(b);
          out.add(a);
          found = true;
          break;
        }
      }
      if (!found) {
        throw StateError('Cross edge not found in coordinate extraction.');
      }
    }
    return out;
  }

  static List<int> _applyCrossCoord(List<int> coord, String move) {
    final inv = _invIndex[move]!;
    return coord.map((i) => inv[i]).toList(growable: false);
  }

  static String _stateKey(Uint8List s) => String.fromCharCodes(s);
  static String _coordKey(List<int> c) => c.join(',');

  static List<String> _solveCross(Uint8List state, List<int> centers) {
    final start = _crossCoord(state, centers);
    final startKey = _coordKey(start);
    final targetKey = _coordKey(_crossTargetCoord);
    if (startKey == targetKey) return const [];

    final queue = ListQueue<List<int>>()..add(start);
    final prev = <String, ({String? parent, String? move})>{
      startKey: (parent: null, move: null),
    };

    while (queue.isNotEmpty) {
      final cur = queue.removeFirst();
      final curKey = _coordKey(cur);
      for (final move in _allMoves) {
        final nxt = _applyCrossCoord(cur, move);
        final nxtKey = _coordKey(nxt);
        if (prev.containsKey(nxtKey)) continue;

        prev[nxtKey] = (parent: curKey, move: move);
        if (nxtKey == targetKey) {
          final path = <String>[];
          var node = nxtKey;
          while (true) {
            final p = prev[node]!;
            if (p.parent == null) break;
            path.add(p.move!);
            node = p.parent!;
          }
          return path.reversed.toList(growable: false);
        }
        queue.add(nxt);
      }
    }

    throw StateError('Cross BFS failed.');
  }

  static int _f2lHeuristic(
    Uint8List state,
    List<int> centers,
    _F2LSlot targetSlot,
    List<_F2LSlot> preservedSlots,
  ) {
    int bad = 0;
    for (final spec in _crossSpecs) {
      if (state[_idx(D, spec.$2)] != centers[D]) bad++;
      if (state[_idx(spec.$1, spec.$3)] != centers[spec.$1]) bad++;
    }

    for (final slot in [...preservedSlots, targetSlot]) {
      for (final i in slot.corner) {
        if (state[i] != centers[i ~/ 9]) bad++;
      }
      for (final i in slot.edge) {
        if (state[i] != centers[i ~/ 9]) bad++;
      }
    }

    return (bad + 7) ~/ 8;
  }

  static List<String>? _solveF2LPair(
    Uint8List start,
    List<int> centers,
    _F2LSlot targetSlot,
    List<_F2LSlot> preservedSlots, {
    int maxDepth = 13,
  }) {
    final path = <String>[];
    final seen = <String>{};

    bool isGoal(Uint8List state) {
      if (!_isCrossSolved(state, centers)) return false;
      if (!_slotSolved(state, targetSlot, centers)) return false;
      for (final slot in preservedSlots) {
        if (!_slotSolved(state, slot, centers)) return false;
      }
      return true;
    }

    int dfs(Uint8List state, int depth, int bound, String? lastFace) {
      final h = _f2lHeuristic(state, centers, targetSlot, preservedSlots);
      final f = depth + h;
      if (f > bound) return f;
      if (isGoal(state)) return -1; // found

      final rem = bound - depth;
      final memoKey = '${_stateKey(state)}|${lastFace ?? "_"}|$rem';
      if (seen.contains(memoKey)) return 1 << 30;
      seen.add(memoKey);

      var minNext = 1 << 30;
      for (final move in _movesNoD) {
        final face = move[0];
        if (face == lastFace) continue;

        if (lastFace != null &&
            face == _oppositeFace[lastFace] &&
            face.compareTo(lastFace) < 0) {
          continue;
        }

        final nxt = _apply(state, move);
        path.add(move);
        final res = dfs(nxt, depth + 1, bound, face);
        if (res == -1) return -1;
        if (res < minNext) minNext = res;
        path.removeLast();
      }
      return minNext;
    }

    var bound = _f2lHeuristic(start, centers, targetSlot, preservedSlots);
    while (bound <= maxDepth) {
      seen.clear();
      final res = dfs(start, 0, bound, null);
      if (res == -1) {
        return List<String>.from(path, growable: false);
      }
      if (res == (1 << 30)) {
        bound += 1;
      } else {
        bound = res;
      }
    }
    return null;
  }

  static ({List<String> moves, Uint8List state}) _solveF2L(
    Uint8List state,
    List<int> centers,
  ) {
    var cur = state;
    final allMoves = <String>[];
    final solvedSlots = <_F2LSlot>[];

    for (final slot in _f2lSlots) {
      final pairMoves = _solveF2LPair(cur, centers, slot, solvedSlots);
      if (pairMoves == null) {
        throw StateError('F2L pair solve failed for slot ${slot.name}.');
      }

      for (final m in pairMoves) {
        cur = _apply(cur, m);
      }

      if (!_slotSolved(cur, slot, centers)) {
        throw StateError('F2L slot validation failed for ${slot.name}.');
      }
      for (final prevSlot in solvedSlots) {
        if (!_slotSolved(cur, prevSlot, centers)) {
          throw StateError('F2L preserved slot broke: ${prevSlot.name}.');
        }
      }

      allMoves.addAll(pairMoves);
      solvedSlots.add(slot);
    }

    return (moves: allMoves, state: cur);
  }

  static List<String>? _bfsMacros({
    required Uint8List start,
    required List<int> centers,
    required Map<String, List<String>> macros,
    required bool Function(Uint8List, List<int>) goal,
    required int maxDepth,
    required bool requireF2L,
    required bool requireOLL,
  }) {
    if (goal(start, centers)) return const [];

    final queue = ListQueue<({Uint8List state, List<String> path})>()
      ..add((state: start, path: const []));
    final seen = <String>{_stateKey(start)};

    while (queue.isNotEmpty) {
      final node = queue.removeFirst();
      final state = node.state;
      final path = node.path;

      if (path.length >= maxDepth) continue;

      for (final entry in macros.entries) {
        final macroName = entry.key;
        final macroMoves = entry.value;
        final nxt = _applyMany(state, macroMoves);
        final nxtKey = _stateKey(nxt);
        if (seen.contains(nxtKey)) continue;

        if (requireF2L && !_isF2LSolved(nxt, centers)) continue;
        if (requireOLL && !_isOLLSolved(nxt, centers)) continue;

        final nxtPath = [...path, macroName];
        if (goal(nxt, centers)) {
          return nxtPath;
        }

        seen.add(nxtKey);
        queue.add((state: nxt, path: nxtPath));
      }
    }

    return null;
  }

  static List<String> _expandMacros(
    List<String> path,
    Map<String, List<String>> macros,
  ) {
    final out = <String>[];
    for (final name in path) {
      out.addAll(macros[name]!);
    }
    return out;
  }

  static Map<String, List<String>> _tokenizeMacros(Map<String, String> raw) {
    final out = <String, List<String>>{};
    for (final e in raw.entries) {
      out[e.key] = e.value.split(' ').where((s) => s.isNotEmpty).toList();
    }
    return out;
  }

  static Map<String, List<int>> _buildMovePerms() {
    List<int> identity() => List<int>.generate(54, (i) => i, growable: false);

    List<int> fromEntries(List<(int, int)> entries) {
      final p = identity();
      for (final e in entries) {
        p[e.$1] = e.$2;
      }
      return p;
    }

    List<int> invert(List<int> perm) {
      final inv = List<int>.filled(54, 0);
      for (int i = 0; i < 54; i++) {
        inv[perm[i]] = i;
      }
      return inv;
    }

    List<int> compose(List<int> p1, List<int> p2) {
      final out = List<int>.filled(54, 0);
      for (int i = 0; i < 54; i++) {
        out[i] = p1[p2[i]];
      }
      return out;
    }

    final base = <String, List<int>>{
      'U': fromEntries([
        (0, 6),
        (1, 3),
        (2, 0),
        (3, 7),
        (5, 1),
        (6, 8),
        (7, 5),
        (8, 2),
        (9, 45),
        (10, 46),
        (11, 47),
        (18, 9),
        (19, 10),
        (20, 11),
        (36, 18),
        (37, 19),
        (38, 20),
        (45, 36),
        (46, 37),
        (47, 38),
      ]),
      'R': fromEntries([
        (2, 20),
        (5, 23),
        (8, 26),
        (9, 15),
        (10, 12),
        (11, 9),
        (12, 16),
        (14, 10),
        (15, 17),
        (16, 14),
        (17, 11),
        (20, 29),
        (23, 32),
        (26, 35),
        (29, 51),
        (32, 48),
        (35, 45),
        (45, 8),
        (48, 5),
        (51, 2),
      ]),
      'F': fromEntries([
        (6, 44),
        (7, 41),
        (8, 38),
        (9, 6),
        (12, 7),
        (15, 8),
        (18, 24),
        (19, 21),
        (20, 18),
        (21, 25),
        (23, 19),
        (24, 26),
        (25, 23),
        (26, 20),
        (27, 15),
        (28, 12),
        (29, 9),
        (38, 27),
        (41, 28),
        (44, 29),
      ]),
      'D': fromEntries([
        (15, 24),
        (16, 25),
        (17, 26),
        (24, 42),
        (25, 43),
        (26, 44),
        (27, 33),
        (28, 30),
        (29, 27),
        (30, 34),
        (32, 28),
        (33, 35),
        (34, 32),
        (35, 29),
        (42, 51),
        (43, 52),
        (44, 53),
        (51, 15),
        (52, 16),
        (53, 17),
      ]),
      'L': fromEntries([
        (0, 53),
        (3, 50),
        (6, 47),
        (18, 0),
        (21, 3),
        (24, 6),
        (27, 18),
        (30, 21),
        (33, 24),
        (36, 42),
        (37, 39),
        (38, 36),
        (39, 43),
        (41, 37),
        (42, 44),
        (43, 41),
        (44, 38),
        (47, 33),
        (50, 30),
        (53, 27),
      ]),
      'B': fromEntries([
        (0, 11),
        (1, 14),
        (2, 17),
        (11, 35),
        (14, 34),
        (17, 33),
        (33, 36),
        (34, 39),
        (35, 42),
        (36, 2),
        (39, 1),
        (42, 0),
        (45, 51),
        (46, 48),
        (47, 45),
        (48, 52),
        (50, 46),
        (51, 53),
        (52, 50),
        (53, 47),
      ]),
    };

    final out = <String, List<int>>{};
    for (final e in base.entries) {
      final face = e.key;
      final p = e.value;
      out[face] = p;
      out["$face'"] = invert(p);
      out['${face}2'] = compose(p, p);
    }
    return out;
  }

  static Map<String, List<int>> _buildInverseIndex() {
    final out = <String, List<int>>{};
    for (final e in _movePerms.entries) {
      final inv = List<int>.filled(54, 0);
      final p = e.value;
      for (int newI = 0; newI < 54; newI++) {
        inv[p[newI]] = newI;
      }
      out[e.key] = inv;
    }
    return out;
  }
}

class _Replay {
  static void applyMoves(CubeModel cube, List<Move> moves) {
    for (final move in moves) {
      _applyMove(cube, move);
    }
  }

  static void _applyMove(CubeModel cube, Move move) {
    final faceColors = cube.getFace(move.face);
    final rotated = _rotateMatrix(faceColors, move.direction);
    cube.setFace(move.face, rotated);
    _rotateAdjacent(cube, move.face, move.direction);
  }

  static List<List<CubeColor>> _rotateMatrix(
    List<List<CubeColor>> matrix,
    MoveDirection direction,
  ) {
    final n = matrix.length;
    final result = List.generate(
      n,
      (_) => List<CubeColor>.filled(n, CubeColor.white),
    );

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

  static void _rotateAdjacent(
    CubeModel cube,
    FacePosition face,
    MoveDirection direction,
  ) {
    final adj = _getAdjacentList(face);
    final rotations = switch (direction) {
      MoveDirection.clockwise => 3,
      MoveDirection.counterClockwise => 1,
      MoveDirection.double => 2,
    };

    for (int r = 0; r < rotations; r++) {
      final temp = <CubeColor>[];
      for (final pos in adj[0]) {
        temp.add(cube.getColor(pos.$1, pos.$2, pos.$3));
      }

      for (int i = 0; i < 3; i++) {
        for (int j = 0; j < 3; j++) {
          final source = adj[i + 1][j];
          final destination = adj[i][j];
          cube.setColor(
            destination.$1,
            destination.$2,
            destination.$3,
            cube.getColor(source.$1, source.$2, source.$3),
          );
        }
      }

      for (int j = 0; j < 3; j++) {
        final dest = adj[3][j];
        cube.setColor(dest.$1, dest.$2, dest.$3, temp[j]);
      }
    }
  }

  static List<List<(FacePosition, int, int)>> _getAdjacentList(
    FacePosition face,
  ) {
    return switch (face) {
      FacePosition.up => [
        [
          (FacePosition.back, 0, 2),
          (FacePosition.back, 0, 1),
          (FacePosition.back, 0, 0),
        ],
        [
          (FacePosition.right, 0, 2),
          (FacePosition.right, 0, 1),
          (FacePosition.right, 0, 0),
        ],
        [
          (FacePosition.front, 0, 2),
          (FacePosition.front, 0, 1),
          (FacePosition.front, 0, 0),
        ],
        [
          (FacePosition.left, 0, 2),
          (FacePosition.left, 0, 1),
          (FacePosition.left, 0, 0),
        ],
      ],
      FacePosition.down => [
        [
          (FacePosition.front, 2, 0),
          (FacePosition.front, 2, 1),
          (FacePosition.front, 2, 2),
        ],
        [
          (FacePosition.right, 2, 0),
          (FacePosition.right, 2, 1),
          (FacePosition.right, 2, 2),
        ],
        [
          (FacePosition.back, 2, 0),
          (FacePosition.back, 2, 1),
          (FacePosition.back, 2, 2),
        ],
        [
          (FacePosition.left, 2, 0),
          (FacePosition.left, 2, 1),
          (FacePosition.left, 2, 2),
        ],
      ],
      FacePosition.front => [
        [
          (FacePosition.up, 2, 0),
          (FacePosition.up, 2, 1),
          (FacePosition.up, 2, 2),
        ],
        [
          (FacePosition.right, 0, 0),
          (FacePosition.right, 1, 0),
          (FacePosition.right, 2, 0),
        ],
        [
          (FacePosition.down, 0, 2),
          (FacePosition.down, 0, 1),
          (FacePosition.down, 0, 0),
        ],
        [
          (FacePosition.left, 2, 2),
          (FacePosition.left, 1, 2),
          (FacePosition.left, 0, 2),
        ],
      ],
      FacePosition.back => [
        [
          (FacePosition.up, 0, 2),
          (FacePosition.up, 0, 1),
          (FacePosition.up, 0, 0),
        ],
        [
          (FacePosition.left, 0, 0),
          (FacePosition.left, 1, 0),
          (FacePosition.left, 2, 0),
        ],
        [
          (FacePosition.down, 2, 0),
          (FacePosition.down, 2, 1),
          (FacePosition.down, 2, 2),
        ],
        [
          (FacePosition.right, 2, 2),
          (FacePosition.right, 1, 2),
          (FacePosition.right, 0, 2),
        ],
      ],
      FacePosition.left => [
        [
          (FacePosition.up, 0, 0),
          (FacePosition.up, 1, 0),
          (FacePosition.up, 2, 0),
        ],
        [
          (FacePosition.front, 0, 0),
          (FacePosition.front, 1, 0),
          (FacePosition.front, 2, 0),
        ],
        [
          (FacePosition.down, 0, 0),
          (FacePosition.down, 1, 0),
          (FacePosition.down, 2, 0),
        ],
        [
          (FacePosition.back, 2, 2),
          (FacePosition.back, 1, 2),
          (FacePosition.back, 0, 2),
        ],
      ],
      FacePosition.right => [
        [
          (FacePosition.up, 2, 2),
          (FacePosition.up, 1, 2),
          (FacePosition.up, 0, 2),
        ],
        [
          (FacePosition.back, 0, 0),
          (FacePosition.back, 1, 0),
          (FacePosition.back, 2, 0),
        ],
        [
          (FacePosition.down, 2, 2),
          (FacePosition.down, 1, 2),
          (FacePosition.down, 0, 2),
        ],
        [
          (FacePosition.front, 2, 2),
          (FacePosition.front, 1, 2),
          (FacePosition.front, 0, 2),
        ],
      ],
    };
  }
}
