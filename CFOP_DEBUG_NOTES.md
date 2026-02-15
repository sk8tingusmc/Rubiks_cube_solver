# CFOP Solver Debug Notes

## Current Status (2026-01-17)

### Working
- **Cross**: Solves correctly (9 moves)
- **F2L**: Solves correctly (49-101 moves) - all 4 slots verified
- **OLL**: Solves correctly (64 moves) - top face all yellow

### Failing
- **PLL**: Not converging (91+ moves, still scrambled)
  - Corners end up on wrong faces (180° off)
  - Edges not cycling correctly

## Root Cause Analysis

The PLL algorithms may not work with CFCubeModel's coordinate system. The U move direction was already proven to be counterclockwise from above (opposite of standard notation), which required fixing F2L.

PLL algorithms like T-perm and U-perms may have similar issues.

## Next Steps

### Option 1: Fix PLL for CFCubeModel
1. Run `test/pll_algorithm_test.dart` to verify algorithms
2. If T-perm doesn't restore after 2 applications, algorithms are wrong
3. Find correct algorithm variants empirically (like we did for F2L)

### Option 2: Use Standard CubeModel Instead
If CFCubeModel's x2 rotation causes too many algorithm translation issues:

1. **Rewrite CFOP to use standard CubeModel** (white on U, yellow on D)
2. Apply x2 rotation only for display purposes
3. Standard F2L/OLL/PLL algorithms should work directly

This would require:
- Changing `cfop_solver.dart` to use `CubeModel` instead of `CFCubeModel`
- Translating solutions back for display
- OR just keeping white-on-top internally and rotating view

### Option 3: Fall back to Kociemba
The `cuber` package Kociemba solver already works. CFOP was attempted to provide:
- Step-by-step learning
- Beginner-friendly visualization

If CFOP can't be fixed quickly, Kociemba is the working fallback.

## Key Files

### Solvers
- `lib/domain/algorithms/cfop/f2l_solver.dart` - WORKING
- `lib/domain/algorithms/cfop/oll_solver.dart` - WORKING
- `lib/domain/algorithms/cfop/pll_solver.dart` - BROKEN

### Test Files
- `test/pll_algorithm_test.dart` - Verify PLL algorithms (RUN THIS FIRST)
- `test/cfop_step_debug_test.dart` - Step-by-step debug output
- `test/f2l_insert_debug_test.dart` - F2L algorithm verification

## Verified Algorithm Behaviors

### U Move (in CFCubeModel)
- Cycles: UBR → UFR → UFL → UBL → UBR (counterclockwise from above)
- This is OPPOSITE of standard cube notation

### F2L Verified Algorithms
After `R U' R'` extraction from solved:
- Corner at UFR (orange on U, green on F, white on R)
- Edge at UB (green on U, orange on B)
- `R U R'` re-inserts correctly

### OLL Algorithms
- `F R U R' U' F'` - Edge orientation (verified working)
- `R U R' U R U2 R'` - Sune (verified working)
- `R U2 R' U' R U' R'` - Anti-Sune (verified working)

### PLL Algorithms (NEED VERIFICATION)
- T-perm: `R U R' U' R' F R2 U' R' U' R U R' F'`
- Ua-perm: `R U' R U R U R U' R' U' R2`
- Ub-perm: `R2 U R U R' U' R' U' R' U R'`

Run `flutter test test/pll_algorithm_test.dart` to verify these work.
