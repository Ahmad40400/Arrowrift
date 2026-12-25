import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';

import '../theme/app_theme.dart';
import 'arcade_kit.dart';

// ODD ONE OUT (NEW) - one tile has a slightly different shade. Find it!
class OddOneScreen extends StatefulWidget {
  const OddOneScreen({super.key});

  @override
  State<OddOneScreen> createState() => _OddOneScreenState();
}

class _OddOneScreenState extends State<OddOneScreen>
    with ArcadeRound<OddOneScreen> {
  static const String gameId = 'odd_one';
  static const int _seconds = 20;

  final Random _rnd = Random();
  ArcadePhase _phase = ArcadePhase.intro;
  Timer? _timer;
  int _timeLeft = _seconds;
  int _score = 0;
  int _n = 2;
  int _odd = 0;
  Color _base = Colors.blue;
  Color _oddColor = Colors.lightBlue;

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
    final int n = min(6, 2 + _score ~/ 3);
    final double diff = max(0.05, 0.22 - _score * 0.012);
    final double hue = _rnd.nextDouble() * 360;
    const double sat = 0.65;
    const double light = 0.5;
    final double oddL = (light + (_rnd.nextBool() ? diff : -diff)).clamp(0.2, 0.8).toDouble();
    setState(() {
      _n = n;
      _odd = _rnd.nextInt(n * n);
      _base = HSLColor.fromAHSL(1, hue, sat, light).toColor();
      _oddColor = HSLColor.fromAHSL(1, hue, sat, oddL).toColor();
    });
  }

  void _tap(int i) {
    if (_phase != ArcadePhase.playing) return;
    if (i == _odd) {
      ArcadeFx.good();
      setState(() => _score++);
      _next();
    } else {
      ArcadeFx.bad();
      _setTime(_timeLeft - 2);
    }
  }

  void _finish() {
    if (_phase != ArcadePhase.playing) return;
    _timer?.cancel();
    final int base = _score >= 14
        ? 120
        : _score >= 9
        ? 85
        : _score >= 5
        ? 50
        : 15;
    endRound(
      gameId: gameId,
      seconds: _seconds,
      base: base,
      won: _score >= 5,
      topTier: _score >= 14,
    );
    setState(() => _phase = ArcadePhase.done);
  }

  @override
  Widget build(BuildContext context) {
    final Color c = Colors.deepPurpleAccent;

    final Widget play = Center(
      child: Padding(
        padding: const EdgeInsets.all(20),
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
            const SizedBox(height: 4),
            Text(
              'Wrong tap = -2 seconds',
              style: TextStyle(fontSize: 12, color: AppTheme.dim(54)),
            ),
            const SizedBox(height: 18),
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 380, maxHeight: 380),
              child: AspectRatio(
                aspectRatio: 1,
                child: GridView.count(
                  crossAxisCount: _n,
                  mainAxisSpacing: 6,
                  crossAxisSpacing: 6,
                  physics: const NeverScrollableScrollPhysics(),
                  children: List.generate(_n * _n, (i) {
                    return GestureDetector(
                      onTapDown: (_) => _tap(i),
                      child: Container(
                        decoration: BoxDecoration(
                          color: i == _odd ? _oddColor : _base,
                          borderRadius: BorderRadius.circular(
                            _n >= 5 ? 8 : 14,
                          ),
                        ),
                      ),
                    );
                  }),
                ),
              ),
            ),
          ],
        ),
      ),
    );

    return ArcadeShell(
      title: 'ODD ONE OUT',
      icon: Icons.visibility_rounded,
      color: c,
      howTo: 'One tile has a slightly different shade.\nFind it before time runs out!',
      rewardLine: '20 seconds - 14 correct = top reward',
      phase: _phase,
      hud: '$_timeLeft s',
      play: play,
      stakesTier: stakesTier,
      onTier: (t) => setState(() => stakesTier = t),
      onStart: _start,
      onAgain: () => setState(() => _phase = ArcadePhase.intro),
      doneTitle: 'Time Up!',
      doneLine: 'You spotted $_score odd tiles.',
      baseCoins: baseEarned,
      prize: prizeWon,
      fee: feePaid,
      stakesOn: stakesWasOn,
    );
  }
}
