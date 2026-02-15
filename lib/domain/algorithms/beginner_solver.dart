import 'dart:typed_data';
import '../models/cube_model.dart';
import '../models/solution.dart';
import '../models/move.dart';
import '../../core/constants/cube_colors.dart';

// ── Sticker position typedef ─────────────────────────────────────────
typedef _P = (FacePosition, int, int);

// ── Side-face navigation ─────────────────────────────────────────────
const _cwOrder = [
  FacePosition.front,
  FacePosition.right,
  FacePosition.back,
  FacePosition.left,
];
const _cwIdx = <FacePosition, int>{
  FacePosition.front: 0,
  FacePosition.right: 1,
  FacePosition.back: 2,
  FacePosition.left: 3,
};

FacePosition _cwFace(FacePosition f) => _cwOrder[(_cwIdx[f]! + 1) % 4];

int _uTurns(FacePosition src, FacePosition dst) =>
    (_cwIdx[src]! - _cwIdx[dst]!) % 4;

String _fn(FacePosition f) => f.notation; // "U","D","F","B","L","R"

String _uMoveStr(int n) {
  switch (n % 4) {
    case 1:
      return 'U';
    case 2:
      return 'U2';
    case 3:
      return "U'";
    default:
      return '';
  }
}

// ── Edge & corner definitions ────────────────────────────────────────
const _edges = <(_P, _P)>[
  // U-layer
  ((FacePosition.up, 1, 2), (FacePosition.right, 0, 1)), // 0: UR
  ((FacePosition.up, 2, 1), (FacePosition.front, 0, 1)), // 1: UF
  ((FacePosition.up, 1, 0), (FacePosition.left, 0, 1)), // 2: UL
  ((FacePosition.up, 0, 1), (FacePosition.back, 0, 1)), // 3: UB
  // D-layer
  ((FacePosition.down, 1, 2), (FacePosition.right, 2, 1)), // 4: DR
  ((FacePosition.down, 0, 1), (FacePosition.front, 2, 1)), // 5: DF
  ((FacePosition.down, 1, 0), (FacePosition.left, 2, 1)), // 6: DL
  ((FacePosition.down, 2, 1), (FacePosition.back, 2, 1)), // 7: DB
  // Middle-layer
  ((FacePosition.front, 1, 2), (FacePosition.right, 1, 0)), // 8: FR
  ((FacePosition.front, 1, 0), (FacePosition.left, 1, 2)), // 9: FL
  ((FacePosition.back, 1, 2), (FacePosition.left, 1, 0)), // 10: BL
  ((FacePosition.back, 1, 0), (FacePosition.right, 1, 2)), // 11: BR
];

const _corners = <(_P, _P, _P)>[
  // U-layer
  ((FacePosition.up, 2, 2), (FacePosition.right, 0, 0),
      (FacePosition.front, 0, 2)), // 0: URF
  ((FacePosition.up, 2, 0), (FacePosition.front, 0, 0),
      (FacePosition.left, 0, 2)), // 1: UFL
  ((FacePosition.up, 0, 0), (FacePosition.left, 0, 0),
      (FacePosition.back, 0, 2)), // 2: ULB
  ((FacePosition.up, 0, 2), (FacePosition.back, 0, 0),
      (FacePosition.right, 0, 2)), // 3: UBR
  // D-layer
  ((FacePosition.down, 0, 2), (FacePosition.front, 2, 2),
      (FacePosition.right, 2, 0)), // 4: DFR
  ((FacePosition.down, 0, 0), (FacePosition.left, 2, 2),
      (FacePosition.front, 2, 0)), // 5: DLF
  ((FacePosition.down, 2, 0), (FacePosition.back, 2, 2),
      (FacePosition.left, 2, 0)), // 6: DBL
  ((FacePosition.down, 2, 2), (FacePosition.right, 2, 2),
      (FacePosition.back, 2, 0)), // 7: DRB
];

// D-layer edge positions for each side face: (D-sticker, side-sticker)
const _dEdge = <FacePosition, (_P, _P)>{
  FacePosition.front: (
    (FacePosition.down, 0, 1),
    (FacePosition.front, 2, 1)
  ),
  FacePosition.right: (
    (FacePosition.down, 1, 2),
    (FacePosition.right, 2, 1)
  ),
  FacePosition.back: (
    (FacePosition.down, 2, 1),
    (FacePosition.back, 2, 1)
  ),
  FacePosition.left: (
    (FacePosition.down, 1, 0),
    (FacePosition.left, 2, 1)
  ),
};

