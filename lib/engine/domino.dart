import 'dart:math';

/// DOMINO 101 rules engine (pure Dart, no UI, no networking).

enum GameMode { solo, team }

enum Side { left, right }

enum RoundEnd { none, emptied, blocked }

class RuleViolation implements Exception {
  final String message;
  RuleViolation(this.message);
  @override
  String toString() => 'RuleViolation: $message';
}

class Tile {
  final int a, b; // a <= b
  const Tile(int x, int y)
      : a = x < y ? x : y,
        b = x < y ? y : x;

  static const Tile sixSix = Tile(6, 6);
  static const Tile zeroZero = Tile(0, 0);

  int get pips => a + b;
  bool get isDouble => a == b;
  bool matches(int v) => a == v || b == v;
  int other(int v) => a == v ? b : a;

  static List<Tile> fullSet() => [
        for (var i = 0; i <= 6; i++)
          for (var j = i; j <= 6; j++) Tile(i, j),
      ];

  @override
  bool operator ==(Object o) => o is Tile && o.a == a && o.b == b;
  @override
  int get hashCode => a * 7 + b;
  @override
  String toString() => '$a-$b';
}

class PlacedTile {
  final Tile tile;
  final int leftPip; // pip facing the left end of the chain
  final int rightPip; // pip facing the right end of the chain
  final int player;
  const PlacedTile(this.tile, this.leftPip, this.rightPip, this.player);
}

class Move {
  final Tile tile;
  final Side side;
  const Move(this.tile, this.side);
  @override
  String toString() => '$tile@${side.name}';
}

class RoundResult {
  final RoundEnd reason;
  final int? winnerSide;
  final int? loserSide;
  final int? emptiedBy; // player index when reason == emptied
  final List<int> sidePips; // counted pips per side (0/1)
  final int pointsAdded; // added to loser's balance
  final List<int> tilesLeft; // per player
  const RoundResult({
    required this.reason,
    required this.winnerSide,
    required this.loserSide,
    required this.emptiedBy,
    required this.sidePips,
    required this.pointsAdded,
    required this.tilesLeft,
  });
  bool get isTie => reason == RoundEnd.blocked && winnerSide == null;
}

class DominoRound {
  final GameMode mode;
  final List<List<Tile>> hands;
  final List<Tile> stock;
  final List<PlacedTile> board = [];
  int currentPlayer;
  int seq = 0; // increments on every accepted action (idempotency for network)
  Move? lastMove;
  int? lastMover;
  RoundResult? result;

  DominoRound._(this.mode, this.hands, this.stock, this.currentPlayer);

  /// Random deal. Re-deals until a player holds 6-6 (the starter).
  factory DominoRound.deal(GameMode mode, Random rng) {
    while (true) {
      final deck = Tile.fullSet()..shuffle(rng);
      final n = mode == GameMode.solo ? 2 : 4;
      final hands = [for (var i = 0; i < n; i++) deck.sublist(i * 7, i * 7 + 7)];
      final stock = deck.sublist(n * 7);
      final starter = hands.indexWhere((h) => h.contains(Tile.sixSix));
      if (starter >= 0) return DominoRound._(mode, hands, stock, starter);
    }
  }

  /// For tests / host restore: explicit hands.
  factory DominoRound.custom(GameMode mode, List<List<Tile>> hands,
      {List<Tile> stock = const [], int? starter}) {
    final s = starter ?? hands.indexWhere((h) => h.contains(Tile.sixSix));
    return DominoRound._(mode, [for (final h in hands) List.of(h)],
        List.of(stock), s < 0 ? 0 : s);
  }

  int get playerCount => hands.length;
  bool get isOver => result != null;
  int sideOf(int p) => mode == GameMode.solo ? p : p % 2;

  int? get leftEnd => board.isEmpty ? null : board.first.leftPip;
  int? get rightEnd => board.isEmpty ? null : board.last.rightPip;

  List<Move> legalMoves(int p) {
    if (isOver) return const [];
    final hand = hands[p];
    if (board.isEmpty) {
      // Only 6-6 may open the round (never 0-0).
      return hand.contains(Tile.sixSix)
          ? const [Move(Tile.sixSix, Side.left)]
          : const [];
    }
    final moves = <Move>[];
    for (final t in hand) {
      if (t.matches(leftEnd!)) moves.add(Move(t, Side.left));
      if (t.matches(rightEnd!)) moves.add(Move(t, Side.right));
    }
    return moves;
  }

  void _requireTurn(int p) {
    if (isOver) throw RuleViolation('round is over');
    if (p != currentPlayer) throw RuleViolation('not your turn');
  }

