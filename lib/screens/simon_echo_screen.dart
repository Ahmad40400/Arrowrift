import 'dart:math';

import 'package:flutter/material.dart';

import '../theme/app_theme.dart';
import 'arcade_kit.dart';

// SIMON ECHO (NEW) - watch the pattern, repeat it. It grows every round.
class SimonEchoScreen extends StatefulWidget {
  const SimonEchoScreen({super.key});

  @override
  State<SimonEchoScreen> createState() => _SimonEchoScreenState();
}

class _SimonEchoScreenState extends State<SimonEchoScreen>
    with ArcadeRound<SimonEchoScreen> {
  static const String gameId = 'simon_echo';
  static const List<Color> _pads = [
    Color(0xFFEF5350),
    Color(0xFF42A5F5),
    Color(0xFF66BB6A),
    Color(0xFFFFCA28),
  ];

  final Random _rnd = Random();
  ArcadePhase _phase = ArcadePhase.intro;
  final List<int> _seq = [];
  int _inputIdx = 0;
  int _lit = -1;
  bool _showing = false;
  int _runId = 0;
  int _rounds = 0; // fully completed sequences
  DateTime _startedAt = DateTime.now();

  @override
  void dispose() {
    _runId++;
    super.dispose();
  }

  void _start() {
    if (!beginRound()) return;
    _seq.clear();
    _rounds = 0;
    _startedAt = DateTime.now();
    setState(() => _phase = ArcadePhase.playing);
    _addAndPlay();
  }

  Future<void> _addAndPlay() async {
    _seq.add(_rnd.nextInt(4));
    final int id = ++_runId;
    setState(() {
      _showing = true;
      _inputIdx = 0;
      _lit = -1;
    });
    await Future.delayed(const Duration(milliseconds: 700));
    final int lit = max(240, 560 - 25 * _seq.length);
    for (final int p in List<int>.from(_seq)) {
      if (!mounted || id != _runId) return;
      setState(() => _lit = p);
      await Future.delayed(Duration(milliseconds: lit));
      if (!mounted || id != _runId) return;
      setState(() => _lit = -1);
      await Future.delayed(const Duration(milliseconds: 180));
    }
    if (!mounted || id != _runId) return;
    setState(() => _showing = false);
  }

  void _tap(int i) {
    if (_phase != ArcadePhase.playing || _showing) return;
    setState(() => _lit = i);
    Future.delayed(const Duration(milliseconds: 150), () {
      if (mounted && !_showing) setState(() => _lit = -1);
    });
    if (_seq[_inputIdx] == i) {
      ArcadeFx.good();
      _inputIdx++;
      if (_inputIdx >= _seq.length) {
        _rounds++;
        _showing = true; // lock input while waiting for next round
        Future.delayed(const Duration(milliseconds: 500), () {
          if (mounted && _phase == ArcadePhase.playing) _addAndPlay();
        });
        setState(() {});
      }
    } else {
      ArcadeFx.bad();
      _finish();
    }
  }

  void _finish() {
    if (_phase != ArcadePhase.playing) return;
    _runId++;
    final int base = _rounds >= 10
        ? 140
        : _rounds >= 7
        ? 100
        : _rounds >= 4
        ? 60
        : 20;
    final int secs = max(1, DateTime.now().difference(_startedAt).inSeconds);
    endRound(
      gameId: gameId,
      seconds: secs,
      base: base,
      won: _rounds >= 4,
      topTier: _rounds >= 10,
    );
    setState(() {
      _phase = ArcadePhase.done;
      _showing = false;
      _lit = -1;
    });
  }

  @override
  Widget build(BuildContext context) {
    final Color c = Colors.pinkAccent;

    final Widget play = Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              _showing ? 'Watch the pattern...' : 'Your turn!',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w900,
                color: _showing ? AppTheme.dim(54) : c,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              'Completed rounds: $_rounds',
              style: TextStyle(fontSize: 13, color: AppTheme.dim(54)),
            ),
            const SizedBox(height: 22),
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 340, maxHeight: 340),
              child: AspectRatio(
                aspectRatio: 1,
                child: GridView.count(
                  crossAxisCount: 2,
                  mainAxisSpacing: 14,
                  crossAxisSpacing: 14,
                  physics: const NeverScrollableScrollPhysics(),
                  children: List.generate(4, (i) {
                    final bool on = _lit == i;
                    return GestureDetector(
                      onTapDown: (_) => _tap(i),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 90),
                        decoration: BoxDecoration(
                          color: on ? _pads[i] : _pads[i].withOpacity(0.32),
                          borderRadius: BorderRadius.circular(28),
                          boxShadow: on
                              ? [
                                  BoxShadow(
                                    color: _pads[i].withOpacity(0.7),
                                    blurRadius: 28,
                                    spreadRadius: 3,
                                  ),
                                ]
                              : [],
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
      title: 'SIMON ECHO',
      icon: Icons.music_note_rounded,
      color: c,
      howTo: 'Watch the lights, then repeat the pattern.\nIt gets longer every round. One mistake ends it!',
      rewardLine: 'Finish 10 rounds = top reward',
      phase: _phase,
      hud: 'Round ${_seq.length}',
      play: play,
      stakesTier: stakesTier,
      onTier: (t) => setState(() => stakesTier = t),
      onStart: _start,
      onAgain: () => setState(() => _phase = ArcadePhase.intro),
      doneTitle: 'Pattern Broken!',
      doneLine: 'You completed $_rounds rounds.',
      baseCoins: baseEarned,
      prize: prizeWon,
      fee: feePaid,
      stakesOn: stakesWasOn,
    );
  }
}
