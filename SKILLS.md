# Skills & Learnings (Zip)

This project is a SwiftUI prototype of a grid-based “connect numbers in order and fill every cell” puzzle (inspired by LinkedIn’s Zip).

## SwiftUI UI construction
- **View composition**
  - Built a main screen (`ZipGameView`) and a board renderer (`ZipBoardView`) using nested `VStack`/`HStack` and `GeometryReader`.
- **Adaptive sizing**
  - Derived `cellSize` from available geometry and used it to lay out a square board that scales across devices.
- **Drawing with shapes**
  - Rendered a grid from `Rectangle` cells.
  - Rendered numbered dots using `Circle` + `Text`.
  - Used color fills to represent visited cells and hints.
- **State-driven UI updates**
  - Used `@StateObject` for the game model and `@ObservedObject` for the board.
  - Used `@Published` to trigger updates when path, hint, or puzzle configuration changes.

## Gesture handling & hit testing
- **Drag-to-draw interaction**
  - Used `DragGesture(minimumDistance: 0)` to support both taps and drags.
  - Implemented grid hit-testing by converting drag locations to `(row, col)` using the board origin and cell size.
- **Backtracking behavior**
  - Supported drag backtracking by truncating the path when dragging onto an existing path cell and recomputing derived state.

## Game state modeling
- **Core domain types**
  - `ZipCell` as a hashable coordinate.
  - `ZipPuzzle` as board dimensions plus a mapping of `dotNumber -> cell`.
- **Single source of truth**
  - Centralized rules and state transitions in `ZipGameModel`.
  - Exposed read-only state for rendering (`private(set)` on published properties).

## Rule enforcement (constraints)
- **Adjacency constraint**
  - Moves must be orthogonal (Manhattan distance of 1).
- **No revisiting cells**
  - Disallowed re-entering an unbacktracked cell already in the path.
- **Number ordering constraint**
  - Prevented stepping on future numbered dots early.
  - Tracked `nextRequiredDot` and advanced only when the correct dot is reached.
- **Completion condition**
  - Puzzle is complete when all dots are visited in order and all grid cells are filled.

## Controls & user actions
- **Undo**
  - Removed the last path cell and recomputed `nextRequiredDot`.
- **Clear board**
  - Cleared path/hint while keeping the same number layout.
- **Reset numbers**
  - Re-generated dot locations and cleared the board.
- **Grid size configuration**
  - Added a size control and applied size changes by regenerating a puzzle and clearing state.

## Solvable puzzle generation
- **Guaranteed-solvable layout**
  - Generated a Hamiltonian path that visits every cell exactly once using a deterministic “snake” traversal.
  - Randomized the resulting path with symmetry transforms (rotations, flips) and optional reversal while preserving adjacency.
  - Placed numbers along this path so the puzzle always has a full-coverage solution.

## Practical engineering habits demonstrated
- **Separation of concerns**
  - Kept UI rendering in views and rules/state in the model.
- **Determinism vs. randomness**
  - Used a deterministic construction (Hamiltonian path) then randomized via safe transforms.
- **Incremental delivery**
  - Implemented a playable MVP first, then extended with backtracking, reset/clear, grid resizing, and solvable generation.

## Next skills to add (if continuing)
- **Uniqueness checking**
  - Implement a solver to verify that a number placement yields a unique solution (difficulty control).
- **Puzzle persistence**
  - Seeded RNG + encoded puzzles for repeatable daily puzzles.
- **Accessibility & polish**
  - VoiceOver labels, haptics, animations for success/invalid moves.
- **Testing**
  - Unit tests for adjacency/path rules and generator invariants (coverage + order constraints).
