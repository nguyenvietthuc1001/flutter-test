# Main Screen Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Replace the pre-game setup screen with a compact main screen and modal setup panel that supports independent board rows and columns.

**Architecture:** Keep `CaroGameScreen` as the owner of game configuration and in-game state. When no game is active, it renders a new home view; its **New game** action opens the extracted setup content in a scrollable `showModalBottomSheet`. Represent board dimensions as `boardRows` and `boardColumns`, then use them at every board boundary, render calculation, AI scan, and Online serialization boundary.

**Tech Stack:** Flutter, Material, Supabase Flutter, flutter_test.

## Global Constraints

- Do not change the UI or behavior of the in-game screen or `ProfileScreen`.
- Retain PvP, PvE, Online, side selection, AI difficulty, room creation/joining, and sign-out behavior.
- Each board dimension is an integer from 20 to 50; defaults are 20 rows and 20 columns.
- A win remains five consecutive symbols.
- Do not introduce a database migration; Online board dimensions are inferred from the existing serialized two-dimensional board.

---

### Task 1: Define independent board dimensions and protect rectangular-board logic

**Files:**
- Modify: `lib/main.dart:400-1089, 1880-2320`
- Test: `test/widget_test.dart`

**Interfaces:**
- Consumes: `int boardRows`, `int boardColumns` from `_CaroGameScreenState`.
- Produces: rectangular board creation through `List.generate(boardRows, (_) => List.generate(boardColumns, ...))` and pixel sizes `boardColumns * _cellSize`/`boardRows * _cellSize`.

- [ ] **Step 1: Write a failing widget test for the independent dimension controls**

```dart
testWidgets('setup displays independent board dimensions', (tester) async {
  await tester.pumpWidget(const MaterialApp(home: CaroGameScreen(userEmail: 'a@b.com')));
  expect(find.textContaining('Rộng 20 × Cao 20'), findsOneWidget);
});
```

- [ ] **Step 2: Run the test and confirm it fails before the new copy exists**

Run: `flutter test test/widget_test.dart --plain-name "setup displays independent board dimensions"`

Expected: FAIL because the current UI only renders `Số ô: 20x20`.

- [ ] **Step 3: Replace square-size state and update all loop bounds**

```dart
int boardRows = 20;
int boardColumns = 20;

double get _boardPixelWidth => boardColumns * _cellSize;
double get _boardPixelHeight => boardRows * _cellSize;

List<List<String>> _emptyBoard() =>
    List.generate(boardRows, (_) => List.generate(boardColumns, (_) => ''));
```

Replace each board row bound with `boardRows`, each column bound with `boardColumns`, and each index guard with `nr < boardRows` and `nc < boardColumns`. Use `_boardPixelWidth` and `_boardPixelHeight` for effects and the `SizedBox` around the board rather than calculating `boardSize * _cellSize` inline.

- [ ] **Step 4: Recover Online dimensions from the room board**

```dart
final remoteBoard = _boardFromJson(updated['board'] as List<dynamic>);
boardRows = remoteBoard.length;
boardColumns = remoteBoard.isEmpty ? 0 : remoteBoard.first.length;
board = remoteBoard;
```

Apply the same inference whenever a realtime room update replaces `board`; do not overwrite dimensions with locally selected values for a joining player.

- [ ] **Step 5: Run analysis and the focused test**

Run: `flutter analyze; flutter test test/widget_test.dart --plain-name "setup displays independent board dimensions"`

Expected: analysis exits 0; focused test passes after Task 2 exposes the controls.

- [ ] **Step 6: Commit**

```bash
git add lib/main.dart test/widget_test.dart
git commit -m "feat: support rectangular Caro boards"
```

### Task 2: Build the compact home screen and modal configuration panel

**Files:**
- Modify: `lib/main.dart:1780-2160`
- Test: `test/widget_test.dart`

**Interfaces:**
- Consumes: existing state `gameMode`, `playerSymbol`, `difficulty`, `boardRows`, `boardColumns`, online controllers, `_createRoom`, `_joinRoom`, `_initGame`, and `_signOut`.
- Produces: `_buildHomeScreen()`, `_showGameSetupSheet()`, and setup content reusable inside a modal bottom sheet.

- [ ] **Step 1: Add failing home-screen interaction tests**

