import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';

import '../theme/app_theme.dart';
import 'arcade_kit.dart';

// ARROW SWIPE (NEW) - swipe in the direction the arrow points.
// Red arrows are REVERSE arrows: swipe the opposite way!
class ArrowSwipeScreen extends StatefulWidget {
  const ArrowSwipeScreen({super.key});

  @override
  State<ArrowSwipeScreen> createState() => _ArrowSwipeScreenState();
}

class _ArrowSwipeScreenState extends State<ArrowSwipeScreen>
    with ArcadeRound<ArrowSwipeScreen> {
  static const String gameId = 'arrow_swipe';
  static const int _seconds = 20;

  final Random _rnd = Random();
  ArcadePhase _phase = ArcadePhase.intro;
  Timer? _timer;
  int _timeLeft = _seconds;
  int _score = 0;
  int _dir = 0; // 0 up, 1 right, 2 down, 3 left
  bool _reverse = false;
  int _flash = 0; // 0 none, 1 good, 2 bad
  Offset _drag = Offset.zero;

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _start() {
    if (!beginRound()) return;
    setState(() {
      _phase = ArcadePhase.playing;
      _score = 0;
      _timeLeft = _seconds;
      _flash = 0;
    });
    _next();
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      _setTime(_timeLeft - 1);
    });
  }

  void _setTime(int t) {
    if (_phase != ArcadePhase.playing) return;
    setState(() => _timeLeft = max(0, t));
    if (_timeLeft <= 0) _finish();
  }

  void _next() {
    int d;
    do {
      d = _rnd.nextInt(4);
    } while (d == _dir && _score > 0 && _rnd.nextBool());
    setState(() {
      _dir = d;
      _reverse = _score >= 6 && _rnd.nextDouble() < 0.3;
    });
  }

  void _onSwipeEnd() {
    if (_phase != ArcadePhase.playing) return;
    if (_drag.distance < 36) return;
    final int got = _drag.dx.abs() > _drag.dy.abs()
        ? (_drag.dx > 0 ? 1 : 3)
        : (_drag.dy > 0 ? 2 : 0);
    final int want = _reverse ? (_dir + 2) % 4 : _dir;
    if (got == want) {
      ArcadeFx.good();
      setState(() {
        _score++;
        _flash = 1;
      });
      _next();
    } else {
      ArcadeFx.bad();
      setState(() => _flash = 2);
      _setTime(_timeLeft - 1);
      if (_phase == ArcadePhase.playing) _next();
    }
    Future.delayed(const Duration(milliseconds: 160), () {
      if (mounted) setState(() => _flash = 0);
    });
  }

  void _finish() {
    if (_phase != ArcadePhase.playing) return;
    _timer?.cancel();
    final int base = _score >= 20
        ? 130
        : _score >= 14
        ? 90
        : _score >= 8
        ? 55
        : 15;
    endRound(
      gameId: gameId,
      seconds: _seconds,
      base: base,
      won: _score >= 8,
      topTier: _score >= 20,
    );
    setState(() => _phase = ArcadePhase.done);
  }

  void _again() => setState(() {
    _phase = ArcadePhase.intro;
  });

  @override
  Widget build(BuildContext context) {
    final Color c = Colors.cyanAccent.shade700;
    final Color arrowColor = _reverse ? Colors.redAccent : c;
    final Color border = _flash == 1
        ? Colors.green
        : _flash == 2
        ? Colors.redAccent
        : arrowColor.withOpacity(0.25);

    final Widget play = GestureDetector(
      behavior: HitTestBehavior.opaque,
      onPanStart: (_) => _drag = Offset.zero,
      onPanUpdate: (d) => _drag += d.delta,
      onPanEnd: (_) => _onSwipeEnd(),
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'Score: $_score',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: AppTheme.ink,
              ),
            ),
            const SizedBox(height: 24),
            AnimatedContainer(
              duration: const Duration(milliseconds: 120),
              width: 230,
              height: 230,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: arrowColor.withOpacity(0.12),
                border: Border.all(color: border, width: 4),
              ),
              child: Transform.rotate(
                angle: _dir * pi / 2,
                child: Icon(
                  Icons.arrow_upward_rounded,
                  size: 140,
                  color: arrowColor,
                ),
              ),
            ),
            const SizedBox(height: 24),
            Text(
              _reverse ? 'SWIPE THE OPPOSITE WAY!' : 'SWIPE THIS WAY',
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w900,
                letterSpacing: 1.2,
                color: arrowColor,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              'Swipe anywhere on the screen',
              style: TextStyle(fontSize: 12, color: AppTheme.dim(54)),
            ),
          ],
        ),
      ),
    );

    return ArcadeShell(
      title: 'ARROW SWIPE',
      icon: Icons.swipe_rounded,
      color: c,
      howTo: 'Swipe the way the arrow points.\nRed arrows = swipe the opposite way!',
      rewardLine: '20 seconds - 20 swipes = top reward',
      phase: _phase,
      hud: '$_timeLeft s',
      play: play,
      stakesTier: stakesTier,
      onTier: (t) => setState(() => stakesTier = t),
      onStart: _start,
      onAgain: _again,
      doneTitle: 'Time Up!',
      doneLine: 'You swiped $_score arrows.',
      baseCoins: baseEarned,
      prize: prizeWon,
      fee: feePaid,
      stakesOn: stakesWasOn,
    );
  }
}