// Step 2: D-corner slots. (dCornerIdx, uCornerIdx, rFace, fFace)
const _slots = <(int, int, FacePosition, FacePosition)>[
  (4, 0, FacePosition.right, FacePosition.front), // DFR / URF
  (5, 1, FacePosition.front, FacePosition.left), // DLF / UFL
  (6, 2, FacePosition.left, FacePosition.back), // DBL / ULB
  (7, 3, FacePosition.back, FacePosition.right), // DRB / UBR
];

// Step 3: middle-layer edge slots (leftFace, rightFace)
const _midSlots = <(FacePosition, FacePosition)>[
  (FacePosition.front, FacePosition.right),
  (FacePosition.right, FacePosition.back),
  (FacePosition.back, FacePosition.left),
  (FacePosition.left, FacePosition.front),
];

// Step 6: face-rotated corner algorithms (0 net U-turns each)
const _cornerAlg = <int, String>{
  0: "U R U' L' U R' U' L",
  1: "U F U' B' U F' U' B",
  2: "U L U' R' U L' U' R",
  3: "U B U' F' U B' U' F",
};
const _cornerAlgInv = <int, String>{
  0: "L' U R U' L U R' U'",
  1: "B' U F U' B U F' U'",
  2: "R' U L U' R U L' U'",
  3: "F' U B U' F U B' U'",
};

// ═════════════════════════════════════════════════════════════════════
// Internal cube state (yellow-top orientation)
// ═════════════════════════════════════════════════════════════════════

class _CubeState {
  final Uint8List _s; // 54 bytes, face order matches FacePosition.index

  _CubeState(this._s);

  /// Create yellow-top state from standard white-top CubeModel.
  /// Same z2 rotation as CFCubeModel.fromStandard.
  factory _CubeState.fromStandard(CubeModel std) {
    final s = Uint8List(54);
    for (int r = 0; r < 3; r++) {
      for (int c = 0; c < 3; c++) {
        final nr = 2 - r, nc = 2 - c;
        s[_i(FacePosition.down, nr, nc)] =
            std.getColor(FacePosition.up, r, c).index;
        s[_i(FacePosition.up, nr, nc)] =
            std.getColor(FacePosition.down, r, c).index;
        s[_i(FacePosition.front, nr, nc)] =
            std.getColor(FacePosition.front, r, c).index;
        s[_i(FacePosition.back, nr, nc)] =
            std.getColor(FacePosition.back, r, c).index;
        s[_i(FacePosition.right, nr, nc)] =
            std.getColor(FacePosition.left, r, c).index;
        s[_i(FacePosition.left, nr, nc)] =
            std.getColor(FacePosition.right, r, c).index;
      }
    }
    return _CubeState(s);
  }

  static int _i(FacePosition f, int r, int c) => f.index * 9 + r * 3 + c;

  _CubeState copy() => _CubeState(Uint8List.fromList(_s));

  CubeColor at(_P p) => CubeColor.values[_s[_i(p.$1, p.$2, p.$3)]];
  CubeColor center(FacePosition f) => CubeColor.values[_s[_i(f, 1, 1)]];

  bool get isSolved {
    for (final f in FacePosition.values) {
      final cv = center(f).index;
      final base = f.index * 9;
      for (int i = 0; i < 9; i++) {
        if (_s[base + i] != cv) return false;
      }
    }
    return true;
  }

  void applyMove(Move move) {
    _rotateFace(move.face, move.direction);
    _rotateAdjacent(move.face, move.direction);
  }

  void applyMoves(String notation) {
    for (final m in parseMoveSequence(notation)) {
      applyMove(m);
    }
  }

  // ── Face rotation ──

  void _rotateFace(FacePosition face, MoveDirection dir) {
    final m =
        List.generate(3, (r) => List.generate(3, (c) => _s[_i(face, r, c)]));
    switch (dir) {
      case MoveDirection.clockwise:
        for (int i = 0; i < 3; i++) {
          for (int j = 0; j < 3; j++) {
            _s[_i(face, j, 2 - i)] = m[i][j];
          }
        }
      case MoveDirection.counterClockwise:
        for (int i = 0; i < 3; i++) {
          for (int j = 0; j < 3; j++) {
            _s[_i(face, 2 - j, i)] = m[i][j];
          }
        }
      case MoveDirection.double:
        for (int i = 0; i < 3; i++) {
          for (int j = 0; j < 3; j++) {
            _s[_i(face, 2 - i, 2 - j)] = m[i][j];
          }
        }
    }
  }

