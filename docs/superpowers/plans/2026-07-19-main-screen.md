# Caro King Main Screen & Independent Board Sizes Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Replace the existing configuration screen with a beautiful, glowing Main Screen, and add a scrollable match setup bottom sheet supporting independent width and height controls (non-square boards) for PvP, PvE, and Online modes.

**Architecture:** Split the single state `boardSize` into `boardRows` and `boardColumns` across game state initialization, bounds checking, AI evaluation, drawing viewport size, and database mapping. Build a new Main Screen layout (`_buildMainScreen`) and a bottom sheet launcher (`_showSetupBottomSheet`) utilizing `StatefulBuilder` to bridge bottom sheet actions to parent state.

**Tech Stack:** Flutter, Supabase Realtime/Postgres.

## Global Constraints

- Board sizes are dynamically limited to between 20 and 50 ô (cells) for both width and height independently.
- Keep the game rules (5 in a line to win) and styling (Dark/Neon theme) consistent.
- Ensure Online room creation uses host's board dimensions, and joiner resolves dimensions from database board state.
- In-game UI and ProfileScreen must not be structurally changed.

---

### Task 1: Refactor Board Size to Support Rectangular Boards

**Files:**
- Modify: `lib/main.dart`

**Interfaces:**
- Consumes: Existing Caro game codebase, AI methods, and Supabase integration in `lib/main.dart`.
- Produces: State variables `boardRows` and `boardColumns` replacing `boardSize` globally, and rectangular board compatibility.

- [ ] **Step 1: Replace boardSize variable with boardRows and boardColumns**
  Modify the state variables of `_CaroGameScreenState` to:
  ```dart
  int boardRows = 20;
  int boardColumns = 20;
  ```

- [ ] **Step 2: Update board initialization and helper methods**
  Modify `_initGame()` and `_emptyBoard()` to generate rectangular dimensions:
  ```dart
  void _initGame() {
    board = List.generate(boardRows, (_) => List.generate(boardColumns, (_) => ''));
    // ...
  ```
  ```dart
  List<List<String>> _emptyBoard() =>
      List.generate(boardRows, (_) => List.generate(boardColumns, (_) => ''));
  ```

- [ ] **Step 3: Update check win and draw limits**
  Update `_checkWin(int row, int col)` and `_checkDraw()` in `lib/main.dart` to respect both `boardRows` and `boardColumns`:
  ```dart
  bool _checkWin(int row, int col) {
    final p = board[row][col];
    if (p.isEmpty) return false;
    for (var dir in [[0,1],[1,0],[1,1],[1,-1]]) {
      final dr = dir[0], dc = dir[1];
      final line = <List<int>>[[row, col]];
      for (int s = 1; s <= 4; s++) {
        final nr = row + dr*s, nc = col + dc*s;
        if (nr < 0 || nr >= boardRows || nc < 0 || nc >= boardColumns || board[nr][nc] != p) break;
        line.add([nr, nc]);
      }
      for (int s = 1; s <= 4; s++) {
        final nr = row - dr*s, nc = col - dc*s;
        if (nr < 0 || nr >= boardRows || nc < 0 || nc >= boardColumns || board[nr][nc] != p) break;
        line.add([nr, nc]);
      }
      if (line.length >= 5) { winningLine = line; return true; }
    }
    return false;
  }
  ```
  ```dart
  bool _checkDraw() {
    for (int r = 0; r < boardRows; r++) {
      for (int c = 0; c < boardColumns; c++) {
        if (board[r][c].isEmpty) return false;
      }
    }
    return true;
  }
  ```

- [ ] **Step 4: Update AI evaluation functions**
  Update AI methods `_calcBest()`, `_nearMoves()`, `_topMoves(int k)`, and `_evalLine(int row, int col, int dr, int dc, String p)` in `lib/main.dart` to loop over `boardRows` and `boardColumns`, and replace `boardSize~/2` with `boardRows~/2` and `boardColumns~/2`.

- [ ] **Step 5: Update InteractiveViewer sizes and Painters**
  Replace `boardSize * _cellSize` with `boardColumns * _cellSize` for widths and `boardRows * _cellSize` for heights:
  - `_boardPixelWidth => boardColumns * _cellSize;`
  - `_boardPixelHeight => boardRows * _cellSize;`
  - In `InteractiveViewer`'s children:
    ```dart
    SizedBox(
      width: boardColumns * _cellSize,
      height: boardRows * _cellSize,
      child: Stack(children: [
        Column(
          mainAxisSize: MainAxisSize.min,
          children: List.generate(boardRows, (r) => Row(
            mainAxisSize: MainAxisSize.min,
            children: List.generate(boardColumns, (c) {
              // CaroCell ...
            }),
          )),
        ),
    ```

