/// F2L lookup database from PyCube-Solver
/// Phase: 1a = corner on top, 1b1 = corner in slot with edge on top, 1b2 = both in slot
class F2LPatterns {
  /// F2L database: [phase, cornerPos, edgeMatch, distSign, dist, algorithm]
  /// Phase 1a: corner on top layer
  /// cornerPos: U/L/R (up/left/right orientation)
  /// edgeMatch: E (matching) / X (non-matching)
  static const f2ldb = [
    ['1a', 'U', 'E', 1, 3, "U2 R U R' U R U' R'"],
    ['1a', 'U', 'E', 0, 3, "U R U2 R' U R U' R'"],
    ['1a', 'U', 'X', 1, 3, "U' L' U2 L U' L' U L"],
    ['1a', 'U', 'X', 0, 3, "U2 L' U' L U' L' U L"],
    ['1a', 'U', 'E', 1, 1, "U F R' F' R U R U R'"],
    ['1a', 'U', 'E', 0, 1, "R U2 R' U' R U R'"],
    ['1a', 'U', 'X', 1, 1, "L' U2 L U L' U' L"],
    ['1a', 'U', 'X', 0, 1, "F U R U' R' F' R U' R'"],
    ['1a', 'L', 'E', 1, 3, "U L' U' L U2 L' U L"],
    ['1a', 'L', 'E', 0, 3, "U L' U2 L U2 L' U L"],
    ['1a', 'L', 'X', 1, 3, "U' R U R' U R U R'"],
    ['1a', 'L', 'X', 0, 3, "R U R'"],
    ['1a', 'L', 'E', 1, 1, "U' L' U L"],
    ['1a', 'L', 'E', 0, 1, "R U' R' U2 L' U' L"],
    ['1a', 'L', 'X', 1, 1, "R' U2 R2 U R2 U R"],
    ['1a', 'L', 'X', 0, 1, "U' R U' R' U R U R'"],
    ['1a', 'R', 'E', 1, 3, "U' R U2 R' U2 R U' R'"],
    ['1a', 'R', 'E', 0, 3, "U' R U R' U2 R U' R'"],
    ['1a', 'R', 'X', 1, 3, "L' U' L"],
    ['1a', 'R', 'X', 0, 3, "U L' U' L U' L' U' L"],
    ['1a', 'R', 'E', 1, 1, "U R' F R F' U R U R'"],
    ['1a', 'R', 'E', 0, 1, "U R U' R'"],
    ['1a', 'R', 'X', 1, 1, "U L' U L U' L' U' L"],
    ['1a', 'R', 'X', 0, 1, "L U2 L2 U' L2 U' L'"],
    // Phase 1b1: corner in slot, edge on top
    ['1b1', 'U', 'E', null, null, "U R U' R' U R U' R' U R U' R'"],
    ['1b1', 'U', 'X', null, null, "U' R' F R F' R U' R'"],
    ['1b1', 'L', 'E', null, null, "U R U R' U2 R U R'"],
    ['1b1', 'L', 'X', null, null, "U F' U' F U' R U R'"],
    ['1b1', 'R', 'E', null, null, "U' R U' R' U2 R U' R'"],
    ['1b1', 'R', 'X', null, null, "U' R U R' U L' U L"],
    // Phase 1b2: both corner and edge in slot
    ['1b2', 'D', 'R', null, null, "U' R' F R F' R U R'"],
    ['1b2', 'D', 'L', null, null, "U R U' R' U' L' U L"],
    ['1b2', 'L', 'R', null, null, "R U R' U' R U R'"],
    ['1b2', 'L', 'L', null, null, "L' U L U' L' U L"],
    ['1b2', 'R', 'R', null, null, "R U' R' U R U' R'"],
    ['1b2', 'R', 'L', null, null, "L' U' L U L' U' L"],
  ];

  /// Get F2L algorithm for phase 1a case
  static String? getPhase1a(String cornerPos, String edgeMatch, int distSign, int dist) {
    for (final entry in f2ldb) {
      if (entry[0] == '1a' &&
          entry[1] == cornerPos &&
          entry[2] == edgeMatch &&
          entry[3] == distSign &&
          entry[4] == dist) {
        return entry[5] as String;
      }
    }
    return null;
  }

  /// Get F2L algorithm for phase 1b1 case
  static String? getPhase1b1(String cornerPos, String edgeMatch) {
    for (final entry in f2ldb) {
      if (entry[0] == '1b1' && entry[1] == cornerPos && entry[2] == edgeMatch) {
        return entry[5] as String;
      }
    }
    return null;
  }

  /// Get F2L algorithm for phase 1b2 case
  static String? getPhase1b2(String cornerPos, String edgeSide) {
    for (final entry in f2ldb) {
      if (entry[0] == '1b2' && entry[1] == cornerPos && entry[2] == edgeSide) {
        return entry[5] as String;
      }
    }
    return null;
  }
}