  // ── Adjacent sticker rotation ──

  void _rotateAdjacent(FacePosition face, MoveDirection dir) {
    final adj = _getAdjacent(face);
    final times = switch (dir) {
      MoveDirection.clockwise => 3,
      MoveDirection.counterClockwise => 1,
      MoveDirection.double => 2,
    };
    for (int t = 0; t < times; t++) {
      final temp = [
        for (final p in adj[0]) _s[_i(p.$1, p.$2, p.$3)]
      ];
      for (int i = 0; i < 3; i++) {
        for (int j = 0; j < 3; j++) {
          final src = adj[i + 1][j];
          final dst = adj[i][j];
          _s[_i(dst.$1, dst.$2, dst.$3)] = _s[_i(src.$1, src.$2, src.$3)];
        }
      }
      for (int j = 0; j < 3; j++) {
        final dst = adj[3][j];
        _s[_i(dst.$1, dst.$2, dst.$3)] = temp[j];
      }
    }
  }

  List<List<_P>> _getAdjacent(FacePosition face) {
    return switch (face) {
      FacePosition.up => [
        [(FacePosition.back, 0, 2), (FacePosition.back, 0, 1), (FacePosition.back, 0, 0)],
        [(FacePosition.right, 0, 2), (FacePosition.right, 0, 1), (FacePosition.right, 0, 0)],
        [(FacePosition.front, 0, 2), (FacePosition.front, 0, 1), (FacePosition.front, 0, 0)],
        [(FacePosition.left, 0, 2), (FacePosition.left, 0, 1), (FacePosition.left, 0, 0)],
      ],
      FacePosition.down => [
        [(FacePosition.front, 2, 0), (FacePosition.front, 2, 1), (FacePosition.front, 2, 2)],
        [(FacePosition.right, 2, 0), (FacePosition.right, 2, 1), (FacePosition.right, 2, 2)],
        [(FacePosition.back, 2, 0), (FacePosition.back, 2, 1), (FacePosition.back, 2, 2)],
        [(FacePosition.left, 2, 0), (FacePosition.left, 2, 1), (FacePosition.left, 2, 2)],
      ],
      FacePosition.front => [
        [(FacePosition.up, 2, 0), (FacePosition.up, 2, 1), (FacePosition.up, 2, 2)],
        [(FacePosition.right, 0, 0), (FacePosition.right, 1, 0), (FacePosition.right, 2, 0)],
        [(FacePosition.down, 0, 2), (FacePosition.down, 0, 1), (FacePosition.down, 0, 0)],
        [(FacePosition.left, 2, 2), (FacePosition.left, 1, 2), (FacePosition.left, 0, 2)],
      ],
      FacePosition.back => [
        [(FacePosition.up, 0, 2), (FacePosition.up, 0, 1), (FacePosition.up, 0, 0)],
        [(FacePosition.left, 0, 0), (FacePosition.left, 1, 0), (FacePosition.left, 2, 0)],
        [(FacePosition.down, 2, 0), (FacePosition.down, 2, 1), (FacePosition.down, 2, 2)],
        [(FacePosition.right, 2, 2), (FacePosition.right, 1, 2), (FacePosition.right, 0, 2)],
      ],
      FacePosition.left => [
        [(FacePosition.up, 0, 0), (FacePosition.up, 1, 0), (FacePosition.up, 2, 0)],
        [(FacePosition.front, 0, 0), (FacePosition.front, 1, 0), (FacePosition.front, 2, 0)],
        [(FacePosition.down, 0, 0), (FacePosition.down, 1, 0), (FacePosition.down, 2, 0)],
        [(FacePosition.back, 2, 2), (FacePosition.back, 1, 2), (FacePosition.back, 0, 2)],
      ],
      FacePosition.right => [
        [(FacePosition.up, 2, 2), (FacePosition.up, 1, 2), (FacePosition.up, 0, 2)],
        [(FacePosition.back, 0, 0), (FacePosition.back, 1, 0), (FacePosition.back, 2, 0)],
        [(FacePosition.down, 2, 2), (FacePosition.down, 1, 2), (FacePosition.down, 0, 2)],
        [(FacePosition.front, 2, 2), (FacePosition.front, 1, 2), (FacePosition.front, 0, 2)],
      ],
    };
  }