```dart
testWidgets('new game opens and closes the setup sheet', (tester) async {
  await tester.pumpWidget(const MaterialApp(home: CaroGameScreen(userEmail: 'a@b.com')));
  await tester.tap(find.text('Chơi mới'));
  await tester.pumpAndSettle();
  expect(find.text('Thiết lập trận đấu'), findsOneWidget);
  await tester.tap(find.byTooltip('Đóng thiết lập'));
  await tester.pumpAndSettle();
  expect(find.text('Thiết lập trận đấu'), findsNothing);
});
```

- [ ] **Step 2: Run the new test and confirm it fails**

Run: `flutter test test/widget_test.dart --plain-name "new game opens and closes the setup sheet"`

Expected: FAIL because no `Chơi mới` action or modal exists.

- [ ] **Step 3: Add the home view and bottom-sheet entry point**

```dart
Widget _buildHomeScreen() => Scaffold(
  body: SafeArea(
    child: Center(
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        const Text('CARO KING'),
        ElevatedButton.icon(
          onPressed: _showGameSetupSheet,
          icon: const Icon(Icons.play_arrow_rounded),
          label: const Text('Chơi mới'),
        ),
        OutlinedButton.icon(
          onPressed: () => Navigator.push(context, MaterialPageRoute(
            builder: (_) => ProfileScreen(userEmail: widget.userEmail),
          )),
          icon: const Icon(Icons.person_outline),
          label: const Text('Profile'),
        ),
      ]),
    ),
  ),
);
```

`_showGameSetupSheet` calls `showModalBottomSheet<void>(context: context, isScrollControlled: true, builder: ...)`; its child uses `DraggableScrollableSheet` and `SingleChildScrollView`. Add an IconButton with tooltip `Đóng thiết lập` that pops the sheet.

- [ ] **Step 4: Move the existing setup controls into the sheet and add two sliders**

```dart
Text('Rộng $boardColumns × Cao $boardRows · ${boardRows * boardColumns} ô'),
Slider(value: boardColumns.toDouble(), min: 20, max: 50, divisions: 30,
  onChanged: (value) => setState(() => boardColumns = value.round())),
Slider(value: boardRows.toDouble(), min: 20, max: 50, divisions: 30,
  onChanged: (value) => setState(() => boardRows = value.round())),
```

Preserve the existing conditional PvE and Online blocks and their callbacks. For local play, set `aiSymbol`, `isGameStarted`, and call `_initGame()` before `Navigator.pop(sheetContext)`. For Online, close the sheet only after `_createRoom` or `_joinRoom` succeeds.

- [ ] **Step 5: Route the idle state to the home screen**

```dart
@override
Widget build(BuildContext context) {
  if (!isGameStarted) return _buildHomeScreen();
  return _buildInGameScreen();
}
```

Move the existing in-game `Scaffold` body into `_buildInGameScreen()` without changing its widgets or callbacks.

- [ ] **Step 6: Run the home-screen tests**

Run: `flutter test test/widget_test.dart --plain-name "new game opens and closes the setup sheet"`

Expected: PASS.

- [ ] **Step 7: Commit**

```bash
git add lib/main.dart test/widget_test.dart
git commit -m "feat: add main screen and game setup sheet"
```

### Task 3: Verify all modes and regression boundaries

**Files:**
- Modify: `test/widget_test.dart`

**Interfaces:**
- Consumes: home screen labels, setup-sheet controls, board dimension state.
- Produces: regression coverage for direct Profile navigation and independent dimensions.

- [ ] **Step 1: Add a Profile navigation test**

```dart
testWidgets('profile is reachable from the home screen', (tester) async {
  await tester.pumpWidget(const MaterialApp(home: CaroGameScreen(userEmail: 'a@b.com')));
  await tester.tap(find.text('Profile'));
  await tester.pumpAndSettle();
  expect(find.byType(ProfileScreen), findsOneWidget);
});
```

- [ ] **Step 2: Run the tests before the final verification**

Run: `flutter test`

Expected: all tests pass.

- [ ] **Step 3: Run static analysis**

Run: `flutter analyze`

Expected: `No issues found!`

- [ ] **Step 4: Perform manual mode checks**

Verify PvP and PvE start with 20 × 20 and a non-square size (for example 30 columns × 20 rows); verify all four AI difficulties render; verify Online create and join preserve board dimensions; and verify Profile and the in-game controls are unchanged.

- [ ] **Step 5: Commit**

```bash
git add test/widget_test.dart
git commit -m "test: cover main screen configuration flow"
```

## Verification Plan

Run `flutter analyze` and `flutter test`. Manually exercise the modes listed in Task 3, including a room created with a non-square board and opened by another client.
