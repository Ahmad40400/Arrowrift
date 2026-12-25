import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';

import '../theme/app_theme.dart';
import 'arcade_kit.dart';

// NUMBER RUSH (NEW) - tap 1 to 16 in order as fast as you can.
// Wrong tap adds a 1 second penalty. Faster time = bigger reward.
class NumberRushScreen extends StatefulWidget {
  const NumberRushScreen({super.key});

  @override
  State<NumberRushScreen> createState() => _NumberRushScreenState();
}

class _NumberRushScreenState extends State<NumberRushScreen>
    with ArcadeRound<NumberRushScreen> {
  static const String gameId = 'number_rush';
  static const int _count = 16;
  static const int _timeoutMs = 90000;

  final Random _rnd = Random();
  ArcadePhase _phase = ArcadePhase.intro;
  Timer? _timer;
  List<int> _nums = [];
  int _next = 1;
  int _elapsed = 0; // ms
  int _penalty = 0; // ms
  int _wrongIdx = -1;

  int get _total => _elapsed + _penalty;

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _start() {
    if (!beginRound()) return;
    setState(() {
      _phase = ArcadePhase.playing;
      _nums = List<int>.generate(_count, (i) => i + 1)..shuffle(_rnd);
      _next = 1;
      _elapsed = 0;
      _penalty = 0;
      _wrongIdx = -1;
    });
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(milliseconds: 100), (_) {
      if (_phase != ArcadePhase.playing) return;
      setState(() => _elapsed += 100);
      if (_total >= _timeoutMs) _finish(false);
    });
  }

  void _tap(int idx) {
    if (_phase != ArcadePhase.playing) return;
    final int v = _nums[idx];
    if (v < _next) return; // already done
    if (v == _next) {
      ArcadeFx.good();
      setState(() => _next++);
      if (_next > _count) _finish(true);
    } else {
      ArcadeFx.bad();
      setState(() {
        _penalty += 1000;
        _wrongIdx = idx;
      });
      Future.delayed(const Duration(milliseconds: 250), () {
        if (mounted) setState(() => _wrongIdx = -1);
      });
    }
  }

  void _finish(bool completed) {
    if (_phase != ArcadePhase.playing) return;
    _timer?.cancel();
    final double secs = _total / 1000;
    int base;
    bool top = false;
    if (!completed) {
      base = 10;
    } else if (secs <= 24) {
      base = 130;
      top = true;
    } else if (secs <= 35) {
      base = 90;
    } else if (secs <= 50) {
      base = 55;
    } else {
      base = 20;
    }
    endRound(
      gameId: gameId,
      seconds: max(1, _total ~/ 1000),
      base: base,
      won: completed && secs <= 50,
      topTier: top,
    );
    setState(() => _phase = ArcadePhase.done);
  }

  @override
  Widget build(BuildContext context) {
    final Color c = Colors.tealAccent.shade700;

    final Widget play = Center(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              _next <= _count ? 'Find: $_next' : 'Done!',
              style: TextStyle(
                fontSize: 26,
                fontWeight: FontWeight.w900,
                color: c,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'Wrong tap = +1 second penalty',
              style: TextStyle(fontSize: 12, color: AppTheme.dim(54)),
            ),
            const SizedBox(height: 18),
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 380, maxHeight: 380),
              child: AspectRatio(
                aspectRatio: 1,
                child: GridView.count(
                  crossAxisCount: 4,
                  mainAxisSpacing: 8,
                  crossAxisSpacing: 8,
                  physics: const NeverScrollableScrollPhysics(),
                  children: List.generate(_nums.length, (i) {
                    final int v = _nums[i];
                    final bool done = v < _next;
                    final bool wrong = _wrongIdx == i;
                    return GestureDetector(
                      onTapDown: (_) => _tap(i),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 120),
                        decoration: BoxDecoration(
                          color: wrong
                              ? Colors.redAccent.withOpacity(0.35)
                              : done
                              ? c.withOpacity(0.12)
                              : AppTheme.card,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: wrong
                                ? Colors.redAccent
                                : c.withOpacity(done ? 0.15 : 0.5),
                            width: 1.5,
                          ),
                        ),
                        child: Center(
                          child: Text(
                            done ? '' : '$v',
                            style: TextStyle(
                              fontSize: 26,
                              fontWeight: FontWeight.w900,
                              color: AppTheme.ink,
                            ),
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
      title: 'NUMBER RUSH',
      icon: Icons.looks_one_rounded,
      color: c,
      howTo: 'Tap the numbers from 1 to 16 in order.\nBe as fast as you can!',
      rewardLine: 'Under 24 seconds = top reward',
      phase: _phase,
      hud: '${(_total / 1000).toStringAsFixed(1)} s',
      play: play,
      stakesTier: stakesTier,
      onTier: (t) => setState(() => stakesTier = t),
      onStart: _start,
      onAgain: () => setState(() => _phase = ArcadePhase.intro),
      doneTitle: _next > _count ? 'Finished!' : 'Too Slow!',
      doneLine: _next > _count
          ? 'Your time: ${(_total / 1000).toStringAsFixed(1)} seconds.'
          : 'You ran out of time.',
      baseCoins: baseEarned,
      prize: prizeWon,
      fee: feePaid,
      stakesOn: stakesWasOn,
    );
  }
}