  // ── Edge/corner finding ──

  ((_P, CubeColor), (_P, CubeColor))? findEdge(CubeColor c1, CubeColor c2) {
    final colors = {c1, c2};
    for (final e in _edges) {
      if ({at(e.$1), at(e.$2)}.containsAll(colors) &&
          colors.containsAll({at(e.$1), at(e.$2)})) {
        return ((e.$1, at(e.$1)), (e.$2, at(e.$2)));
      }
    }
    return null;
  }

  ((_P, CubeColor), (_P, CubeColor), (_P, CubeColor))? findCorner(
      CubeColor c1, CubeColor c2, CubeColor c3) {
    final colors = {c1, c2, c3};
    for (final c in _corners) {
      final actual = {at(c.$1), at(c.$2), at(c.$3)};
      if (actual.containsAll(colors) && colors.containsAll(actual)) {
        return ((c.$1, at(c.$1)), (c.$2, at(c.$2)), (c.$3, at(c.$3)));
      }
    }
    return null;
  }
}

// ═════════════════════════════════════════════════════════════════════
// Beginner method solver (7 steps)
// ═════════════════════════════════════════════════════════════════════

class _Solver {
  final _CubeState cube;
  final List<Move> moves = [];

  _Solver(this.cube);

  // ── Move helpers ──

  void _do(String notation) {
    if (notation.isEmpty) return;
    for (final m in parseMoveSequence(notation)) {
      cube.applyMove(m);
      moves.add(m);
    }
  }

  void _doMove(Move m) {
    cube.applyMove(m);
    moves.add(m);
  }

  // ── Main entry ──

  List<Move> solve() {
    _step1WhiteCross();
    _step2WhiteCorners();
    _step3SecondLayer();
    _step4YellowCross();
    _step5PermuteYellowEdges();
    _step6PermuteYellowCorners();
    _step7OrientYellowCorners();
    if (!cube.isSolved) {
      throw Exception('Solver bug: cube not solved after all steps');
    }
    return moves;
  }

  // ════════════════════════════════════════════════════════════════════
  // STEP 1 – White cross on D
  // ════════════════════════════════════════════════════════════════════

  bool _crossSolved(FacePosition face) {
    final de = _dEdge[face]!;
    return cube.at(de.$1) == CubeColor.white &&
        cube.at(de.$2) == cube.center(face);
  }

  void _step1WhiteCross() {
    var order = List<FacePosition>.from(_cwOrder);
    for (int attempt = 0; attempt < 20; attempt++) {
      bool allOk = true;
      for (final face in order) {
        if (!_crossSolved(face)) {
          allOk = false;
          _placeCrossEdge(face);
        }
      }
      if (allOk) return;
      // Rotate processing order to break oscillations
      if (attempt == 4) {
        order = order.sublist(1)..add(order[0]);
      } else if (attempt == 8) {
        order = List.from(_cwOrder.reversed);
      } else if (attempt == 12) {
        order = [_cwOrder[2], _cwOrder[0], _cwOrder[3], _cwOrder[1]];
      }
    }
    throw Exception('Step 1 did not converge');
  }

