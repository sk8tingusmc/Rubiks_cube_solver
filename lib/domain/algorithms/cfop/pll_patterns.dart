/// PLL patterns from PyCube-Solver (21 cases)
/// Pattern format: 12-char string of corner/edge colors
class PLLPatterns {
  /// Shuffle mappings for color normalization (handles rotational equivalence)
  static const shuffleMaps = [
    {'G': 'G', 'O': 'O', 'B': 'B', 'R': 'R'},  // Identity
    {'G': 'O', 'O': 'B', 'B': 'R', 'R': 'G'},  // 90 CW
    {'G': 'B', 'O': 'R', 'B': 'G', 'R': 'O'},  // 180
    {'G': 'R', 'O': 'G', 'B': 'O', 'R': 'B'},  // 90 CCW
  ];

  /// PLL algorithms indexed by normalized pattern hash
  static const algorithms = {
    "BBBOGOGRGROR": "R2 U R U R' U' R' U' R' U R'",  // Ua
    "BRBOGOGOGRBR": "M2 U M2 U M' U2 M2 U2 M'",      // Z
    "BBBOROGOGRGR": "R U' R U R U R U' R' U' R2",   // Ub
    "OROGBGRORBGB": "M2 U M2 U2 M2 U M2",           // H
    "GOGRGBORRBBO": "x R' U R' D2 R U' R' D2 R2 x'", // Aa
    "BOGRGOGRBOBR": "x' R U' R' D R U R' D' R U R' D R U' R' D' x", // E
    "ROBOGOGRRBBG": "x R2 D2 R U R' D2 R U' R x'",  // Ab
    "BROGOBOGGRBR": "R U' R' U' R U R D R' U' R D' R' U2 R'", // F
    "ORRBOOGGGRBB": "R' U L' U2 R U' R' U2 R L",    // Ja
    "OOGRBOGRRBGB": "R U R' U' R' F R2 U' R' U' R U R' F'", // T
    "GOBORGRGRBBO": "R' U2 R U2 R' F R U R' U' R' F' R2", // Ra
    "OOGRROGGRBBB": "R U R' F' R U R' U' R' F R2 U' R'", // Jb
    "BGOGOBOBGRRR": "R' U' F' R U R' U' R' F R2 U' R' U' R U R' U R", // V
    "RGOGOBORRBBG": "R' U R' U' R' F' R2 U' R' U R' F R F", // Y
    "OORBBGRROGGB": "R U R' U R U R' F' R U R' U' R' F R2 U' R' U2 R U' R'", // Nb
    "RBOGGBORRBOG": "F R U' R' U' R U R' F' R U R' U' R' F R F'", // Na
    "ROOGBBORRBGG": "R' U R U' R' F' U' F R U R' F R' F' R U' R", // Gd
    "GBRBOGRRBOGO": "R2 U R' U R' U' R U' R2 D U' R' U R D'", // Ga
    "GRRBOGRGBOBO": "R2 U' R U' R U R' U R2 D' U R U' R' D", // Gb
    "OROGORBBGRGB": "F' U' F R2 u R' U R U' R u' R2", // Gc
    "GBRBGGROBORO": "D' R U R' U' D R2 U' R U' R' U R' U R2", // Rb
  };

  /// Get PLL algorithm for pattern
  static String? getAlgorithm(String pattern) {
    return algorithms[pattern];
  }
}
