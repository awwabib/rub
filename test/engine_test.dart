import 'dart:math';
import 'package:flutter_test/flutter_test.dart';
import 'package:domino101/engine/domino.dart';



void main() {
  test('full set has 28 unique tiles, 0-0 to 6-6', () {
    final s = Tile.fullSet();
    expect(s.length, 28);
    expect(s.toSet().length, 28);
    expect(s.contains(Tile.zeroZero), isTrue);
    expect(s.contains(Tile.sixSix), isTrue);
  });

  test('tile values', () {
    expect(const Tile(6, 5).pips, 11);
    expect(const Tile(4, 3).pips, 7);
    expect(const Tile(2, 1).pips, 3);
    expect(const Tile(6, 6).pips, 12);
  });

  test('solo deal: 7+7 hands, 14 stock, 28 unique, starter has 6-6', () {
    for (var i = 0; i < 50; i++) {
      final r = DominoRound.deal(GameMode.solo, Random(i));
      expect(r.hands.map((h) => h.length), [7, 7]);
      expect(r.stock.length, 14);
      final all = [...r.hands.expand((h) => h), ...r.stock];
      expect(all.toSet().length, 28);
      expect(r.hands[r.currentPlayer].contains(Tile.sixSix), isTrue);
    }
  });

  test('team deal: 4x7, no stock, 28 unique', () {
    final r = DominoRound.deal(GameMode.team, Random(1));
    expect(r.hands.map((h) => h.length), [7, 7, 7, 7]);
    expect(r.stock, isEmpty);
    expect(r.hands.expand((h) => h).toSet().length, 28);
  });

  test('round must open with 6-6, never 0-0', () {
    final r = DominoRound.custom(GameMode.solo, [
      [Tile.sixSix, Tile.zeroZero],
      [const Tile(1, 2)],
    ]);
    expect(r.legalMoves(0).map((m) => m.tile), [Tile.sixSix]);
    expect(() => r.play(0, Tile.zeroZero, Side.left), throwsA(isA<RuleViolation>()));
    r.play(0, Tile.sixSix, Side.left);
    expect(r.board.length, 1);
  });

  test('out of turn and non-matching moves rejected', () {
    final r = DominoRound.custom(GameMode.solo, [
      [Tile.sixSix, const Tile(1, 0)],
      [const Tile(2, 1), const Tile(6, 3)],
    ]);
    expect(() => r.play(1, const Tile(6, 3), Side.left), throwsA(isA<RuleViolation>()));
    r.play(0, Tile.sixSix, Side.left);
    expect(() => r.play(1, const Tile(2, 1), Side.left), throwsA(isA<RuleViolation>()));
    r.play(1, const Tile(6, 3), Side.right);
    expect(r.rightEnd, 3);
    expect(r.leftEnd, 6);
  });

  test('emptied round: 0-0 counts 25 for loser', () {
    final r = DominoRound.custom(GameMode.solo, [
      [Tile.sixSix],
      [Tile.zeroZero, const Tile(2, 1)],
    ]);
    r.play(0, Tile.sixSix, Side.left);
    final res = r.result!;
    expect(res.reason, RoundEnd.emptied);
    expect(res.winnerSide, 0);
    expect(res.loserSide, 1);
    expect(res.pointsAdded, 28);
  });

  test('blocked round: 0-0 counts 0, lowest total wins', () {
    final r = DominoRound.custom(GameMode.solo, [
      [Tile.sixSix, const Tile(1, 0)],
      [const Tile(6, 5), Tile.zeroZero],
    ]);
    r.play(0, Tile.sixSix, Side.left);
    r.play(1, const Tile(6, 5), Side.right);
    final res = r.result!;
    expect(res.reason, RoundEnd.blocked);
    expect(res.sidePips, [1, 0]);
    expect(res.winnerSide, 1);
    expect(res.pointsAdded, 1);
  });

  test('blocked tie adds no points', () {
    final r = DominoRound.custom(GameMode.solo, [
      [Tile.sixSix, const Tile(2, 1)],
      [const Tile(6, 5), const Tile(3, 0)],
    ]);
    r.play(0, Tile.sixSix, Side.left);
    r.play(1, const Tile(6, 5), Side.right);
    final res = r.result!;
    expect(res.isTie, isTrue);
    expect(res.pointsAdded, 0);
    final m = MatchScore();
    m.applyRound(1, res);
    expect(m.scores, [0, 0]);
  });

  test('solo: draw until playable, then pass only when stock empty', () {
    final r = DominoRound.custom(
      GameMode.solo,
      [
        [Tile.sixSix, const Tile(1, 1)],
        [const Tile(2, 0)],
      ],
      stock: [const Tile(6, 3), const Tile(4, 4)],
    );
    r.play(0, Tile.sixSix, Side.left);
    expect(r.canDraw(1), isTrue);
    expect(() => r.pass(1), throwsA(isA<RuleViolation>()));
    expect(r.draw(1), const Tile(4, 4));
    expect(r.legalMoves(1), isEmpty);
    expect(r.draw(1), const Tile(6, 3));
    expect(r.legalMoves(1), isNotEmpty);
    expect(() => r.draw(1), throwsA(isA<RuleViolation>()));
  });

  test('solo: stock exhausted -> pass allowed', () {
    final r = DominoRound.custom(GameMode.solo, [
      [Tile.sixSix, const Tile(6, 1)],
      [const Tile(2, 0), const Tile(3, 3)],
    ]);
    r.play(0, Tile.sixSix, Side.left);
    expect(r.canPass(1), isTrue);
    r.pass(1);
    expect(r.currentPlayer, 0);
  });

  test('team: no drawing, pass allowed, partner tiles excluded', () {
    final r = DominoRound.custom(GameMode.team, [
      [Tile.sixSix],
      [const Tile(6, 1), const Tile(5, 4)],
      [const Tile(3, 2), Tile.zeroZero],
      [const Tile(4, 4)],
    ]);
    r.play(0, Tile.sixSix, Side.left);
    final res = r.result!;
    expect(res.winnerSide, 0);
    expect(res.loserSide, 1);
    expect(res.pointsAdded, 7 + 9 + 8); // P1 + P3 only, not partner P2
  });

  test('team: pass without drawing', () {
    final r = DominoRound.custom(GameMode.team, [
      [Tile.sixSix, const Tile(6, 2)],
      [const Tile(1, 0), const Tile(2, 1)],
      [const Tile(6, 4)],
      [const Tile(3, 3)],
    ]);
    r.play(0, Tile.sixSix, Side.left);
    expect(r.canDraw(1), isFalse);
    r.pass(1);
    expect(r.currentPlayer, 2);
  });

  test('match ends at 101 and rounds count once', () {
    final m = MatchScore();
    const res = RoundResult(
      reason: RoundEnd.emptied, winnerSide: 0, loserSide: 1, emptiedBy: 0,
      sidePips: [0, 60], pointsAdded: 60, tilesLeft: [0, 3]);
    m.applyRound(1, res);
    m.applyRound(1, res);
    expect(m.scores, [0, 60]);
    expect(m.remaining(1), 41);
    expect(m.isOver, isFalse);
    m.applyRound(2, res);
    expect(m.isOver, isTrue);
    expect(m.loserSide, 1);
    expect(m.winnerSide, 0);
  });

  for (final mode in GameMode.values) {
    test('random full matches terminate and stay consistent ($mode)', () {
      final rng = Random(42);
      for (var g = 0; g < 30; g++) {
        final m = MatchScore();
        var id = 0;
        while (!m.isOver) {
          final r = DominoRound.deal(mode, rng);
          var guard = 0;
          while (!r.isOver) {
            expect(guard++ < 500, isTrue);
            final p = r.currentPlayer;
            final moves = r.legalMoves(p);
            if (moves.isNotEmpty) {
              final mv = moves[rng.nextInt(moves.length)];
              r.play(p, mv.tile, mv.side);
            } else if (r.canDraw(p)) {
              r.draw(p);
            } else {
              r.pass(p);
            }
            final total = r.board.length +
                r.hands.fold<int>(0, (a, h) => a + h.length) +
                r.stock.length;
            expect(total, 28);
          }
          m.applyRound(id++, r.result!);
        }
        expect(m.scores.any((s) => s >= 101), isTrue);
      }
    });
  }
}
