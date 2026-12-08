import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'game_logic.dart';

void main() {
  runApp(const FiveLettersApp());
}

class FiveLettersApp extends StatelessWidget {
  const FiveLettersApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: '5 букв',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        scaffoldBackgroundColor: const Color(0xFFF7F7F8),
        useMaterial3: true,
      ),
      home: const GameScreen(),
    );
  }
}

class GameScreen extends StatefulWidget {
  const GameScreen({super.key});

  @override
  State<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends State<GameScreen> {
  static const int _wordLength = 5;
  static const int _maxAttempts = 5;

  final Random _random = Random();

  List<String> _targetWords = [];
  Set<String> _allowedWords = {};
  bool _isLoading = true;

  String _targetWord = '';
  final List<GuessRow> _guesses = [];
  String _currentInput = '';
  final Map<String, LetterStatus> _keyboardStatuses = {};

  bool _isGameOver = false;
  bool _isWin = false;
  String? _statusMessage;

  static const List<List<String>> _keyboardRows = [
    ['Й', 'Ц', 'У', 'К', 'Е', 'Н', 'Г', 'Ш', 'Щ', 'З', 'Х', 'Ъ'],
    ['Ф', 'Ы', 'В', 'А', 'П', 'Р', 'О', 'Л', 'Д', 'Ж', 'Э'],
    ['Я', 'Ч', 'С', 'М', 'И', 'Т', 'Ь', 'Б', 'Ю'],
  ];

  @override
  void initState() {
    super.initState();
    _loadDictionaries();
  }

  Future<void> _loadDictionaries() async {
    final targetRaw = await rootBundle.loadString('assets/target_words.txt');
    final allowedRaw = await rootBundle.loadString('assets/allowed_words.txt');

    final targets = _parseWords(targetRaw);
    final allowed = _parseWords(allowedRaw);

    setState(() {
      _targetWords = targets;
      _allowedWords = {...targets, ...allowed};
      _isLoading = false;
      _startNewGame();
    });
  }

  List<String> _parseWords(String rawText) {
    return rawText
        .split(RegExp(r'\r?\n'))
        .map(GameLogic.normalize)
        .where((word) => word.length == _wordLength)
        .toList();
  }

  void _startNewGame() {
    if (_targetWords.isEmpty) return;

    setState(() {
      _targetWord = _targetWords[_random.nextInt(_targetWords.length)];
      _guesses.clear();
      _currentInput = '';
      _keyboardStatuses.clear();
      _isGameOver = false;
      _isWin = false;
      _statusMessage = null;
    });
  }

  void _onLetterTap(String letter) {
    if (_isGameOver || _currentInput.length >= _wordLength) return;

    setState(() {
      _currentInput += letter;
      _statusMessage = null;
    });
  }

  void _onBackspaceTap() {
    if (_isGameOver || _currentInput.isEmpty) return;

    setState(() {
      _currentInput = _currentInput.substring(0, _currentInput.length - 1);
      _statusMessage = null;
    });
  }

  void _onSubmitTap() {
    if (_isGameOver) return;

    if (_currentInput.length < _wordLength) {
      setState(() {
        _statusMessage = 'Введите слово из 5 букв';
      });
      return;
    }

    final normalizedGuess = GameLogic.normalize(_currentInput);

    if (!_allowedWords.contains(normalizedGuess)) {
      setState(() {
        _statusMessage = 'Такого слова нет в словаре';
      });
      return;
    }

    final statuses = GameLogic.evaluateGuess(normalizedGuess, _targetWord);

    setState(() {
      _guesses.add(GuessRow(word: normalizedGuess, statuses: statuses));
      GameLogic.updateKeyboardStatuses(
        _keyboardStatuses,
        normalizedGuess,
        statuses,
      );
      _currentInput = '';
      _statusMessage = null;

      if (normalizedGuess == _targetWord) {
        _isGameOver = true;
        _isWin = true;
      } else if (_guesses.length >= _maxAttempts) {
        _isGameOver = true;
        _isWin = false;
      }
    });
  }

  Color _tileBackgroundColor(LetterStatus status) {
    switch (status) {
      case LetterStatus.correct:
        return const Color(0xFF4CAF50); // зелёный
      case LetterStatus.present:
        return const Color(0xFFE6A800); // жёлтый
      case LetterStatus.absent:
        return const Color(0xFF787C7E); // серый
      case LetterStatus.unused:
        return Colors.white;
    }
  }

  Color _keyBackgroundColor(LetterStatus status) {
    switch (status) {
      case LetterStatus.correct:
        return const Color(0xFF4CAF50);
      case LetterStatus.present:
        return const Color(0xFFE6A800);
      case LetterStatus.absent:
        return const Color(0xFF787C7E);
      case LetterStatus.unused:
        return const Color(0xFFD3D6DA);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          '5 БУКВ',
          style: TextStyle(fontWeight: FontWeight.w800, letterSpacing: 2),
        ),
        centerTitle: true,
        backgroundColor: Colors.transparent,
        elevation: 0,
      ),
      body: SafeArea(
        child: Column(
          children: [
            const Spacer(),
            _buildGrid(),
            const SizedBox(height: 16),
            _buildStatusArea(),
            const Spacer(),
            _buildKeyboard(),
            const SizedBox(height: 12),
          ],
        ),
      ),
    );
  }

  Widget _buildGrid() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 340),
        child: Column(
          children: List.generate(_maxAttempts, (rowIndex) {
            return Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(_wordLength, (colIndex) {
                  String letter = '';
                  LetterStatus status = LetterStatus.unused;
                  bool isCurrentRow = rowIndex == _guesses.length;

                  if (rowIndex < _guesses.length) {
                    letter = _guesses[rowIndex].word[colIndex];
                    status = _guesses[rowIndex].statuses[colIndex];
                  } else if (isCurrentRow && colIndex < _currentInput.length) {
                    letter = _currentInput[colIndex];
                  }

                  final isEvaluated = rowIndex < _guesses.length;
                  final bgColor = _tileBackgroundColor(status);
                  final borderColor = isEvaluated
                      ? bgColor
                      : (letter.isNotEmpty
                      ? const Color(0xFF878A8C)
                      : const Color(0xFFD3D6DA));

                  return Expanded(
                    child: AspectRatio(
                      aspectRatio: 1,
                      child: Container(
                        margin: const EdgeInsets.symmetric(horizontal: 4),
                        decoration: BoxDecoration(
                          color: bgColor,
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: borderColor, width: 2),
                        ),
                        alignment: Alignment.center,
                        child: Text(
                          letter,
                          style: TextStyle(
                            fontSize: 28,
                            fontWeight: FontWeight.bold,
                            color: isEvaluated ? Colors.white : Colors.black87,
                          ),
                        ),
                      ),
                    ),
                  );
                }),
              ),
            );
          }),
        ),
      ),
    );
  }

  Widget _buildStatusArea() {
    if (_isGameOver) {
      return Column(
        children: [
          Text(
            _isWin
                ? 'Победа! Слово угадано'
                : 'Попытки закончились. Слово: $_targetWord',
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: Colors.black87,
            ),
          ),
          const SizedBox(height: 10),
          FilledButton(
            onPressed: _startNewGame,
            style: FilledButton.styleFrom(
              backgroundColor: const Color(0xFF4CAF50),
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
            ),
            child: const Text(
              'Начать новую игру',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
            ),
          ),
        ],
      );
    }

    return SizedBox(
      height: 36,
      child: _statusMessage != null
          ? Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
        decoration: BoxDecoration(
          color: Colors.black87,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Text(
          _statusMessage!,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 13,
            fontWeight: FontWeight.w500,
          ),
        ),
      )
          : null,
    );
  }

  Widget _buildKeyboard() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4),
      child: Column(
        children: [
          _buildKeyboardRow(_keyboardRows[0]),
          const SizedBox(height: 6),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: _buildKeyboardRow(_keyboardRows[1]),
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              _buildActionKey(
                label: 'ОК',
                onTap: _onSubmitTap,
                flex: 3,
              ),
              ..._keyboardRows[2].map((letter) => _buildLetterKey(letter, flex: 2)),
              _buildActionKey(
                icon: Icons.backspace_outlined,
                onTap: _onBackspaceTap,
                flex: 3,
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildKeyboardRow(List<String> letters) {
    return Row(
      children: letters.map((letter) => _buildLetterKey(letter)).toList(),
    );
  }

  Widget _buildLetterKey(String letter, {int flex = 1}) {
    final status = _keyboardStatuses[letter] ?? LetterStatus.unused;
    final bgColor = _keyBackgroundColor(status);
    final textColor =
    status == LetterStatus.unused ? Colors.black87 : Colors.white;

    return Expanded(
      flex: flex,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 1.5),
        child: Material(
          color: bgColor,
          borderRadius: BorderRadius.circular(6),
          child: InkWell(
            onTap: () => _onLetterTap(letter),
            borderRadius: BorderRadius.circular(6),
            child: Container(
              height: 46,
              alignment: Alignment.center,
              child: Text(
                letter,
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                  color: textColor,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildActionKey({
    String? label,
    IconData? icon,
    required VoidCallback onTap,
    int flex = 2,
  }) {
    return Expanded(
      flex: flex,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 1.5),
        child: Material(
          color: const Color(0xFFBEC2C7),
          borderRadius: BorderRadius.circular(6),
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(6),
            child: Container(
              height: 46,
              alignment: Alignment.center,
              child: icon != null
                  ? Icon(icon, size: 20, color: Colors.black87)
                  : Text(
                label ?? '',
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.bold,
                  color: Colors.black87,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}