  void _placeCrossEdge(FacePosition tgt) {
    final sc = cube.center(tgt);

    for (int retry = 0; retry < 20; retry++) {
      if (_crossSolved(tgt)) return;

      final edge = cube.findEdge(CubeColor.white, sc);
      if (edge == null) throw Exception('Edge W-$sc not found');

      final (s0, s1) = edge;
      _P wPos, sPos;
      if (s0.$2 == CubeColor.white) {
        wPos = s0.$1;
        sPos = s1.$1;
      } else {
        wPos = s1.$1;
        sPos = s0.$1;
      }
      final wFace = wPos.$1, wRow = wPos.$2, wCol = wPos.$3;
      final sFace = sPos.$1, sRow = sPos.$2, sCol = sPos.$3;

      // ── U-layer: white on U ──
      if (wFace == FacePosition.up) {
        _do(_uMoveStr(_uTurns(sFace, tgt)));
        _do("${_fn(tgt)}2");
        continue;
      }

      // ── U-layer: side colour on U ──
      if (sFace == FacePosition.up) {
        _do(_uMoveStr(_uTurns(wFace, tgt)));
        final rn = _cwFace(tgt);
        _do("${_fn(tgt)} U' ${_fn(rn)}' U");
        continue;
      }

      // ── D-layer ──
      if (wFace == FacePosition.down || sFace == FacePosition.down) {
        final adj =
            sFace == FacePosition.down ? wFace : sFace;
        _do("${_fn(adj)}2");
        continue;
      }

      // ── Middle-layer ──
      final options = <(FacePosition, int)>[];
      if (wRow == 1 && (wCol == 0 || wCol == 2)) {
        options.add((wFace, wCol));
      }
      if (sRow == 1 && (sCol == 0 || sCol == 2)) {
        options.add((sFace, sCol));
      }
      if (options.isEmpty) {
        throw Exception('Unexpected mid-layer edge position');
      }
      // Prefer target face, or unsolved D-edge face
      var best = options[0];
      bool found = false;
      for (final o in options) {
        if (o.$1 == tgt) {
          best = o;
          found = true;
          break;
        }
      }
      if (!found) {
        for (final o in options) {
          if (!_crossSolved(o.$1)) {
            best = o;
            break;
          }
        }
      }
      if (best.$2 == 0) {
        _doMove(Move(best.$1, MoveDirection.clockwise));
      } else {
        _doMove(Move(best.$1, MoveDirection.counterClockwise));
      }
    }
    if (!_crossSolved(tgt)) {
      throw Exception('Failed to place cross edge for ${_fn(tgt)}');
    }
  }

  // ════════════════════════════════════════════════════════════════════
  // STEP 2 – White corners on D
  // ════════════════════════════════════════════════════════════════════

  bool _cornerSolved(int slotIdx) {
    final (dci, _, rf, ff) = _slots[slotIdx];
    final dc = _corners[dci];
    // D sticker must be white, side stickers must match their face centers
    return cube.at(dc.$1) == CubeColor.white &&
        cube.at(dc.$2) == cube.center(dc.$2.$1) &&
        cube.at(dc.$3) == cube.center(dc.$3.$1);
  }

  int _uCornerSlot(Set<_P> positions) {
    for (int i = 0; i < 4; i++) {
      final uc = _corners[i];
      if (positions.containsAll({uc.$1, uc.$2, uc.$3}) &&
          {uc.$1, uc.$2, uc.$3}.containsAll(positions)) {
        return i;
      }
    }
    return -1;
  }

  void _step2WhiteCorners() {
    for (int si = 0; si < 4; si++) {
      if (!_cornerSolved(si)) {
        _placeCorner(si);
      }
    }
  }

  void _placeCorner(int si) {
    final (dci, uci, rf, ff) = _slots[si];
    final dc = _corners[dci];
    // Get the target colours from the D-corner's face centers
    final targetColors = <CubeColor>{};
    targetColors.add(CubeColor.white);
    targetColors.add(cube.center(dc.$2.$1));
    targetColors.add(cube.center(dc.$3.$1));
    final nonWhite =
        targetColors.where((c) => c != CubeColor.white).toList();

    for (int attempt = 0; attempt < 30; attempt++) {
      if (_cornerSolved(si)) return;

      final corner = cube.findCorner(CubeColor.white, nonWhite[0], nonWhite[1]);
      if (corner == null) throw Exception('Corner not found');

      final positions = {corner.$1.$1, corner.$2.$1, corner.$3.$1};
      final faces = positions.map((p) => p.$1).toSet();

      // If in D layer, pop it to U
      if (faces.contains(FacePosition.down)) {
        for (int sj = 0; sj < 4; sj++) {
          final djc = _corners[_slots[sj].$1];
          if (positions.containsAll({djc.$1, djc.$2, djc.$3})) {
            final rj = _slots[sj].$3;
            _do("${_fn(rj)} U ${_fn(rj)}'");
            break;
          }
        }
        continue;
      }

      // Must be in U layer
      final curSlot = _uCornerSlot(positions);
      if (curSlot < 0) throw Exception('Corner not in known U slot');
      final n = (si - curSlot) % 4;
      if (n != 0) _do(_uMoveStr(n));

      // Insert with sexy moves
      final sexy = "${_fn(rf)} U ${_fn(rf)}' U'";
      for (int i = 0; i < 6; i++) {
        if (_cornerSolved(si)) return;
        _do(sexy);
      }
    }
    if (!_cornerSolved(si)) {
      throw Exception('Failed to place corner for slot $si');
    }
  }

