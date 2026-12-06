import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:game_core/game_core.dart';
import 'package:sudoku/src/sudoku_bank.dart';
import 'package:sudoku/src/sudoku_logic.dart';
import 'package:sudoku/src/sudoku_screen.dart';
import 'package:sudoku/src/sudoku_source.dart';

void main() {
  test('all offline levels contain distinct playable boards', () {
    for (final level in Difficulty.values) {
      final boards = offlineBoards[level]!;
      expect(boards.map((b) => b.$1).toSet().length, greaterThan(1));
      for (final board in boards) {
        final puzzle = decodeBoard(board.$1, board.$2);
        expect(Sudoku.countSolutions(puzzle.givens), 1);
      }
    }
  });

  testWidgets('restores a board and rearranges its keypad at tablet width',
      (tester) async {
    final store = MemoryGameStorage(namespace: 'sudoku');
    final board = offlineBoards[Difficulty.medium]!.first;
    final puzzle = decodeBoard(board.$1, board.$2);
    await store.putJson('save', {
      'givens': puzzle.givens,
      'current': puzzle.givens,
      'solution': puzzle.solution,
    });
    await tester.binding.setSurfaceSize(const Size(375, 667));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(MaterialApp(
        theme: AppTheme.light(),
        home: SudokuScreen(
            ctx: GameContext(storage: store, settings: const AppSettings()))));
    await tester.pumpAndSettle();
    int columns() =>
        (tester.widgetList<GridView>(find.byType(GridView)).last.gridDelegate
                as SliverGridDelegateWithFixedCrossAxisCount)
            .crossAxisCount;
    expect(columns(), 9);
    await tester.tap(find.byTooltip('暂停'));
    await tester.pump();
    expect(find.text('继续游戏'), findsOneWidget);
    await tester.tap(find.text('继续游戏'));
    await tester.binding.setSurfaceSize(const Size(880, 520));
    await tester.pumpAndSettle();
    expect(columns(), 3);
    expect(find.text('专家'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
  });
}
