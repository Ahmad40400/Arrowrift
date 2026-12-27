import 'dart:math';

import 'package:flutter/material.dart';

import 'app_theme.dart';

ArrowTheme _make(
  String id,
  String name,
  String tagline,
  IconData icon,
  int price,
  Color bg,
  Color bg2,
  Color brand,
  Color accent,
  Color card,
) => ArrowTheme(
  id: id,
  name: name,
  tagline: tagline,
  icon: icon,
  isDark: true,
  bg: bg,
  bg2: bg2,
  brand: brand,
  ink: const Color(0xFFF4F7FF),
  accent: accent,
  card: card,
  cardAlt: Color.lerp(card, brand, 0.18)!,
  line: Color.lerp(card, brand, 0.40)!,
  muted: const Color(0xFFAAB4D4),
  boardBg: Color.lerp(bg, card, 0.6)!,
  boardBorder: accent,
  boardDot: Color.lerp(card, brand, 0.55)!,
  arrowInk: Color.lerp(accent, Colors.white, 0.5)!,
  danger: const Color(0xFFFF5470),
  lockedBg: card,
  lockedText: const Color(0xFF7F89AD),
  pathColor: Color.lerp(card, brand, 0.35)!,
  backdrop: BackdropStyle.none,
  backdropTint: accent,
  swatch: [bg, brand, accent],
  tier: ThemeTier.premium,
  diamondPrice: price,
);

/// Sirf diamonds se milne wali animated themes.
final List<ArrowTheme> diamondThemes = [
  _make(
    'd_aurora',
    'Northern Lights',
    'Slow curtains of polar light.',
    Icons.auto_awesome_rounded,
    1200,
    const Color(0xFF040B1E),
    const Color(0xFF0B2233),
    const Color(0xFF12A594),
    const Color(0xFF7CF5C4),
    const Color(0xFF0F2138),
  ),
  _make(
    'd_abyss',
    'Deep Abyss',
    'Light shafts in the deep ocean.',
    Icons.water_rounded,
    1400,
    const Color(0xFF06374F),
    const Color(0xFF020C1B),
    const Color(0xFF1787C9),
    const Color(0xFF4DE8FF),
    const Color(0xFF0A2A42),
  ),
  _make(
    'd_inferno',
    'Inferno Core',
    'Fine sparks over a molten glow.',
    Icons.local_fire_department_rounded,
    1700,
    const Color(0xFF12060A),
    const Color(0xFF2A0A08),
    const Color(0xFFD9481C),
    const Color(0xFFFFB13D),
    const Color(0xFF2A1114),
  ),
  _make(
    'd_galaxy',
    'Cosmic Galaxy',
    'A slowly turning spiral galaxy.',
    Icons.rocket_launch_rounded,
    2000,
    const Color(0xFF07041A),
    const Color(0xFF190B38),
    const Color(0xFF7B4DFF),
    const Color(0xFFFF7AD9),
    const Color(0xFF1A1138),
  ),
];

/// Chalti hui background. Sirf yahi layer repaint hoti hai.
class LiveBackdrop extends StatefulWidget {
  final ArrowTheme theme;
  const LiveBackdrop({super.key, required this.theme});

  @override
  State<LiveBackdrop> createState() => _LiveBackdropState();
}

class _LiveBackdropState extends State<LiveBackdrop>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 20),
  )..repeat();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => IgnorePointer(
    child: RepaintBoundary(
      child: CustomPaint(
        size: Size.infinite,
        painter: _LivePainter(widget.theme, _c),
      ),
    ),
  );
}

class _LivePainter extends CustomPainter {
  final ArrowTheme t;
  final Animation<double> a;
  _LivePainter(this.t, this.a) : super(repaint: a);

