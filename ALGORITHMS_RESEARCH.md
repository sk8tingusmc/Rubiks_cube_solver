# Rubik's Cube Solver - Algorithm Research & Implementation

## Research Summary (January 2026)

### Available Dart/Flutter Packages

After comprehensive research of pub.dev and the Dart ecosystem, **only ONE real Rubik's Cube solving package exists**:

- **cuber** (v0.4.0) - Implements Herbert Kociemba's two-phase algorithm
  - Maintained at: https://github.com/tiagohm/cuber
  - Pub.dev: https://pub.dev/packages/cuber
  - **ALREADY USED IN THIS PROJECT**

No other production-ready Rubik's Cube solver packages exist for Dart/Flutter as of January 2026.

### Cuber Package Analysis

The `cuber` package provides:
- **One algorithm**: Kociemba's two-phase algorithm
- **solve()** method: Returns a single optimal/near-optimal solution (18-25 moves)
- **solveDeeply()** method: Returns a Stream of multiple solutions over time
- **Pattern support**: Can solve transformations between patterns
- **No alternative algorithms**: Only implements Kociemba's method

### Why No Real Alternatives Exist

1. **Kociemba is the standard**: Herbert Kociemba's two-phase algorithm is the industry-standard efficient solver
2. **Other methods are manual**: Methods like CFOP, Roux, and Beginner's Method are human solving techniques, not programmatic algorithms
3. **Implementation complexity**: Other programmatic solvers (like Thistlethwaite's) are extremely complex and haven't been ported to Dart

### What We Removed

**Fake "Beginner Friendly" Algorithm**:
- This was NOT a real algorithm
- It simply expanded R2 notation to R R (two separate R moves)
- Same exact solution as Kociemba, just written differently
- Misleading to users who expected a different solving approach

## Orientation Flipping Investigation

### Current Implementation
- Uses white-on-top (U=white, D=yellow) orientation
- Matches standard WCA color scheme
- Compatible with cuber package's expectations

### Could We Flip Orientation?
Theoretically yes, but:
1. **No benefit**: Kociemba's algorithm is orientation-agnostic
2. **Same result**: Flipping orientation would produce equivalent solutions, just with different face notation
3. **Added complexity**: Would require face remapping logic for no real gain
4. **User confusion**: Standard notation uses white-on-top

**Conclusion**: Not worth implementing. Adds complexity without providing actual alternative algorithms.

## Real Algorithm Alternatives (For Future Implementation)

If you want TRULY different solving algorithms in the future, here are options:

### 1. Layer-by-Layer (Beginner's Method) - ALREADY IMPLEMENTED
- **File**: `lib/domain/algorithms/beginner_solver.dart`
- **Status**: Complete implementation exists
- **Move count**: 80-120 moves (much higher than Kociemba)
- **Pros**: Easy to follow, step-by-step
- **Cons**: Very inefficient, not currently exposed in UI

### 2. Thistlethwaite's Algorithm
- **Complexity**: 52-move maximum guarantee
- **Implementation**: Would require significant development effort
- **Status**: No Dart package exists
- **Recommendation**: Not worth the effort (Kociemba is better)

### 3. CFOP (Fridrich Method)
- **Type**: Human speedcubing method
- **Implementation**: Would require extensive algorithm database
- **Move count**: 50-60 moves for programmatic version
- **Status**: No Dart implementation exists
- **Recommendation**: Primarily for human learning, not programmatic solving

### 4. Multiple Kociemba Solutions (EASY WIN!)
- **Method**: Use cuber's `solveDeeply()` instead of `solve()`
- **Result**: Generate 3-5 different solutions with similar move counts
- **Implementation**: Simple modification to existing code
- **Pros**: Actually provides variety, easy to implement
- **Cons**: Still same algorithm, just different solution paths

## Recommendations

### Immediate Actions Taken
✅ Removed fake "Beginner Friendly" algorithm
✅ Kept only Kociemba (the real algorithm)
✅ Cleaned up SolverType enum
✅ Removed ExpandedSolver class

### Future Enhancement Options

**Option A: Expose Beginner's Method** (EASIEST)
- The implementation already exists in `beginner_solver.dart`
- Just add it to the SolverType enum
- Provides a real alternative (layer-by-layer approach)
- Move count: 80-120 vs Kociemba's 18-22

**Option B: Multiple Kociemba Solutions** (MODERATE)
- Modify to use `solveDeeply()` from cuber package
- Generate 3-5 different solutions
- Label them "Kociemba #1", "Kociemba #2", etc.
- All optimal, just different paths

**Option C: Pattern-based Solving** (ADVANCED)
- Use cuber's pattern transformation features
- Allow solving to specific patterns (checkerboard, etc.)
- Then solve from pattern to solved state
- Novel feature, educational value

## Final Decision

**Current state**: Only Kociemba algorithm (REAL implementation)
**Fake algorithm removed**: "Beginner Friendly" (was just expanded notation)
**Available alternatives**: None in Dart ecosystem beyond what we have
**Best path forward**: Either expose existing Beginner's Method or implement multiple Kociemba solutions

---

## Implementation Notes

### Files Modified
- `lib/domain/algorithms/all_solvers.dart` - Removed fake expanded solver

### Files Available (Not Exposed)
- `lib/domain/algorithms/beginner_solver.dart` - Complete layer-by-layer implementation
- `lib/domain/algorithms/kociemba_solver.dart` - Fallback IDA* implementation (not used)
- `lib/domain/algorithms/cuber_solver.dart` - Current Kociemba wrapper (ACTIVE)

### Current Solver Factory
Only exposes: `SolverType.kociemba`

### To Add Beginner's Method
1. Add to SolverType enum: `beginner('Beginner Method', 'Layer-by-layer approach')`
2. Update solve() switch case to use BeginnerSolver
3. Update moveRange getter to return '80-120' for beginner
4. Test that it produces valid solutions
