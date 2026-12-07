import 'package:flutter/material.dart';
import '../engine/domino.dart';
import '../game/game_controller.dart';
import 'theme.dart';
import 'tile_view.dart';

class GameScreen extends StatefulWidget {
  final GameMode mode;
  const GameScreen({super.key, required this.mode});
  @override
  State<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends State<GameScreen> {
  late final GameController c;

  @override
  void initState() {
    super.initState();
    c = GameController(widget.mode);
  }

  @override
  void dispose() {
    c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.ltr,
      child: Scaffold(
        body: SafeArea(
          child: AnimatedBuilder(
            animation: c,
            builder: (ctx, _) => Stack(
              children: [
                _main(),
                if (c.phase != Phase.playing) _overlay(),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _main() {
    final team = widget.mode == GameMode.team;
    return Column(
      children: [
        _topBar(),
        if (team) _chip(2) else _chip(1),
        Expanded(
          child: team
              ? Row(
                  children: [
                    const SizedBox(width: 6),
                    _chip(1),
                    Expanded(child: _board()),
                    _chip(3),
                    const SizedBox(width: 6),
                  ],
                )
              : _board(),
        ),
        _info(),
        _actions(),
        _hand(),
        const SizedBox(height: 6),
      ],
    );
  }

  Widget _topBar() {
    Widget score(int s) => Expanded(
          child: Container(
            margin: const EdgeInsets.symmetric(horizontal: 3),
            padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 6),
            decoration: BoxDecoration(
              color: Pal.menu,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Column(
              children: [
                Text(c.sideName(s),
                    style: const TextStyle(color: Pal.muted, fontSize: 13)),
                Text('${c.match.scores[s]} / 101',
                    style: const TextStyle(
                        color: Pal.ivory, fontSize: 18, fontWeight: FontWeight.bold)),
                Text('باقي ${c.match.remaining(s)}',
                    style: const TextStyle(color: Pal.gold, fontSize: 12)),
              ],
            ),
          ),
        );
    return Container(
      color: const Color(0xFF0A2A20),
      padding: const EdgeInsets.fromLTRB(4, 6, 4, 6),
      child: Row(
        children: [
          IconButton(
            icon: const Icon(Icons.close, color: Pal.muted),
            onPressed: () => Navigator.of(context).pop(),
          ),
          score(0),
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 4),
            child: Text('DOMINO\n101',
                textAlign: TextAlign.center,
                style: TextStyle(
                    color: Pal.gold, fontSize: 13, fontWeight: FontWeight.bold)),
          ),
          score(1),
        ],
      ),
    );
  }

  Widget _chip(int p) {
    final active = c.phase == Phase.playing && c.round.currentPlayer == p;
    return Padding(
      padding: const EdgeInsets.all(4),
      child: Container(
        width: 84,
        padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 4),
        decoration: BoxDecoration(
          color: Pal.menu,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: active ? Pal.gold : Colors.transparent, width: 2),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const CircleAvatar(
              radius: 15,
              backgroundColor: Pal.goldSoft,
              child: Icon(Icons.person, size: 20, color: Pal.ivory),
            ),
            const SizedBox(height: 3),
            Text(c.pName(p),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                    color: Pal.ivory, fontSize: 14, fontWeight: FontWeight.bold)),
            Text('الأحجار: ${c.round.hands[p].length}',
                style: const TextStyle(color: Pal.muted, fontSize: 12)),
          ],
        ),
      ),
    );
  }

  Widget _board() {
    return LayoutBuilder(builder: (ctx, cons) {
      final tiles = c.round.board;
      if (tiles.isEmpty) {
        return const Center(
          child: Text('الجولة تبدأ بالحجر 6-6',
              style: TextStyle(color: Pal.muted, fontSize: 18)),
        );
      }
      var units = 0.0;
      for (final t in tiles) {
        units += t.tile.isDouble ? 1 : 2;
      }
      var s = 22.0;
      for (final cand in [44.0, 38.0, 32.0, 27.0, 22.0]) {
        final rows = (units * cand / (cons.maxWidth - 16) * 1.15).ceil();
        if (rows * (2 * cand + 6) <= cons.maxHeight) {
          s = cand;
          break;
        }
      }
      return Container(
        margin: const EdgeInsets.all(6),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: Pal.gold, width: 1),
        ),
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(8),
            child: Wrap(
              alignment: WrapAlignment.center,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 2,
              runSpacing: 4,
              children: [for (final pt in tiles) _placed(pt, s)],
            ),
          ),
        ),
      );
    });
  }

  Widget _placed(PlacedTile pt, double s) {
    final view = pt.tile.isDouble
        ? TileView(first: pt.tile.a, second: pt.tile.a, s: s, vertical: true)
        : TileView(first: pt.leftPip, second: pt.rightPip, s: s);
    return TweenAnimationBuilder<double>(
      key: ValueKey(pt.tile.toString()),
      tween: Tween(begin: 0.6, end: 1.0),
      duration: const Duration(milliseconds: 280),
      curve: Curves.easeOutBack,
      builder: (ctx, v, child) => Transform.scale(scale: v, child: child),
      child: view,
    );
  }

  Widget _info() {
    final r = c.round;
    final ends = r.board.isEmpty ? '' : 'الطرفان: ${r.leftEnd} | ${r.rightEnd}   •   ';
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Text('$ends${c.lastInfo}',
          style: const TextStyle(color: Pal.muted, fontSize: 13)),
    );
  }

  Widget _gold(String label, VoidCallback onTap) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 6),
        child: ElevatedButton(
          onPressed: onTap,
          style: ElevatedButton.styleFrom(
            backgroundColor: Pal.gold,
            foregroundColor: const Color(0xFF1A1A1A),
            minimumSize: const Size(130, 46),
          ),
          child: Text(label,
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
        ),
      );

  Widget _status(String t) => SizedBox(
        height: 52,
        child: Center(
          child: Text(t,
              style: const TextStyle(
                  color: Pal.ivory, fontSize: 17, fontWeight: FontWeight.w600)),
        ),
      );

  Widget _actions() {
    if (c.phase != Phase.playing) return const SizedBox(height: 52);
    final r = c.round;
    final cur = r.currentPlayer;
    if (cur != 0) return _status('دور ${c.pName(cur)}…');
    if (r.board.isEmpty) return _status('دورك: العب الحجر 6-6');
    if (r.canDraw(0)) {
      return SizedBox(
        height: 52,
        child: Center(
          child: _gold('اسحب حجراً (${r.stock.length})', c.humanDraw),
        ),
      );
    }
    if (r.canPass(0)) {
      return SizedBox(
        height: 52,
        child: Center(child: _gold('تمرير الدور', c.humanPass)),
      );
    }
    if (c.selected != null) {
      return SizedBox(
        height: 52,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            _gold('الطرف الأيسر (${r.leftEnd})', () => c.chooseSide(Side.left)),
            _gold('الطرف الأيمن (${r.rightEnd})', () => c.chooseSide(Side.right)),
          ],
        ),
      );
    }
    return _status('دورك: اختر حجراً');
  }

  Widget _hand() {
    final hand = List<Tile>.of(c.round.hands[0])
      ..sort((x, y) => x.a != y.a ? x.a.compareTo(y.a) : x.b.compareTo(y.b));
    final legal = c.humanTurn
        ? c.round.legalMoves(0).map((m) => m.tile).toSet()
        : <Tile>{};
    return SizedBox(
      height: 124,
      child: Center(
        child: ListView(
          shrinkWrap: true,
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 12),
          children: [
            for (final t in hand)
              AnimatedPadding(
                duration: const Duration(milliseconds: 150),
                padding: EdgeInsets.only(right: 8, top: c.selected == t ? 0 : 16),
                child: GestureDetector(
                  onTap: () => c.onTapTile(t),
                  child: TileView(
                    first: t.a,
                    second: t.b,
                    s: 46,
                    vertical: true,
                    highlight: legal.contains(t),
                    dim: c.humanTurn && !legal.contains(t),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _overlay() {
    final res = c.round.result!;
    final matchOver = c.phase == Phase.matchOver;
    String title;
    Color col;
    if (matchOver) {
      final won = c.match.winnerSide == 0;
      title = won ? 'فزت بالمباراة!' : 'خسرت المباراة';
      col = won ? Pal.green : Pal.red;
    } else if (res.isTie) {
      title = 'الجولة تعادل';
      col = Pal.gold;
    } else {
      final won = res.winnerSide == 0;
      title = won ? 'فزت بالجولة' : 'خسرت الجولة';
      col = won ? Pal.green : Pal.red;
    }
    final reason = res.reason == RoundEnd.emptied
        ? '${c.pName(res.emptiedBy!)} أنهى جميع أحجاره'
        : 'اللعبة مقفلة — يفوز الأقل نقاطاً';
    final points = res.loserSide == null
        ? 'لا تُضاف نقاط'
        : 'أُضيفت ${res.pointsAdded} نقطة إلى ${c.sideName(res.loserSide!)}';
    final tt = const TextStyle(color: Pal.ivory, fontSize: 16);
    return Positioned.fill(
      child: Container(
        color: const Color(0xCC000000),
        child: Center(
          child: SingleChildScrollView(
            child: Container(
              margin: const EdgeInsets.all(20),
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: Pal.menu,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: col, width: 2),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(title,
                      style: TextStyle(
                          color: col, fontSize: 28, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 10),
                  Text(reason, style: tt),
                  const SizedBox(height: 6),
                  Text(points, style: tt),
                  const Divider(color: Pal.muted, height: 24),
                  for (var s = 0; s < 2; s++)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 2),
                      child: Text(
                          '${c.sideName(s)}: ${c.prevScores[s]} ← ${c.match.scores[s]}   (باقي ${c.match.remaining(s)})',
                          style: tt),
                    ),
                  const Divider(color: Pal.muted, height: 24),
                  Text(
                    [
                      for (var p = 0; p < c.round.playerCount; p++)
                        '${c.pName(p)}: ${res.tilesLeft[p]}'
                    ].join('   •   '),
                    style: const TextStyle(color: Pal.muted, fontSize: 14),
                  ),
                  if (matchOver)
                    Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: Text(
                          'وصل ${c.sideName(c.match.loserSide!)} إلى 101 فخسر',
                          style: const TextStyle(color: Pal.gold, fontSize: 15)),
                    ),
                  const SizedBox(height: 16),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      _gold(matchOver ? 'مباراة جديدة' : 'الجولة التالية',
                          matchOver ? c.rematch : c.nextRound),
                      _gold('القائمة', () => Navigator.of(context).pop()),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