  @override
  void paint(Canvas canvas, Size s) {
    if (s.isEmpty) return;
    final double v = a.value; // 0..1, har 20 second
    const double tau = pi * 2;
    final r = Random(7);
    final p = Paint();

    // Naram gol roshni (blur ke bajaye gradient: halka aur smooth)
    void glow(Offset c, double radius, Color color) {
      canvas.drawCircle(
        c,
        radius,
        Paint()
          ..shader = RadialGradient(colors: [color, color.withOpacity(0)])
              .createShader(Rect.fromCircle(center: c, radius: radius)),
      );
    }

    // Upar se neeche fade hoti patti
    Shader fade(Rect rect, Color color) => LinearGradient(
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
      colors: [color.withOpacity(0), color, color.withOpacity(0)],
      stops: const [0, 0.55, 1],
    ).createShader(rect);

    void stars(int n) {
      for (int i = 0; i < n; i++) {
        final o = Offset(r.nextDouble() * s.width, r.nextDouble() * s.height);
        final tw = (sin(v * tau * (2 + i % 4) + i) + 1) / 2;
        p.color = Colors.white.withOpacity(0.12 + 0.45 * tw);
        canvas.drawCircle(o, 0.4 + r.nextDouble() * 0.8, p);
      }
    }

    switch (t.id) {
      case 'd_aurora':
        stars(90);
        for (int k = 0; k < 2; k++) {
          for (double x = 0; x <= s.width; x += 5) {
            final u = x / s.width * tau;
            final wave =
                sin(u * 1.3 + v * tau + k * 2) +
                0.5 * sin(u * 3.1 - v * tau * 2 + k);
            final top = s.height * (0.06 + k * 0.14) + wave * s.height * 0.05;
            final h =
                s.height * (0.22 + 0.08 * sin(u * 5 + v * tau * 3 + k * 4));
            final rect = Rect.fromLTWH(x, top, 6, h);
            canvas.drawRect(
              rect,
              Paint()
                ..shader = fade(
                  rect,
                  (k == 0 ? t.accent : t.brand).withOpacity(
                    0.16 + 0.08 * sin(u * 4 + v * tau * 2),
                  ),
                ),
            );
          }
        }
      case 'd_abyss':
        for (int k = 0; k < 6; k++) {
          final x = s.width * (k / 5) + sin(v * tau + k * 1.7) * 30;
          final shaft = Path()
            ..moveTo(x - 6, 0)
            ..lineTo(x + 14, 0)
            ..lineTo(x - 30, s.height * 0.85)
            ..lineTo(x - 100, s.height * 0.85)
            ..close();
          canvas.drawPath(
            shaft,
            Paint()
              ..shader = LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [t.accent.withOpacity(0.11), t.accent.withOpacity(0)],
              ).createShader(Offset.zero & s),
          );
        }
        for (int i = 0; i < 90; i++) {
          final depth = 0.3 + r.nextDouble() * 0.7;
          final x = r.nextDouble() * s.width + sin(v * tau * 2 + i) * 9 * depth;
          final y = s.height * ((r.nextDouble() - v) % 1.0);
          p.color = t.accent.withOpacity(0.10 + 0.35 * depth * depth);
          canvas.drawCircle(Offset(x, y), 0.5 + depth * 1.2, p);
        }
      case 'd_inferno':
        final breathe = (sin(v * tau * 3) + 1) / 2;
        final base = Offset.zero & s;
        canvas.drawRect(
          base,
          Paint()
            ..shader = LinearGradient(
              begin: Alignment.bottomCenter,
              end: Alignment.center,
              colors: [
                t.brand.withOpacity(0.38 + 0.12 * breathe),
                t.brand.withOpacity(0),
              ],
            ).createShader(base),
        );
        for (int i = 0; i < 70; i++) {
          final x0 = r.nextDouble() * s.width;
          final q = (r.nextDouble() + v * (2 + i % 4)) % 1.0;
          final head = Offset(
            x0 + sin(q * 9 + i) * 12,
            s.height * (1.02 - q * 0.9),
          );
          canvas.drawLine(
            head,
            head + Offset(-cos(q * 9 + i) * 2, 3 + r.nextDouble() * 6),
            Paint()
              ..strokeCap = StrokeCap.round
              ..strokeWidth = 0.8 + r.nextDouble()
              ..color = Color.lerp(
                t.accent,
                t.brand,
                q,
              )!.withOpacity((1 - q) * 0.85),
          );
        }
      case 'd_galaxy':
        stars(110);
        final c = Offset(s.width * 0.5, s.height * 0.36);
        final size = min(s.width, s.height);
        glow(
          c + Offset(-size * 0.25, -size * 0.1),
          size * 0.55,
          t.brand.withOpacity(0.20),
        );
        glow(
          c + Offset(size * 0.3, size * 0.15),
          size * 0.45,
          t.accent.withOpacity(0.12),
        );
        // 3 arms: 1/3 chakkar ke baad pattern wahi, is liye loop smooth
        for (int i = 0; i < 540; i++) {
          final n = i ~/ 3;
          final f = n / 180;
          final j = Random(n * 31 + 5);
          final d = f * size * 0.62 + (j.nextDouble() - 0.5) * 16;
          final ang =
              (i % 3) * tau / 3 +
              f * 4.2 +
              (j.nextDouble() - 0.5) * 0.5 +
              v * tau / 3;
          p.color = Color.lerp(
            Colors.white,
            f < 0.5 ? t.accent : t.brand,
            f,
          )!.withOpacity(0.8 - 0.6 * f);
          canvas.drawCircle(
            c + Offset(cos(ang) * d, sin(ang) * d * 0.48),
            0.4 + j.nextDouble(),
            p,
          );
        }
        glow(c, size * 0.14, Colors.white.withOpacity(0.55));
    }
  }

  @override
  bool shouldRepaint(covariant _LivePainter old) => old.t.id != t.id;
}
