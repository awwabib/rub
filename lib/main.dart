import 'package:flutter/material.dart';
import 'engine/domino.dart';
import 'ui/game_screen.dart';
import 'ui/theme.dart';

void main() => runApp(const DominoApp());

class DominoApp extends StatelessWidget {
  const DominoApp({super.key});
  @override
  Widget build(BuildContext context) => MaterialApp(
        title: 'DOMINO 101',
        debugShowCheckedModeBanner: false,
        theme: ThemeData(
          brightness: Brightness.dark,
          scaffoldBackgroundColor: Pal.table,
          colorScheme: const ColorScheme.dark(primary: Pal.gold),
        ),
        builder: (c, w) =>
            Directionality(textDirection: TextDirection.rtl, child: w!),
        home: const HomeScreen(),
      );
}

Widget menuButton(String label, VoidCallback? onTap,
    {bool primary = false, String? sub}) {
  return SizedBox(
    width: double.infinity,
    height: primary ? 68 : 56,
    child: ElevatedButton(
      onPressed: onTap,
      style: ElevatedButton.styleFrom(
        backgroundColor: primary ? Pal.gold : Pal.menu,
        foregroundColor: primary ? const Color(0xFF1A1A1A) : Pal.ivory,
        disabledBackgroundColor: Pal.menu,
        disabledForegroundColor: Pal.muted,
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(label,
              style: TextStyle(
                  fontSize: primary ? 24 : 18, fontWeight: FontWeight.bold)),
          if (sub != null)
            Text(sub, style: const TextStyle(fontSize: 12, color: Pal.muted)),
        ],
      ),
    ),
  );
}

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Column(
                children: [
                  const Text('DOMINO 101',
                      style: TextStyle(
                          fontSize: 40, fontWeight: FontWeight.bold, color: Pal.gold)),
                  const SizedBox(height: 28),
                  menuButton(
                    'ابدأ اللعب',
                    () => Navigator.of(context).push(
                        MaterialPageRoute(builder: (_) => const ModeScreen())),
                    primary: true,
                  ),
                  const SizedBox(height: 12),
                  menuButton('اللعب عبر Bluetooth', null, sub: 'قريباً'),
                  const SizedBox(height: 12),
                  menuButton('اللعب عبر Wi-Fi', null, sub: 'قريباً'),
                  const SizedBox(height: 12),
                  menuButton(
                    'القوانين',
                    () => Navigator.of(context).push(
                        MaterialPageRoute(builder: (_) => const RulesScreen())),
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

class ModeScreen extends StatelessWidget {
  const ModeScreen({super.key});

  void _go(BuildContext context, GameMode m) => Navigator.of(context)
      .push(MaterialPageRoute(builder: (_) => GameScreen(mode: m)));

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
          title: const Text('اختر النمط'), backgroundColor: Pal.menu),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                menuButton('1 ضد 1', () => _go(context, GameMode.solo),
                    primary: true, sub: 'ضد الكمبيوتر'),
                const SizedBox(height: 16),
                menuButton('2 ضد 2', () => _go(context, GameMode.team),
                    primary: true, sub: 'أنت وشريكك ضد فريقين من الكمبيوتر'),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class RulesScreen extends StatelessWidget {
  const RulesScreen({super.key});
  @override
  Widget build(BuildContext context) {
    const rules = '''
• المجموعة 28 حجراً (0-0 حتى 6-6)، لكل لاعب 7 أحجار.
• 1 ضد 1: يبقى 14 حجراً للسحب. 2 ضد 2: توزَّع كلها ولا يوجد سحب.
• يبدأ صاحب الحجر 6-6 به دائماً.
• يجب أن يطابق أحد طرفي الحجر أحد طرفي السلسلة.
• بلا حجر صالح: في 1 ضد 1 تسحب حتى تجد حجراً أو ينتهي المخزون ثم تمرّر. في 2 ضد 2 تمرّر مباشرة.
• من ينهي أحجاره يفوز بالجولة، وتُضاف نقاط أحجار الخصم المتبقية إلى رصيد الخصم (0-0 تساوي 25).
• القفل: لا أحد يستطيع اللعب. يفوز الأقل مجموعاً، وتُضاف نقاط الخاسر إلى رصيده (0-0 تساوي 0). التعادل بلا نقاط.
• من يصل رصيده إلى 101 أو أكثر يخسر المباراة.''';
    return Scaffold(
      appBar: AppBar(title: const Text('القوانين'), backgroundColor: Pal.menu),
      body: const SingleChildScrollView(
        padding: EdgeInsets.all(20),
        child: Text(rules, style: TextStyle(fontSize: 18, height: 1.7)),
      ),
    );
  }
}
