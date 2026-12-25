import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';

import '../theme/app_theme.dart';
import 'arcade_kit.dart';

// WHACK RUSH (NEW) - tap the golden targets, never tap the bombs.
class WhackRushScreen extends StatefulWidget {
  const WhackRushScreen({super.key});

  @override
  State<WhackRushScreen> createState() => _WhackRushScreenState();
}

class _WhackRushScreenState extends State<WhackRushScreen>
    with ArcadeRound<WhackRushScreen> {
  static const String gameId = 'whack_rush';
  static const int _totalMs = 20000;
  static const int _cols = 3;
  static const int _rows = 4;

  final Random _rnd = Random();
  ArcadePhase _phase = ArcadePhase.intro;
  Timer? _loop;
  int _elapsed = 0;
  int _nextSpawn = 0;
  int _score = 0;
  final List<int> _cells = List<int>.filled(_cols * _rows, 0); // 0/1 target/2 bomb
  final List<int> _until = List<int>.filled(_cols * _rows, 0);

  @override
  void dispose() {
    _loop?.cancel();
    super.dispose();
  }

  void _start() {
    if (!beginRound()) return;
    setState(() {
      _phase = ArcadePhase.playing;
      _score = 0;
      _elapsed = 0;
      _nextSpawn = 400;
      for (int i = 0; i < _cells.length; i++) {
        _cells[i] = 0;
        _until[i] = 0;
      }
    });
    _loop?.cancel();
    _loop = Timer.periodic(const Duration(milliseconds: 100), (_) => _tick());
  }

  void _tick() {
    if (_phase != ArcadePhase.playing) return;
    _elapsed += 100;
    for (int i = 0; i < _cells.length; i++) {
      if (_cells[i] != 0 && _until[i] <= _elapsed) _cells[i] = 0;
    }
    if (_elapsed >= _nextSpawn) {
      final List<int> empty = [
        for (int i = 0; i < _cells.length; i++)
          if (_cells[i] == 0) i,
      ];
      if (empty.isNotEmpty) {
        final int i = empty[_rnd.nextInt(empty.length)];
        _cells[i] = _rnd.nextDouble() < 0.22 ? 2 : 1;
        _until[i] = _elapsed + max(600, 1100 - _elapsed ~/ 40);
      }
      _nextSpawn = _elapsed + max(330, 720 - _elapsed ~/ 55);
    }
    if (_elapsed >= _totalMs) {
      setState(() {});
      _finish();
      return;
    }
    setState(() {});
  }

  void _tap(int i) {
    if (_phase != ArcadePhase.playing) return;
    if (_cells[i] == 1) {
      ArcadeFx.good();
      setState(() {
        _score++;
        _cells[i] = 0;
      });
    } else if (_cells[i] == 2) {
      ArcadeFx.bad();
      setState(() {
        _score = max(0, _score - 2);
        _cells[i] = 0;
      });
    }
  }

  void _finish() {
    if (_phase != ArcadePhase.playing) return;
    _loop?.cancel();
    final int base = _score >= 20
        ? 140
        : _score >= 14
        ? 100
        : _score >= 8
        ? 60
        : 20;
    endRound(
      gameId: gameId,
      seconds: 20,
      base: base,
      won: _score >= 8,
      topTier: _score >= 20,
    );
    setState(() => _phase = ArcadePhase.done);
  }

  @override
  Widget build(BuildContext context) {
    final Color c = Colors.amber.shade700;
    final int secs = ((_totalMs - _elapsed) / 1000).ceil().clamp(0, 99).toInt();

    final Widget play = LayoutBuilder(
      builder: (context, box) {
        const double pad = 20;
        const double gap = 12;
        final double cw = (box.maxWidth - pad * 2 - gap * (_cols - 1)) / _cols;
        final double ch = (box.maxHeight - pad * 2 - gap * (_rows - 1)) / _rows;
        return GridView.count(
          crossAxisCount: _cols,
          mainAxisSpacing: gap,
          crossAxisSpacing: gap,
          padding: const EdgeInsets.all(pad),
          childAspectRatio: (cw / ch).clamp(0.3, 3.0).toDouble(),
          physics: const NeverScrollableScrollPhysics(),
          children: List.generate(_cells.length, (i) {
            final int t = _cells[i];
            return GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTapDown: (_) => _tap(i),
              child: Container(
                decoration: BoxDecoration(
                  color: AppTheme.card,
                  borderRadius: BorderRadius.circular(22),
                  border: Border.all(color: c.withOpacity(0.2), width: 1.5),
                ),
                child: Center(
                  child: AnimatedScale(
                    duration: const Duration(milliseconds: 110),
                    scale: t == 0 ? 0 : 1,
                    child: Container(
                      width: 62,
                      height: 62,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: t == 2 ? Colors.grey.shade900 : Colors.amber,
                        boxShadow: [
                          BoxShadow(
                            color: (t == 2 ? Colors.redAccent : Colors.amber)
                                .withOpacity(0.55),
                            blurRadius: 16,
                            spreadRadius: 2,
                          ),
                        ],
                      ),
                      child: Icon(
                        t == 2
                            ? Icons.dangerous_rounded
                            : Icons.gps_fixed_rounded,
                        color: t == 2 ? Colors.redAccent : Colors.white,
                        size: 34,
                      ),
                    ),
                  ),
                ),
              ),
            );
          }),
        );
      },
    );

    return ArcadeShell(
      title: 'WHACK RUSH',
      icon: Icons.gps_fixed_rounded,
      color: c,
      howTo: 'Tap the golden targets fast.\nNever tap a bomb (-2 points)!',
      rewardLine: '20 seconds - 20 points = top reward',
      phase: _phase,
      hud: '$_score pts | $secs s',
      play: play,
      stakesTier: stakesTier,
      onTier: (t) => setState(() => stakesTier = t),
      onStart: _start,
      onAgain: () => setState(() => _phase = ArcadePhase.intro),
      doneTitle: 'Time Up!',
      doneLine: 'You scored $_score points.',
      baseCoins: baseEarned,
      prize: prizeWon,
      fee: feePaid,
      stakesOn: stakesWasOn,
    );
  }
}