  // ════════════════════════════════════════════════════════════════════
  // STEP 3 – Second-layer edges
  // ════════════════════════════════════════════════════════════════════

  bool _midSolved(FacePosition lf, FacePosition rf) {
    // Left sticker at (lf, 1, 2), right sticker at (rf, 1, 0)
    return cube.at((lf, 1, 2)) == cube.center(lf) &&
        cube.at((rf, 1, 0)) == cube.center(rf);
  }

  void _step3SecondLayer() {
    for (int pass = 0; pass < 40; pass++) {
      bool allOk = true;
      for (final (lf, rf) in _midSlots) {
        if (!_midSolved(lf, rf)) {
          allOk = false;
          _placeMidEdge(lf, rf);
        }
      }
      if (allOk) return;
    }
    throw Exception('Step 3 did not converge');
  }

  void _placeMidEdge(FacePosition lf, FacePosition rf) {
    final lc = cube.center(lf);
    final rc = cube.center(rf);

    for (int retry = 0; retry < 20; retry++) {
      if (_midSolved(lf, rf)) return;

      final edge = cube.findEdge(lc, rc);
      if (edge == null) throw Exception('Edge $lc-$rc not found');

      final f0 = edge.$1.$1.$1, f1 = edge.$2.$1.$1;

      // If in middle layer (wrong slot), pop it out
      if (f0 != FacePosition.up &&
          f1 != FacePosition.up &&
          f0 != FacePosition.down &&
          f1 != FacePosition.down) {
        final p0col = edge.$1.$1.$3;
        FacePosition popL, popR;
        if (p0col == 2) {
          // position (1,2) = right side of face = left face of the pair
          popL = f0;
          popR = f1;
        } else {
          popL = f1;
          popR = f0;
        }
        _do("U ${_fn(popR)} U' ${_fn(popR)}' U' ${_fn(popL)}' U ${_fn(popL)}");
        continue;
      }

      // If in D layer, bring to U
      if (f0 == FacePosition.down || f1 == FacePosition.down) {
        final adj = f0 == FacePosition.down ? f1 : f0;
        _do("${_fn(adj)}2");
        continue;
      }

      // Edge in U layer
      CubeColor sCol;
      FacePosition sFace;
      if (f0 == FacePosition.up) {
        sCol = edge.$2.$2;
        sFace = f1;
      } else {
        sCol = edge.$1.$2;
        sFace = f0;
      }

      if (sCol == lc) {
        // Align above left face, insert right
        _do(_uMoveStr(_uTurns(sFace, lf)));
        _do("U ${_fn(rf)} U' ${_fn(rf)}' U' ${_fn(lf)}' U ${_fn(lf)}");
        continue;
      } else if (sCol == rc) {
        // Align above right face, insert left
        _do(_uMoveStr(_uTurns(sFace, rf)));
        _do("U' ${_fn(lf)}' U ${_fn(lf)} U ${_fn(rf)} U' ${_fn(rf)}'");
        continue;
      } else {
        throw Exception('Colour mismatch in mid-edge insert');
      }
    }
  }

  // ════════════════════════════════════════════════════════════════════
  // STEP 4 – Yellow cross on U
  // ════════════════════════════════════════════════════════════════════

  int _yellowEdgeCount() {
    final y = cube.center(FacePosition.up);
    int count = 0;
    if (cube.at((FacePosition.up, 0, 1)) == y) count++;
    if (cube.at((FacePosition.up, 1, 0)) == y) count++;
    if (cube.at((FacePosition.up, 1, 2)) == y) count++;
    if (cube.at((FacePosition.up, 2, 1)) == y) count++;
    return count;
  }

  // Returns (back, left, right, front)
  (bool, bool, bool, bool) _yellowEdgePattern() {
    final y = cube.center(FacePosition.up);
    return (
      cube.at((FacePosition.up, 0, 1)) == y, // back
      cube.at((FacePosition.up, 1, 0)) == y, // left
      cube.at((FacePosition.up, 1, 2)) == y, // right
      cube.at((FacePosition.up, 2, 1)) == y, // front
    );
  }