- [ ] **Step 6: Update Online room loading and updates to read rectangular dimensions**
  In `_joinRoom()` and `_handleRemoteUpdate()`, update `boardRows` and `boardColumns` dynamically from the database board array structure:
  ```dart
  final newBoard = _boardFromJson(updated['board'] as List);
  final newRows = newBoard.length;
  final newCols = newBoard.isNotEmpty ? newBoard[0].length : 0;
  // ...
  setState(() {
    boardRows = newRows;
    boardColumns = newCols;
    // ...
  });
  ```

- [ ] **Step 7: Commit changes**
  ```bash
  git add lib/main.dart
  git commit -m "refactor: support rectangular boards using boardRows and boardColumns"
  ```

---

### Task 2: Implement Main Screen (Màn hình chính)

**Files:**
- Modify: `lib/main.dart`

**Interfaces:**
- Consumes: Screen build method in `CaroGameScreen`.
- Produces: A new `_buildMainScreen()` layout shown when `isGameStarted` is false.

- [ ] **Step 1: Create the Main Screen layout widget**
  Define `_buildMainScreen()` with the CARO KING title, tagline, a primary **Chơi mới** button, and shortcuts for **Hồ sơ cá nhân** (opens `ProfileScreen`) and **Đăng xuất** (signs out).
  
- [ ] **Step 2: Update the CaroGameScreen build method**
  Change the conditional view return:
  ```dart
  @override
  Widget build(BuildContext context) {
    if (!isGameStarted) {
      return _buildMainScreen();
    }
    return Scaffold(...);
  }
  ```

- [ ] **Step 3: Commit changes**
  ```bash
  git add lib/main.dart
  git commit -m "feat: implement main menu screen"
  ```

---

### Task 3: Implement Setup Bottom Sheet Panel

**Files:**
- Modify: `lib/main.dart`

**Interfaces:**
- Consumes: Bottom sheet trigger on "Chơi mới" tap.
- Produces: Stateful dialog managing mode configuration and independent Width & Height sliders.

- [ ] **Step 1: Define bottom sheet trigger method**
  Implement `_showSetupBottomSheet()` using `showModalBottomSheet` with `StatefulBuilder`. Include top handle bar, close button, game mode selection cards, double sliders for columns/rows, select symbol cards, and AI difficulty badges.

- [ ] **Step 2: Integrate Online setup inside bottom sheet**
  Create `_buildBottomSheetOnlineSetupSection` inside the bottom sheet builder to allow typing nicknames and room codes, triggering `_createRoom()` and `_joinRoom()`. Upon room creation or successful join, pop the bottom sheet to let the main screen rebuild in game-view.

- [ ] **Step 3: Add click event handler to "Chơi mới" button**
  Bind `_showSetupBottomSheet` to the tap handler of the **Chơi mới** button on the Main Screen.

- [ ] **Step 4: Commit changes**
  ```bash
  git add lib/main.dart
  git commit -m "feat: implement game setup bottom sheet with double sliders"
  ```

---

### Task 4: Implement and Run Widget Tests

**Files:**
- Modify: `test/widget_test.dart`

**Interfaces:**
- Consumes: Flutter Test framework.
- Produces: Automated tests verifying main screen loading, opening the bottom sheet, interacting with sliders, and launching local matches.

- [ ] **Step 1: Add widget tests for the Main Screen and Bottom Sheet flows**
  Add a new test `Caro game main screen and setup sheet test` in `test/widget_test.dart` that initializes `CaroGameScreen` directly, verifies Main Screen UI components, simulates tapping **Chơi mới**, verifies the bottom sheet elements, and triggers **Bắt đầu trận đấu** to transition to the in-game state.

- [ ] **Step 2: Run verification tests**
  Run `flutter test` and check that all tests pass.
  
- [ ] **Step 3: Commit changes**
  ```bash
  git add test/widget_test.dart
  git commit -m "test: add widget tests for main menu and bottom sheet match settings"
  ```

---

## Verification Plan

### Automated Tests
- Run `flutter analyze` to ensure there are no syntax or type analysis errors.
- Run `flutter test` to execute all automated unit and widget tests.

### Manual Verification
1. Login to the application to enter the Main Screen.
2. Verify visual aesthetics: Glowing "CARO KING" text, action card layout, and user email display.
3. Tap "Profile" on the Main Screen; verify `ProfileScreen` opens and works correctly. Return to Main Screen.
4. Tap "Chơi mới" to open the bottom sheet. Confirm you can dismiss the sheet by dragging it down or clicking the close button.
5. In PvP mode settings: Adjust width/height sliders independently and verify the summary text `Rộng X × Cao Y · Z ô` adjusts in real-time. Click "Bắt đầu trận đấu" and ensure the game starts with a non-square board of exactly the chosen size.
6. In PvE mode settings: Verify symbols and difficulties render. Start a match and verify AI moves conform to the rectangular boundaries.
7. In Online mode settings: Verify nickname input field, create room button, and join room inputs. Verify that upon creating or joining a room, the bottom sheet closes and the online match initiates correctly with rectangular board data retrieved from database.
