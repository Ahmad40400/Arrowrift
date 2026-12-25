import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';

import '../theme/app_theme.dart';
import 'arcade_kit.dart';

// MATH BLITZ (NEW) - is the equation TRUE or FALSE? Decide fast.
class MathBlitzScreen extends StatefulWidget {
  const MathBlitzScreen({super.key});

  @override
  State<MathBlitzScreen> createState() => _MathBlitzScreenState();
}

class _MathBlitzScreenState extends State<MathBlitzScreen>
    with ArcadeRound<MathBlitzScreen> {
  static const String gameId = 'math_blitz';
  static const int _seconds = 20;

  final Random _rnd = Random();
  ArcadePhase _phase = ArcadePhase.intro;
  Timer? _timer;
  int _timeLeft = _seconds;
  int _score = 0;
  String _equation = '';
  bool _isTrue = true;
  int _flash = 0; // 1 good, 2 bad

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
    final int hi = min(9 + _score, 25);
    final List<String> ops = _score >= 4 ? ['+', '-', 'x'] : ['+', '-'];
    final String op = ops[_rnd.nextInt(ops.length)];
    int a = 2 + _rnd.nextInt(hi);
    int b = 2 + _rnd.nextInt(hi);
    if (op == 'x') {
      a = 2 + _rnd.nextInt(min(12, 6 + _score ~/ 3));
      b = 2 + _rnd.nextInt(min(12, 6 + _score ~/ 3));
    }
    if (op == '-' && b > a) {
      final int tmp = a;
      a = b;
      b = tmp;
    }
    final int real = op == '+'
        ? a + b
        : op == '-'
        ? a - b
        : a * b;
    final bool truth = _rnd.nextBool();
    int shown = real;
    if (!truth) {
      const List<int> offs = [-3, -2, -1, 1, 2, 3];
      shown = real + offs[_rnd.nextInt(offs.length)];
      if (shown < 0) shown = real + 1;
    }
    setState(() {
      _equation = '$a $op $b = $shown';
      _isTrue = truth;
    });
  }

  void _answer(bool says) {
    if (_phase != ArcadePhase.playing) return;
    if (says == _isTrue) {
      ArcadeFx.good();
      setState(() {
        _score++;
        _flash = 1;
      });
      _next();
    } else {
      ArcadeFx.bad();
      setState(() => _flash = 2);
      _setTime(_timeLeft - 2);
      if (_phase == ArcadePhase.playing) _next();
    }
    Future.delayed(const Duration(milliseconds: 160), () {
      if (mounted) setState(() => _flash = 0);
    });
  }

  void _finish() {
    if (_phase != ArcadePhase.playing) return;
    _timer?.cancel();
    final int base = _score >= 15
        ? 120
        : _score >= 10
        ? 85
        : _score >= 5
        ? 50
        : 15;
    endRound(
      gameId: gameId,
      seconds: _seconds,
      base: base,
      won: _score >= 5,
      topTier: _score >= 15,
    );
    setState(() => _phase = ArcadePhase.done);
  }

  Widget _btn(String label, IconData icon, Color color, bool value) {
    return Expanded(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8),
        child: GestureDetector(
          onTapDown: (_) => _answer(value),
          child: Container(
            height: 120,
            decoration: BoxDecoration(
              color: color.withOpacity(0.16),
              borderRadius: BorderRadius.circular(24),
              border: Border.all(color: color, width: 2.5),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(icon, size: 48, color: color),
                const SizedBox(height: 4),
                Text(
                  label,
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w900,
                    color: color,
                    letterSpacing: 1,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final Color c = Colors.greenAccent.shade700;
    final Color border = _flash == 1
        ? Colors.green
        : _flash == 2
        ? Colors.redAccent
        : c.withOpacity(0.25);

    final Widget play = Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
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
            width: double.infinity,
            padding: const EdgeInsets.symmetric(vertical: 44, horizontal: 12),
            decoration: BoxDecoration(
              color: AppTheme.card,
              borderRadius: BorderRadius.circular(28),
              border: Border.all(color: border, width: 3),
            ),
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                _equation,
                style: TextStyle(
                  fontSize: 46,
                  fontWeight: FontWeight.w900,
                  color: AppTheme.ink,
                ),
              ),
            ),
          ),
          const SizedBox(height: 36),
          Row(
            children: [
              _btn('TRUE', Icons.check_rounded, Colors.green, true),
              _btn('FALSE', Icons.close_rounded, Colors.redAccent, false),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            'Wrong answer = -2 seconds',
            style: TextStyle(fontSize: 12, color: AppTheme.dim(54)),
          ),
        ],
      ),
    );

    return ArcadeShell(
      title: 'MATH BLITZ',
      icon: Icons.calculate_rounded,
      color: c,
      howTo: 'Is the equation correct?\nTap TRUE or FALSE - quick!',
      rewardLine: '20 seconds - 15 correct = top reward',
      phase: _phase,
      hud: '$_timeLeft s',
      play: play,
      stakesTier: stakesTier,
      onTier: (t) => setState(() => stakesTier = t),
      onStart: _start,
      onAgain: () => setState(() => _phase = ArcadePhase.intro),
      doneTitle: 'Time Up!',
      doneLine: 'You solved $_score equations.',
      baseCoins: baseEarned,
      prize: prizeWon,
      fee: feePaid,
      stakesOn: stakesWasOn,
    );
  }
}