  void _step4YellowCross() {
    const alg = "F R U R' U' F'";
    for (int i = 0; i < 10; i++) {
      final n = _yellowEdgeCount();
      if (n == 4) return;
      final (back, left, right, front) = _yellowEdgePattern();

      if (n == 0) {
        _do(alg); // dot → L
      } else if (n == 2) {
        if ((back && front) || (left && right)) {
          // Line
          if (back && front) _do('U');
          _do(alg);
        } else {
          // L-shape: orient to back-left
          if (back && left) {
            // already correct
          } else if (left && front) {
            _do("U'");
          } else if (front && right) {
            _do("U2");
          } else if (right && back) {
            _do("U");
          }
          _do(alg);
        }
      }
    }
    throw Exception('Step 4 did not converge');
  }

  // ════════════════════════════════════════════════════════════════════
  // STEP 5 – Permute yellow edges
  // ════════════════════════════════════════════════════════════════════

  List<FacePosition> _edgeMatches() {
    return [
      for (final f in _cwOrder)
        if (cube.at((f, 0, 1)) == cube.center(f)) f
    ];
  }

  int _countEdgeMatchesOn(_CubeState state) {
    return _cwOrder
        .where((f) => state.at((f, 0, 1)) == state.center(f))
        .length;
  }

  void _step5PermuteYellowEdges() {
    const alg = "R U R' U R U2 R' U";
    for (int attempt = 0; attempt < 20; attempt++) {
      var m = _edgeMatches();
      if (m.length == 4) return;

      // Try all 4 U alignments to find best
      int bestRot = 0, bestCnt = m.length;
      final test = cube.copy();
      for (int t = 1; t < 4; t++) {
        test.applyMove(const Move(FacePosition.up, MoveDirection.clockwise));
        final cnt = _countEdgeMatchesOn(test);
        if (cnt > bestCnt) {
          bestCnt = cnt;
          bestRot = t;
        }
      }
      if (bestRot != 0) _do(_uMoveStr(bestRot));

      m = _edgeMatches();
      if (m.length == 4) return;

      if (m.isEmpty) {
        _do(alg);
        continue;
      }

      if (m.length == 1) {
        final n = _uTurns(m[0], FacePosition.back);
        if (n != 0) _do(_uMoveStr(n));
        _do(alg);
      } else if (m.length == 2) {
        final s = m.toSet();
        final adjPairs = [
          {FacePosition.front, FacePosition.right},
          {FacePosition.right, FacePosition.back},
          {FacePosition.back, FacePosition.left},
          {FacePosition.left, FacePosition.front},
        ];
        if (adjPairs.any((p) => p.containsAll(s) && s.containsAll(p))) {
          final n = _uTurns(m[0], FacePosition.back);
          if (n != 0) _do(_uMoveStr(n));
          _do(alg);
        } else {
          _do(alg); // opposite → adjacent, then retry
        }
      } else {
        _do(alg);
      }
    }
    throw Exception('Step 5 did not converge');
  }

  // ════════════════════════════════════════════════════════════════════
  // STEP 6 – Permute yellow corners
  // ════════════════════════════════════════════════════════════════════

  bool _cornerCorrectPos(int ci) {
    final uc = _corners[ci];
    final actual = {cube.at(uc.$1), cube.at(uc.$2), cube.at(uc.$3)};
    final needed = {
      cube.center(uc.$1.$1),
      cube.center(uc.$2.$1),
      cube.center(uc.$3.$1)
    };
    return actual.containsAll(needed) && needed.containsAll(actual);
  }

  int _countCorrectCorners(_CubeState state) {
    int count = 0;
    for (int i = 0; i < 4; i++) {
      final uc = _corners[i];
      final actual = {state.at(uc.$1), state.at(uc.$2), state.at(uc.$3)};
      final needed = {
        state.center(uc.$1.$1),
        state.center(uc.$2.$1),
        state.center(uc.$3.$1)
      };
      if (actual.containsAll(needed) && needed.containsAll(actual)) count++;
    }
    return count;
  }

