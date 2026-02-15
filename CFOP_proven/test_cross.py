#!/usr/bin/env python3
"""Test cross solving specifically"""

from cube import Cube
from solver import Solver
from helper import getScramble

def is_cross_solved(cube):
    """Check if white cross is solved on D face"""
    faces = cube.cube
    # Check D face edges are white
    d_center = faces[4][1][1]  # Should be W
    d_edges_ok = (faces[4][0][1] == "W" and
                 faces[4][1][0] == "W" and
                 faces[4][1][2] == "W" and
                 faces[4][2][1] == "W")

    # Check side edges match their centers
    sides_ok = (faces[0][2][1] == faces[0][1][1] and  # Front
                faces[1][2][1] == faces[1][1][1] and  # Right
                faces[2][2][1] == faces[2][1][1] and  # Back
                faces[3][2][1] == faces[3][1][1])     # Left

    return d_edges_ok and sides_ok

print("Testing cross solver from PyCube-Solver")
print("=" * 50)

successes = 0
failures = 0

for i in range(20):
    cb = Cube()
    scramble = getScramble(15)
    cb.doMoves(scramble)

    solver = Solver(cb)
    solver.optimize = False  # Need to set this
    # Access private method to just solve cross
    solver._Solver__alignFaces()
    solver._Solver__baseCross()

    if is_cross_solved(solver.cube):
        successes += 1
        status = "✓"
    else:
        failures += 1
        status = "✗"
        print(f"Test {i+1}: {status} Scramble: {scramble}")
        print(solver.cube)

print(f"\nResults: {successes}/20 passed, {failures} failed")

if failures == 0:
    print("\n✓ Cross solver works perfectly!")
else:
    print(f"\n✗ Cross solver has issues - {failures} failures")
