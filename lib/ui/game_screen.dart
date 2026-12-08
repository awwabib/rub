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

  // ------------------------------------------------------------------
  // drag state
  final GlobalKey _boardKey = GlobalKey();
  Tile? _drag;
  Side? _hover;
  double _handS = 46;

  Side? _sideAt(Offset feedbackOrigin) {
    final box = _boardKey.currentContext?.findRenderObject() as RenderBox?;
    if (box == null) return null;
    final local = box.globalToLocal(Offset(feedbackOrigin.dx + _handS / 2, feedbackOrigin.dy));
    return local.dx < box.size.width / 2 ? Side.left : Side.right;
  }

  Side? _resolvedSide() {
    final t = _drag;
    if (t == null || _hover == null) return null;
    final sides = c.legalSidesFor(t);
    if (sides.isEmpty) return null;
    if (sides.length == 1) return sides.first;
    return sides.contains(_hover) ? _hover : null;
  }

  Widget _main() {
    final team = widget.mode == GameMode.team;
    return Column(
      children: [
        _topBar(),
        if (team)
          Row(children: [
            Expanded(child: _chip(1)),
            Expanded(child: _chip(2)),
            Expanded(child: _chip(3)),
          ])
        else
          _chip(1),
        Expanded(child: _boardArea()),
        _actions(),
        _hand(),
        const SizedBox(height: 4),
      ],
    );
  }

  Widget _topBar() {
    Widget score(int s) => Expanded(
          child: Container(
            margin: const EdgeInsets.symmetric(horizontal: 3),
            padding: const EdgeInsets.symmetric(vertical: 3, horizontal: 6),
            decoration: BoxDecoration(
              color: Pal.menu,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(c.sideName(s),
                    style: const TextStyle(color: Pal.muted, fontSize: 13)),
                Text('${c.match.scores[s]}/101',
                    style: const TextStyle(
                        color: Pal.ivory, fontSize: 17, fontWeight: FontWeight.bold)),
                Text('باقي ${c.match.remaining(s)}',
                    style: const TextStyle(color: Pal.gold, fontSize: 12)),
              ],
            ),
          ),
        );
    return Container(
      color: const Color(0xFF0A2A20),
      padding: const EdgeInsets.fromLTRB(2, 2, 2, 2),
      child: Row(
        children: [
          IconButton(
            visualDensity: VisualDensity.compact,
            icon: const Icon(Icons.close, color: Pal.muted),
            onPressed: () => Navigator.of(context).pop(),
          ),
          score(0),
          score(1),
        ],
      ),
    );
  }

  Widget _chip(int p) {
    final active = c.phase == Phase.playing && c.round.currentPlayer == p;
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 3, 4, 0),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 3, horizontal: 6),
        decoration: BoxDecoration(
          color: Pal.menu,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: active ? Pal.gold : Colors.transparent, width: 2),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const CircleAvatar(
              radius: 11,
              backgroundColor: Pal.goldSoft,
              child: Icon(Icons.person, size: 15, color: Pal.ivory),
            ),
            const SizedBox(width: 5),
            Flexible(
              child: Text('${c.pName(p)} • ${c.round.hands[p].length}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                      color: Pal.ivory, fontSize: 14, fontWeight: FontWeight.bold)),
            ),
          ],
        ),
      ),
    );
  }

  // ---------------------------- board -------------------------------
  Widget _boardArea() {
    return Container(
      key: _boardKey,
      margin: const EdgeInsets.fromLTRB(3, 4, 3, 2),
      decoration: BoxDecoration(
        color: const Color(0x22000000),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Pal.gold, width: 1),
      ),
      child: DragTarget<Tile>(
        onWillAcceptWithDetails: (d) => c.legalSidesFor(d.data).isNotEmpty,
        onMove: (d) {
          final sd = _sideAt(d.offset);
          if (sd != _hover) setState(() => _hover = sd);
        },
        onLeave: (_) {
          if (_hover != null) setState(() => _hover = null);
        },
        onAcceptWithDetails: (d) {
          final sides = c.legalSidesFor(d.data);
          Side? side;
          if (sides.length == 1) {
            side = sides.first;
          } else {
            side = _sideAt(d.offset);
          }
          setState(() => _hover = null);
          if (side != null && sides.contains(side)) c.playTile(d.data, side);
        },
        builder: (ctx, cand, rej) => LayoutBuilder(builder: (ctx, cons) => _boardContent(cons)),
      ),
    );
  }

  Widget _boardContent(BoxConstraints cons) {
    final W = cons.maxWidth, H = cons.maxHeight;
    final board = c.round.board;
    _Layout lay = _computeLayout(board, 18, W);
    for (final cand in [50.0, 44.0, 38.0, 33.0, 29.0, 25.0, 22.0, 20.0, 18.0]) {
      final l = _computeLayout(board, cand, W);
      if ((l.maxRow - l.minRow + 1) * (2 * cand + 6) <= H - 8) {
        lay = l;
        break;
      }
    }
    final s = lay.s;
    final rowH = 2 * s + 6;
    final yc = H / 2 - (lay.minRow + lay.maxRow) / 2 * rowH;

    final drag = _drag;
    final dragSides = drag == null ? <Side>{} : c.legalSidesFor(drag);
    final resolved = _resolvedSide();
    final myTurn = c.humanTurn;

    final children = <Widget>[];
    for (final it in lay.items) {
      final top = yc + it.row * rowH - it.h / 2;
      final pt = it.pt;
      final Widget view = pt.tile.isDouble
          ? TileView(first: pt.tile.a, second: pt.tile.a, s: s, vertical: true)
          : TileView(
              first: it.flip ? pt.rightPip : pt.leftPip,
              second: it.flip ? pt.leftPip : pt.rightPip,
              s: s);
      children.add(Positioned(
        left: it.left,
        top: top,
        child: TweenAnimationBuilder<double>(
          key: ValueKey(pt.tile.toString()),
          tween: Tween(begin: 0.6, end: 1.0),
          duration: const Duration(milliseconds: 260),
          curve: Curves.easeOutBack,
          builder: (ctx, v, child) => Transform.scale(scale: v, child: child),
          child: view,
        ),
      ));
    }

    for (final g in lay.ghosts) {
      final lit = myTurn && (drag == null ? false : dragSides.contains(g.side));
      final active = resolved == g.side && drag != null;
      final w = g.vertical ? s : 2 * s;
      final h = g.vertical ? 2 * s : s;
      final top = yc + g.row * rowH - h / 2;
      Widget? preview;
      if (active && drag != null) {
        if (drag.isDouble) {
          preview = TileView(first: drag.a, second: drag.a, s: s, vertical: true);
        } else {
          final v = g.endValue;
          final o = drag.other(v);
          preview = TileView(
              first: g.dir > 0 ? v : o, second: g.dir > 0 ? o : v, s: s);
        }
      }
      children.add(Positioned(
        left: g.left,
        top: top,
        child: SizedBox(
          width: w,
          height: h,
          child: Stack(
            clipBehavior: Clip.none,
            alignment: Alignment.center,
            children: [
              Container(
                width: w,
                height: h,
                decoration: BoxDecoration(
                  color: active
                      ? Pal.goldSoft
                      : (lit ? const Color(0x22C9A961) : Colors.transparent),
                  borderRadius: BorderRadius.circular(s * 0.18),
                  border: Border.all(
                    color: (lit || active)
                        ? Pal.gold
                        : (myTurn ? const Color(0xAAC9A961) : const Color(0x44C9A961)),
                    width: active ? 3 : 2,
                  ),
                ),
                child: Center(
                  child: preview != null || g.endValue < 0
                      ? null
                      : Text('${g.endValue}',
                          style: TextStyle(
                              color: Pal.gold,
                              fontSize: s * 0.7,
                              fontWeight: FontWeight.bold)),
                ),
              ),
              if (preview != null) preview,
            ],
          ),
        ),
      ));
    }
    return Stack(clipBehavior: Clip.none, children: children);
  }

  _Layout _computeLayout(List<PlacedTile> board, double s, double W) {
    const m = 6.0, gap = 2.0;
    final cx = W / 2;
    final items = <_Item>[];
    final ghosts = <_Ghost>[];
    var minRow = 0, maxRow = 0;
    void bump(int r) {
      if (r < minRow) minRow = r;
      if (r > maxRow) maxRow = r;
    }

    if (board.isEmpty) {
      ghosts.add(_Ghost(cx - s / 2, 0, 1, Side.left, -1, true));
      return _Layout(s, items, ghosts, 0, 0);
    }
    final ci = board.indexWhere((p) => p.tile == Tile.sixSix);
    items.add(_Item(board[ci], cx - s / 2, 0, s, 2 * s, false));

    double place(_Cur cur, double w, int rowStep) {
      if (cur.dir > 0) {
        if (cur.x + w > W - m) {
          cur.row += rowStep;
          cur.dir = -1;
          cur.x = W - m;
        }
      } else {
        if (cur.x - w < m) {
          cur.row += rowStep;
          cur.dir = 1;
          cur.x = m;
        }
      }
      double left;
      if (cur.dir > 0) {
        left = cur.x;
        cur.x += w + gap;
      } else {
        left = cur.x - w;
        cur.x = left - gap;
      }
      return left;
    }

    final rcur = _Cur(cx + s / 2 + gap, 0, 1);
    for (var i = ci + 1; i < board.length; i++) {
      final t = board[i];
      final w = t.tile.isDouble ? s : 2 * s;
      final tl = place(rcur, w, 1);
      bump(rcur.row);
      items.add(_Item(t, tl, rcur.row, w, t.tile.isDouble ? 2 * s : s,
          rcur.dir < 0));
    }
    final lcur = _Cur(cx - s / 2 - gap, 0, -1);
    for (var i = ci - 1; i >= 0; i--) {
      final t = board[i];
      final w = t.tile.isDouble ? s : 2 * s;
      final lf = place(lcur, w, -1);
      bump(lcur.row);
      items.add(_Item(t, lf, lcur.row, w, t.tile.isDouble ? 2 * s : s,
          lcur.dir > 0));
    }
    final rg = _Cur(rcur.x, rcur.row, rcur.dir);
    final rl = place(rg, 2 * s, 1);
    bump(rg.row);
    ghosts.add(_Ghost(rl, rg.row, rg.dir, Side.right, board.last.rightPip, false));
    final lg = _Cur(lcur.x, lcur.row, lcur.dir);
    final ll = place(lg, 2 * s, -1);
    bump(lg.row);
    ghosts.add(_Ghost(ll, lg.row, lg.dir, Side.left, board.first.leftPip, false));
    return _Layout(s, items, ghosts, minRow, maxRow);
  }

  // ----------------------------- actions ----------------------------
  Widget _gold(String label, VoidCallback onTap) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 6),
        child: ElevatedButton(
          onPressed: onTap,
          style: ElevatedButton.styleFrom(
            backgroundColor: Pal.gold,
            foregroundColor: const Color(0xFF1A1A1A),
            minimumSize: const Size(130, 42),
          ),
          child: Text(label,
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
        ),
      );

  Widget _status(String t) => SizedBox(
        height: 46,
        child: Center(
          child: Text(t,
              style: const TextStyle(
                  color: Pal.ivory, fontSize: 16, fontWeight: FontWeight.w600)),
        ),
      );

  Widget _actions() {
    if (c.phase != Phase.playing) return const SizedBox(height: 46);
    final r = c.round;
    final cur = r.currentPlayer;
    if (cur != 0) return _status('دور ${c.pName(cur)}…  ${c.lastInfo}');
    if (r.board.isEmpty) return _status('دورك: اسحب الحجر 6-6 إلى الطاولة');
    if (r.canDraw(0)) {
      return SizedBox(
        height: 46,
        child: Center(child: _gold('اسحب حجراً (${r.stock.length})', c.humanDraw)),
      );
    }
    if (r.canPass(0)) {
      return SizedBox(
        height: 46,
        child: Center(child: _gold('تمرير الدور', c.humanPass)),
      );
    }
    return _status('دورك: اسحب حجراً إلى أحد الطرفين');
  }

  // ------------------------------ hand ------------------------------
  Widget _hand() {
    final hand = List<Tile>.of(c.round.hands[0])
      ..sort((x, y) => x.a != y.a ? x.a.compareTo(y.a) : x.b.compareTo(y.b));
    final W = MediaQuery.of(context).size.width;
    final n = hand.length < 7 ? 7 : hand.length;
    const gap = 4.0;
    var s = ((W - 12 - (n - 1) * gap) / n).floorToDouble();
    if (s > 60) s = 60;
    if (s < 28) s = 28;
    _handS = s;
    final scroll = (hand.length * (s + gap) + 12) > W;
    final canPlay = c.humanTurn;

    Widget tileWidget(Tile t) {
      final sides = c.legalSidesFor(t);
      final legal = sides.isNotEmpty;
      final view = TileView(
        first: t.a,
        second: t.b,
        s: s,
        vertical: true,
        highlight: legal,
        dim: canPlay && !legal,
      );
      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: gap / 2),
        child: GestureDetector(
          onTap: () => c.onTapTile(t),
          child: Draggable<Tile>(
            data: t,
            maxSimultaneousDrags: legal ? 1 : 0,
            dragAnchorStrategy: (d, ctx, pos) => Offset(s / 2, 2 * s + 14),
            onDragStarted: () => setState(() => _drag = t),
            onDragEnd: (_) => setState(() {
              _drag = null;
              _hover = null;
            }),
            feedback: Material(
              color: Colors.transparent,
              child: TileView(first: t.a, second: t.b, s: s, vertical: true, highlight: true),
            ),
            childWhenDragging: Opacity(opacity: 0.25, child: view),
            child: view,
          ),
        ),
      );
    }

    final row = Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [for (final t in hand) tileWidget(t)],
    );
    return SizedBox(
      height: 2 * s + 12,
      child: Center(
        child: scroll
            ? SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: ConstrainedBox(
                    constraints: BoxConstraints(minWidth: W), child: row))
            : row,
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


class _Cur {
  double x;
  int row;
  int dir;
  _Cur(this.x, this.row, this.dir);
}

class _Item {
  final PlacedTile pt;
  final double left;
  final int row;
  final double w, h;
  final bool flip;
  _Item(this.pt, this.left, this.row, this.w, this.h, this.flip);
}

class _Ghost {
  final double left;
  final int row;
  final int dir;
  final Side side;
  final int endValue;
  final bool vertical;
  _Ghost(this.left, this.row, this.dir, this.side, this.endValue, this.vertical);
}

class _Layout {
  final double s;
  final List<_Item> items;
  final List<_Ghost> ghosts;
  final int minRow, maxRow;
  _Layout(this.s, this.items, this.ghosts, this.minRow, this.maxRow);
}
