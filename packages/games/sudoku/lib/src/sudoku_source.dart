import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'sudoku_bank.dart';
import 'sudoku_logic.dart';

/// Reads the same classic level response as the Sudoku.com game page.
Future<SudokuPuzzle> loadSudoku(Difficulty difficulty, String previous) async {
  final level = difficulty == Difficulty.master ? 'evil' : difficulty.name;
  final client = HttpClient();
  try {
    Future<SudokuPuzzle> fetch() async {
      final request =
          await client.getUrl(Uri.https('sudoku.com', '/api/v2/level/$level'));
      request.headers.set('X-Requested-With', 'XMLHttpRequest');
      final response = await request.close();
      if (response.statusCode != 200) throw const FormatException();
      final data = jsonDecode(await utf8.decoder.bind(response).join());
      if (data is! Map || data['mission'] == previous)
        throw const FormatException();
      return decodeBoard(data['mission'], data['solution']);
    }

    return await fetch().timeout(const Duration(seconds: 5));
  } on Exception {
    final choices =
        offlineBoards[difficulty]!.where((b) => b.$1 != previous).toList();
    final board = choices[Random().nextInt(choices.length)];
    return decodeBoard(board.$1, board.$2);
  } finally {
    client.close(force: true);
  }
}

SudokuPuzzle decodeBoard(Object? mission, Object? answer) {
  if (mission is! String ||
      answer is! String ||
      !RegExp(r'^[0-9]{81}$').hasMatch(mission) ||
      !RegExp(r'^[1-9]{81}$').hasMatch(answer) ||
      !mission.contains('0')) {
    throw const FormatException('Invalid board');
  }
  List<List<int>> grid(String data) => List.generate(
      9, (r) => List.generate(9, (c) => data.codeUnitAt(r * 9 + c) - 48));
  final solution = grid(answer);
  if (!Sudoku.isComplete(solution))
    throw const FormatException('Invalid solution');
  for (var i = 0; i < 81; i++) {
    if (mission[i] != '0' && mission[i] != answer[i])
      throw const FormatException('Invalid given');
  }
  return SudokuPuzzle(givens: grid(mission), solution: solution);
}
