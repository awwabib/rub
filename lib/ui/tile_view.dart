import 'package:flutter/material.dart';
import 'theme.dart';

/// Domino tile drawn with real pips. [first] is the top/left half.
class TileView extends StatelessWidget {
  final int first, second;
  final double s; // size of one half (square)
  final bool vertical, highlight, dim;
  const TileView({
    super.key,
    required this.first,
    required this.second,
    required this.s,
    this.vertical = false,
    this.highlight = false,
    this.dim = false,
  });

  @override
  Widget build(BuildContext context) {
    final w = vertical ? s : s * 2;
    final h = vertical ? s * 2 : s;
    final r = BorderRadius.circular(s * 0.18);
    final tile = Container(
      width: w,
      height: h,
      decoration: BoxDecoration(
        borderRadius: r,
        boxShadow: const [
          BoxShadow(color: Color(0x66000000), blurRadius: 4, offset: Offset(1, 3)),
        ],
      ),
      foregroundDecoration: highlight
          ? BoxDecoration(borderRadius: r, border: Border.all(color: Pal.gold, width: 3))
          : null,
      child: CustomPaint(painter: _TilePainter(first, second, s, vertical)),
    );
    return dim ? Opacity(opacity: 0.5, child: tile) : tile;
  }
}

class _TilePainter extends CustomPainter {
  final int a, b;
  final double s;
  final bool vertical;
  _TilePainter(this.a, this.b, this.s, this.vertical);

  static const List<List<Offset>> _layout = [
    [],
    [Offset(.5, .5)],
    [Offset(0, 0), Offset(1, 1)],
    [Offset(0, 0), Offset(.5, .5), Offset(1, 1)],
    [Offset(0, 0), Offset(1, 0), Offset(0, 1), Offset(1, 1)],
    [Offset(0, 0), Offset(1, 0), Offset(.5, .5), Offset(0, 1), Offset(1, 1)],
    [Offset(0, 0), Offset(0, .5), Offset(0, 1), Offset(1, 0), Offset(1, .5), Offset(1, 1)],
  ];

  @override
  void paint(Canvas canvas, Size size) {
    final rr = RRect.fromRectAndRadius(Offset.zero & size, Radius.circular(s * 0.18));
    canvas.drawRRect(rr, Paint()..color = Pal.ivory);
    canvas.drawRRect(
      rr,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1
        ..color = const Color(0xFFBFB59A),
    );
    final line = Paint()
      ..color = const Color(0xFF8A7F66)
      ..strokeWidth = s * 0.05;
    final Rect r1, r2;
    if (vertical) {
      r1 = Rect.fromLTWH(0, 0, s, s);
      r2 = Rect.fromLTWH(0, s, s, s);
      canvas.drawLine(Offset(s * .12, s), Offset(s * .88, s), line);
    } else {
      r1 = Rect.fromLTWH(0, 0, s, s);
      r2 = Rect.fromLTWH(s, 0, s, s);
      canvas.drawLine(Offset(s, s * .12), Offset(s, s * .88), line);
    }
    _pips(canvas, r1, a);
    _pips(canvas, r2, b);
  }

  void _pips(Canvas canvas, Rect r, int v) {
    final inner = r.deflate(s * 0.2);
    final p = Paint()..color = const Color(0xFF111111);
    for (final o in _layout[v]) {
      canvas.drawCircle(
        Offset(inner.left + inner.width * o.dx, inner.top + inner.height * o.dy),
        s * 0.1,
        p,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _TilePainter o) =>
      o.a != a || o.b != b || o.s != s || o.vertical != vertical;
}
