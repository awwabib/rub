import 'package:flutter/material.dart';

void main() => runApp(const DominoApp());

class Pal {
  static const table = Color(0xFF0F3D2E);
  static const menu = Color(0xFF0A2A20);
  static const gold = Color(0xFFC9A961);
  static const ivory = Color(0xFFF5EFE0);
  static const muted = Color(0xFFB8C2BC);
}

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
        builder: (c, w) => Directionality(textDirection: TextDirection.rtl, child: w!),
        home: const HomeScreen(),
      );
}

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    Widget btn(String label, {bool primary = false}) => SizedBox(
          width: double.infinity,
          height: primary ? 64 : 52,
          child: ElevatedButton(
            onPressed: null, // enabled in the next phases
            style: ElevatedButton.styleFrom(
              disabledBackgroundColor: primary ? Pal.gold.withOpacity(.35) : Pal.menu,
              disabledForegroundColor: primary ? Pal.ivory : Pal.muted,
            ),
            child: Text(label, style: TextStyle(fontSize: primary ? 22 : 18)),
          ),
        );
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Text('DOMINO 101',
                      style: TextStyle(fontSize: 38, fontWeight: FontWeight.bold, color: Pal.gold)),
                  const SizedBox(height: 8),
                  const Text('المرحلة 1: محرك القواعد جاهز ومختبر',
                      style: TextStyle(color: Pal.muted, fontSize: 15)),
                  const SizedBox(height: 32),
                  btn('ابدأ اللعب', primary: true),
                  const SizedBox(height: 12),
                  btn('اللعب عبر Bluetooth'),
                  const SizedBox(height: 12),
                  btn('اللعب عبر Wi-Fi'),
                  const SizedBox(height: 12),
                  btn('القوانين'),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