  void _step6PermuteYellowCorners() {
    for (int attempt = 0; attempt < 20; attempt++) {
      final correct = [
        for (int i = 0; i < 4; i++)
          if (_cornerCorrectPos(i)) i
      ];
      if (correct.length == 4) return;

      if (correct.length == 1) {
        final ci = correct[0];
        final alg = _cornerAlg[ci]!;
        final algInv = _cornerAlgInv[ci]!;
        final c1 = cube.copy()..applyMoves(alg);
        final c2 = cube.copy()..applyMoves(algInv);
        if (_countCorrectCorners(c2) > _countCorrectCorners(c1)) {
          _do(algInv);
        } else {
          _do(alg);
        }
        continue;
      }

      // 0, 2, or 3 correct: try all algorithms × both directions
      int bestCnt = -1;
      String bestAlg = _cornerAlg[0]!;
      for (int ci = 0; ci < 4; ci++) {
        for (final a in [_cornerAlg[ci]!, _cornerAlgInv[ci]!]) {
          final test = cube.copy()..applyMoves(a);
          final cnt = _countCorrectCorners(test);
          if (cnt > bestCnt) {
            bestCnt = cnt;
            bestAlg = a;
          }
        }
      }
      _do(bestAlg);
    }
    throw Exception('Step 6 did not converge');
  }

  // ════════════════════════════════════════════════════════════════════
  // STEP 7 – Orient yellow corners
  // ════════════════════════════════════════════════════════════════════

  void _step7OrientYellowCorners() {
    final y = cube.center(FacePosition.up);
    for (int i = 0; i < 4; i++) {
      while (cube.at((FacePosition.up, 2, 2)) != y) {
        _do("R' D' R D");
      }
      if (i < 3) _do('U');
    }
    // Final U alignment
    for (int i = 0; i < 4; i++) {
      if (cube.isSolved) return;
      _do('U');
    }
    if (!cube.isSolved) {
      throw Exception('Step 7 did not converge');
    }
  }
}

// ═════════════════════════════════════════════════════════════════════
// Public solver interface
// ═════════════════════════════════════════════════════════════════════

class BeginnerSolver {
  String get name => 'Beginner Method';

  Future<SolveResult> solve(CubeModel cube) async {
    if (cube.size != 3) {
      return const SolveResult.failure(
          'Beginner solver only supports 3x3 cubes');
    }
    if (cube.isSolved) {
      return SolveResult.success(Solution(
        moves: [],
        algorithm: name,
        computeTime: Duration.zero,
      ));
    }

    final stopwatch = Stopwatch()..start();
    try {
      final state = _CubeState.fromStandard(cube);
      final solver = _Solver(state);
      final cfopMoves = solver.solve();

      // Convert from yellow-top to white-top frame
      final standardMoves = cfopMoves.map(_toStandardMove).toList();
      final optimized = _optimizeMoves(standardMoves);

      stopwatch.stop();
      return SolveResult.success(Solution(
        moves: optimized,
        algorithm: name,
        computeTime: stopwatch.elapsed,
      ));
    } catch (e) {
      stopwatch.stop();
      return SolveResult.failure('Beginner solver error: $e');
    }
  }

  /// Convert yellow-top move to white-top move.
  /// z2 mapping: U↔D, L↔R, F→F, B→B.
  static Move _toStandardMove(Move m) {
    final face = switch (m.face) {
      FacePosition.up => FacePosition.down,
      FacePosition.down => FacePosition.up,
      FacePosition.left => FacePosition.right,
      FacePosition.right => FacePosition.left,
      FacePosition.front => FacePosition.front,
      FacePosition.back => FacePosition.back,
    };
    return Move(face, m.direction);
  }
}

// ═════════════════════════════════════════════════════════════════════
// Move optimization (cancel consecutive same-face moves)
// ═════════════════════════════════════════════════════════════════════

int _moveVal(MoveDirection d) => switch (d) {
      MoveDirection.clockwise => 1,
      MoveDirection.double => 2,
      MoveDirection.counterClockwise => 3,
    };

List<Move> _optimizeMoves(List<Move> moves) {
  var result = List<Move>.from(moves);
  bool changed = true;
  while (changed) {
    changed = false;
    final next = <Move>[];
    int i = 0;
    while (i < result.length) {
      if (i + 1 < result.length && result[i].face == result[i + 1].face) {
        final v = (_moveVal(result[i].direction) +
                _moveVal(result[i + 1].direction)) %
            4;
        if (v == 1) {
          next.add(Move(result[i].face, MoveDirection.clockwise));
        } else if (v == 2) {
          next.add(Move(result[i].face, MoveDirection.double));
        } else if (v == 3) {
          next.add(Move(result[i].face, MoveDirection.counterClockwise));
        }
        // v == 0: moves cancel out, add nothing
        i += 2;
        changed = true;
      } else {
        next.add(result[i]);
        i++;
      }
    }
    result = next;
  }
  return result;
}
