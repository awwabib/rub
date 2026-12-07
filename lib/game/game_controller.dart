import 'dart:async';
import 'dart:math';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import '../engine/domino.dart';

enum Phase { playing, roundOver, matchOver }

/// Drives one match against computer players. Player 0 is the human.
class GameController extends ChangeNotifier {
  final GameMode mode;
  final Random _rng = Random();
  late MatchScore match;
  late DominoRound round;
  int roundId = 0;
  List<int> prevScores = [0, 0];
  Phase phase = Phase.playing;
  Tile? selected;
  String lastInfo = '';
  Timer? _timer;
  bool _disposed = false;

  GameController(this.mode) {
    match = MatchScore();
    _startRound();
  }

  String pName(int p) => mode == GameMode.solo
      ? (p == 0 ? 'أنت' : 'الخصم')
      : const ['أنت', 'الخصم ١', 'شريكك', 'الخصم ٢'][p];

  String sideName(int s) => mode == GameMode.solo
      ? (s == 0 ? 'أنت' : 'الخصم')
      : (s == 0 ? 'فريقك' : 'الفريق الخصم');

  bool get humanTurn => phase == Phase.playing && round.currentPlayer == 0;

  void _startRound() {
    roundId++;
    round = DominoRound.deal(mode, _rng);
    phase = Phase.playing;
    selected = null;
    lastInfo = 'بدأت الجولة';
    notifyListeners();
    _schedule();
  }

  void nextRound() {
    if (phase == Phase.roundOver) _startRound();
  }

  void rematch() {
    match = MatchScore();
    roundId = 0;
    prevScores = [0, 0];
    _startRound();
  }

  // ---- human actions ----
  void onTapTile(Tile t) {
    if (!humanTurn) return;
    final moves = round.legalMoves(0).where((m) => m.tile == t).toList();
    if (moves.isEmpty) return;
    if (moves.length == 1) {
      _play(0, moves.first);
      return;
    }
    if (round.leftEnd == round.rightEnd) {
      _play(0, moves.firstWhere((m) => m.side == Side.right));
      return;
    }
    selected = selected == t ? null : t;
    notifyListeners();
  }

  void chooseSide(Side side) {
    final t = selected;
    if (t == null || !humanTurn) return;
    _play(0, Move(t, side));
  }

  void humanDraw() {
    if (!humanTurn || !round.canDraw(0)) return;
    round.draw(0);
    lastInfo = 'سحبت حجراً';
    notifyListeners();
  }

  void humanPass() {
    if (!humanTurn || !round.canPass(0)) return;
    round.pass(0);
    lastInfo = 'أنت: تمرير';
    _afterAction();
  }

  // ---- core ----
  void _play(int p, Move m) {
    round.play(p, m.tile, m.side);
    lastInfo = '${pName(p)}: ${m.tile}';
    HapticFeedback.lightImpact();
    _afterAction();
  }

  void _afterAction() {
    selected = null;
    if (round.isOver) {
      prevScores = List.of(match.scores);
      match.applyRound(roundId, round.result!);
      phase = match.isOver ? Phase.matchOver : Phase.roundOver;
      notifyListeners();
      return;
    }
    notifyListeners();
    _schedule();
  }

  void _schedule() {
    _timer?.cancel();
    if (_disposed || phase != Phase.playing || round.currentPlayer == 0) return;
    _timer = Timer(const Duration(milliseconds: 900), _botStep);
  }

  void _botStep() {
    if (_disposed || phase != Phase.playing) return;
    final p = round.currentPlayer;
    if (p == 0) return;
    final moves = List<Move>.of(round.legalMoves(p));
    if (moves.isNotEmpty) {
      // Heaviest tile first; random among equals.
      moves.shuffle(_rng);
      moves.sort((x, y) => y.tile.pips.compareTo(x.tile.pips));
      _play(p, moves.first);
    } else if (round.canDraw(p)) {
      round.draw(p);
      lastInfo = '${pName(p)}: سحب حجراً';
      notifyListeners();
      _schedule();
    } else {
      round.pass(p);
      lastInfo = '${pName(p)}: تمرير';
      _afterAction();
    }
  }

  @override
  void dispose() {
    _disposed = true;
    _timer?.cancel();
    super.dispose();
  }
}
