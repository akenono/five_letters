enum LetterStatus {
  unused,  // ещё не проверялась
  absent,  // серый: буквы нет в слове
  present, // жёлтый: буква есть, но не на своём месте
  correct, // зелёный: буква на своём месте
}

class GuessRow {
  final String word;
  final List<LetterStatus> statuses;

  const GuessRow({
    required this.word,
    required this.statuses,
  });
}

class GameLogic {
  /// Приводит слово к верхнему регистру и объединяет Ё с Е
  static String normalize(String input) {
    return input.trim().toUpperCase().replaceAll('Ё', 'Е');
  }

  /// Двухпроходная проверка слова с корректным учётом повторяющихся букв
  static List<LetterStatus> evaluateGuess(String guess, String target) {
    final g = normalize(guess);
    final t = normalize(target);

    final statuses = List<LetterStatus>.filled(5, LetterStatus.absent);
    final targetChars = t.split('');
    final usedTargetIndices = List<bool>.filled(5, false);

    // 1-й проход: фиксируем точные совпадения (зелёные)
    for (int i = 0; i < 5; i++) {
      if (g[i] == targetChars[i]) {
        statuses[i] = LetterStatus.correct;
        usedTargetIndices[i] = true;
      }
    }

    // 2-й проход: распределяем буквы не на своём месте (жёлтые)
    for (int i = 0; i < 5; i++) {
      if (statuses[i] == LetterStatus.correct) continue;

      for (int j = 0; j < 5; j++) {
        if (!usedTargetIndices[j] && g[i] == targetChars[j]) {
          statuses[i] = LetterStatus.present;
          usedTargetIndices[j] = true;
          break;
        }
      }
    }

    return statuses;
  }

  /// Обновляет цвет клавиш на клавиатуре по правилу: Зелёный > Жёлтый > Серый
  static void updateKeyboardStatuses(
      Map<String, LetterStatus> currentMap,
      String guess,
      List<LetterStatus> rowStatuses,
      ) {
    for (int i = 0; i < 5; i++) {
      final letter = guess[i];
      final newStatus = rowStatuses[i];
      final oldStatus = currentMap[letter] ?? LetterStatus.unused;

      if (_priority(newStatus) > _priority(oldStatus)) {
        currentMap[letter] = newStatus;
      }
    }
  }

  static int _priority(LetterStatus status) {
    switch (status) {
      case LetterStatus.correct:
        return 3;
      case LetterStatus.present:
        return 2;
      case LetterStatus.absent:
        return 1;
      case LetterStatus.unused:
        return 0;
    }
  }
}