  void play(int p, Tile tile, Side side) {
    _requireTurn(p);
    if (!hands[p].contains(tile)) throw RuleViolation('tile not in hand');
    final legal = legalMoves(p).any((m) => m.tile == tile && m.side == side);
    if (!legal) throw RuleViolation('illegal placement');
    hands[p].remove(tile);
    if (board.isEmpty) {
      board.add(PlacedTile(tile, tile.a, tile.b, p));
    } else if (side == Side.left) {
      final out = tile.other(leftEnd!);
      board.insert(0, PlacedTile(tile, out, leftEnd!, p));
    } else {
      final out = tile.other(rightEnd!);
      board.add(PlacedTile(tile, rightEnd!, out, p));
    }
    lastMove = Move(tile, side);
    lastMover = p;
    seq++;
    if (hands[p].isEmpty) {
      _finishEmptied(p);
      return;
    }
    _advance();
    _checkBlocked();
  }

  bool canDraw(int p) =>
      !isOver &&
      mode == GameMode.solo &&
      p == currentPlayer &&
      board.isNotEmpty &&
      legalMoves(p).isEmpty &&
      stock.isNotEmpty;

  Tile draw(int p) {
    _requireTurn(p);
    if (mode != GameMode.solo) throw RuleViolation('no drawing in team mode');
    if (legalMoves(p).isNotEmpty) throw RuleViolation('you have a legal move');
    if (stock.isEmpty) throw RuleViolation('stock is empty');
    final t = stock.removeLast();
    hands[p].add(t);
    seq++;
    return t;
  }

  bool canPass(int p) =>
      !isOver &&
      p == currentPlayer &&
      board.isNotEmpty &&
      legalMoves(p).isEmpty &&
      (mode == GameMode.team || stock.isEmpty);

  void pass(int p) {
    _requireTurn(p);
    if (legalMoves(p).isNotEmpty) throw RuleViolation('you have a legal move');
    if (mode == GameMode.solo && stock.isNotEmpty) {
      throw RuleViolation('must draw from stock');
    }
    seq++;
    _advance();
    _checkBlocked();
  }

  void _advance() => currentPlayer = (currentPlayer + 1) % playerCount;

  void _checkBlocked() {
    if (board.isEmpty || stock.isNotEmpty) return;
    for (var p = 0; p < playerCount; p++) {
      if (legalMoves(p).isNotEmpty) return;
    }
    _finishBlocked();
  }

  int _pipsOf(Iterable<Tile> tiles, {required bool blocked}) {
    var sum = 0;
    for (final t in tiles) {
      if (t == Tile.zeroZero) {
        sum += blocked ? 0 : 25;
      } else {
        sum += t.pips;
      }
    }
    return sum;
  }

  List<int> get _tilesLeft => [for (final h in hands) h.length];

  void _finishEmptied(int p) {
    final win = sideOf(p);
    final lose = 1 - win;
    final pips = [0, 0];
    for (var q = 0; q < playerCount; q++) {
      if (sideOf(q) == lose) pips[lose] += _pipsOf(hands[q], blocked: false);
    }
    result = RoundResult(
      reason: RoundEnd.emptied,
      winnerSide: win,
      loserSide: lose,
      emptiedBy: p,
      sidePips: pips,
      pointsAdded: pips[lose],
      tilesLeft: _tilesLeft,
    );
  }

  void _finishBlocked() {
    final pips = [0, 0];
    for (var q = 0; q < playerCount; q++) {
      pips[sideOf(q)] += _pipsOf(hands[q], blocked: true);
    }
    int? win, lose;
    if (pips[0] < pips[1]) {
      win = 0;
      lose = 1;
    } else if (pips[1] < pips[0]) {
      win = 1;
      lose = 0;
    }
    result = RoundResult(
      reason: RoundEnd.blocked,
      winnerSide: win,
      loserSide: lose,
      emptiedBy: null,
      sidePips: pips,
      pointsAdded: lose == null ? 0 : pips[lose],
      tilesLeft: _tilesLeft,
    );
  }
}

/// Cumulative match score. Reaching [target] or more LOSES the match.
class MatchScore {
  final int target;
  final List<int> scores = [0, 0];
  final Set<int> _applied = {};
  int? loserSide;

  MatchScore({this.target = 101});

  bool get isOver => loserSide != null;
  int? get winnerSide => loserSide == null ? null : 1 - loserSide!;
  int remaining(int side) => max(0, target - scores[side]);

  /// Applies a finished round exactly once per [roundId].
  void applyRound(int roundId, RoundResult r) {
    if (_applied.contains(roundId)) return; // never count twice
    _applied.add(roundId);
    if (r.loserSide != null) scores[r.loserSide!] += r.pointsAdded;
    for (var s = 0; s < 2; s++) {
      if (scores[s] >= target) loserSide = s;
    }
  }
}
