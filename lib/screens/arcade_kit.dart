import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../economy/economy_config.dart';
import '../providers/game_provider.dart';
import '../services/audio_manager.dart';
import '../theme/app_theme.dart';

// ============================================================================
// ARCADE KIT  (NEW)
// Shared pieces used by all the NEW arcade mini-games, so every game has the
// same intro / High Stakes picker / result card and the same reward plumbing.
// The 3 old games (Memory, Tap Target, Color Reflex) are NOT touched.
// ============================================================================

Color get _brand => AppTheme.brand;
Color get _accent => AppTheme.accent;
Color get _bg => AppTheme.bg;
Color get _card => AppTheme.card;
Color get _ink => AppTheme.ink;

String fmtCoins(int n) {
  final String s = n.abs().toString();
  final StringBuffer b = StringBuffer();
  for (int i = 0; i < s.length; i++) {
    if (i > 0 && (s.length - i) % 3 == 0) b.write(',');
    b.write(s[i]);
  }
  return n < 0 ? '-$b' : b.toString();
}

enum ArcadePhase { intro, playing, done }

/// Small helpers for feedback (haptics + the game's existing sounds).
class ArcadeFx {
  ArcadeFx._();
  static void good() => HapticFeedback.selectionClick();
  static void bad() {
    HapticFeedback.mediumImpact();
    AudioManager().playWrongTapSound();
  }

  static void win() {
    HapticFeedback.heavyImpact();
    AudioManager().playArrowEscapeSound();
  }
}

/// Reward plumbing for a round of a NEW arcade game.
///
///  beginRound()  -> takes the High Stakes fee (if chosen) and counts the play
///  endRound(...) -> pays normal coins + stakes prize, updates records/events
mixin ArcadeRound<T extends StatefulWidget> on State<T> {
  /// -1 = no stakes, 0 = Bronze, 1 = Silver, 2 = Gold
  int stakesTier = -1;
  bool _feePaid = false;
  int baseEarned = 0;
  int prizeWon = 0;
  int feePaid = 0;

  /// Returns false if the player can not pay the chosen fee.
  bool beginRound() {
    final GameProvider g = context.read<GameProvider>();
    _feePaid = false;
    feePaid = 0;
    prizeWon = 0;
    baseEarned = 0;
    if (stakesTier >= 0) {
      final int fee = Eco.stakesFees[stakesTier];
      if (!g.payArcadeEntryFee(fee)) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Not enough coins for this stake.')),
        );
        return false;
      }
      _feePaid = true;
      feePaid = fee;
    }
    g.recordMinigamePlayed();
    return true;
  }

  /// [base] = the normal coins of the game. [topTier] = reached the best
  /// reward tier (this is what wins the High Stakes prize).
  void endRound({
    required String gameId,
    required int seconds,
    required int base,
    required bool won,
    required bool topTier,
  }) {
    final GameProvider g = context.read<GameProvider>();
    baseEarned = base;
    prizeWon = (_feePaid && topTier) ? Eco.stakesPrizes[stakesTier] : 0;
    g.addMinigameCoins(base + prizeWon);
    // The per-game record on the arcade card keeps the NORMAL coins only,
    // so a stakes prize never inflates the card's "best".
    g.recordArcadeGameWon(seconds, base, won: won, gameId: gameId);
    if (_feePaid && topTier) ArcadeFx.win();
  }

  bool get stakesWasOn => _feePaid;
}

/// Full-screen frame: app bar + intro / play / result.
class ArcadeShell extends StatelessWidget {
  final String title;
  final IconData icon;
  final Color color;
  final String howTo;
  final String rewardLine; // e.g. "Reach 12 points for the top reward"
  final ArcadePhase phase;
  final String hud; // text in the top-right pill
  final Widget play;
  final int stakesTier;
  final ValueChanged<int> onTier;
  final VoidCallback onStart;
  final VoidCallback onAgain;

  // result data
  final String doneTitle;
  final String doneLine;
  final int baseCoins;
  final int prize;
  final int fee;
  final bool stakesOn;

  const ArcadeShell({
    super.key,
    required this.title,
    required this.icon,
    required this.color,
    required this.howTo,
    required this.rewardLine,
    required this.phase,
    required this.hud,
    required this.play,
    required this.stakesTier,
    required this.onTier,
    required this.onStart,
    required this.onAgain,
    required this.doneTitle,
    required this.doneLine,
    required this.baseCoins,
    required this.prize,
    required this.fee,
    required this.stakesOn,
  });

  @override
  Widget build(BuildContext context) {
    context.select<GameProvider, String>((g) => g.currentTheme.id);
    return ThemedScaffold(
      backgroundColor: _bg,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        centerTitle: true,
        title: Text(
          title,
          style: TextStyle(
            color: _ink,
            fontWeight: FontWeight.w900,
            letterSpacing: 1.5,
          ),
        ),
        leading: IconButton(
          icon: Icon(Icons.arrow_back_ios_new_rounded, color: _ink),
          onPressed: () => Navigator.pop(context),
        ),
        actions: [
          if (phase == ArcadePhase.playing)
            Padding(
              padding: const EdgeInsets.only(right: 16),
              child: Center(
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: _card,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    hud,
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                      color: _accent,
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
      body: SafeArea(
        child: Stack(
          children: [
            if (phase == ArcadePhase.intro) _intro(context),
            if (phase == ArcadePhase.playing) Positioned.fill(child: play),
            if (phase == ArcadePhase.done) _done(context),
          ],
        ),
      ),
    );
  }

  // ------------------------------------------------------------------ INTRO
  Widget _intro(BuildContext context) {
    final GameProvider g = context.watch<GameProvider>();
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 96,
              height: 96,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: color.withOpacity(0.15),
                border: Border.all(color: color.withOpacity(0.5), width: 2),
              ),
              child: Icon(icon, size: 48, color: color),
            ),
            const SizedBox(height: 18),
            Text(
              howTo,
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 16, color: AppTheme.dim(54)),
            ),
            const SizedBox(height: 6),
            Text(
              rewardLine,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.bold,
                color: color,
              ),
            ),
            const SizedBox(height: 22),
            _stakesPicker(g),
            const SizedBox(height: 22),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: _brand,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(
                  horizontal: 48,
                  vertical: 16,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
              ),
              onPressed: onStart,
              child: Text(
                stakesTier >= 0 ? 'START (HIGH STAKES)' : 'START',
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _stakesPicker(GameProvider g) {
    Widget chip(int tier) {
      final bool none = tier < 0;
      final int fee = none ? 0 : Eco.stakesFees[tier];
      final bool afford = none || g.totalPoints >= fee;
      final bool on = stakesTier == tier;
      final Color c = none ? AppTheme.grey(500) : _accent;
      return Expanded(
        child: GestureDetector(
          onTap: afford ? () => onTier(tier) : null,
          child: AnimatedOpacity(
            duration: const Duration(milliseconds: 150),
            opacity: afford ? 1 : 0.4,
            child: Container(
              margin: const EdgeInsets.symmetric(horizontal: 3),
              padding: const EdgeInsets.symmetric(vertical: 10),
              decoration: BoxDecoration(
                color: on ? c.withOpacity(0.18) : _card,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: on ? c : c.withOpacity(0.25),
                  width: on ? 2 : 1,
                ),
              ),
              child: Column(
                children: [
                  Text(
                    none ? 'NONE' : Eco.stakesNames[tier],
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w900,
                      color: on ? c : AppTheme.dim(54),
                      letterSpacing: 0.8,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    none ? 'free' : fmtCoins(fee),
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.bold,
                      color: _ink,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }

    final String note = stakesTier < 0
        ? 'Optional: pay an entry fee and win a big prize if you reach the top reward.'
        : 'Pay ${fmtCoins(Eco.stakesFees[stakesTier])} - reach the top reward to win '
              '${fmtCoins(Eco.stakesPrizes[stakesTier])} coins. Miss it and the fee is gone.';

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: _card,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: _accent.withOpacity(0.2)),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Icon(Icons.local_fire_department_rounded,
                  color: _accent, size: 18),
              const SizedBox(width: 6),
              Text(
                'HIGH STAKES',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 1.3,
                  color: _ink,
                ),
              ),
              const Spacer(),
              Icon(Icons.monetization_on_rounded,
                  color: Colors.amber, size: 16),
              const SizedBox(width: 4),
              Text(
                fmtCoins(g.totalPoints),
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                  color: _ink,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(children: [chip(-1), chip(0), chip(1), chip(2)]),
          const SizedBox(height: 10),
          Text(
            note,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 12,
              height: 1.35,
              color: AppTheme.dim(54),
            ),
          ),
        ],
      ),
    );
  }

  // ------------------------------------------------------------------- DONE
  Widget _done(BuildContext context) {
    final GameProvider g = context.watch<GameProvider>();
    final bool canAgain = g.canPlayMinigame;
    final bool won = prize > 0;
    return Container(
      color: Colors.black.withOpacity(0.6),
      child: Center(
        child: SingleChildScrollView(
          child: Container(
            padding: const EdgeInsets.all(28),
            margin: const EdgeInsets.symmetric(horizontal: 28, vertical: 12),
            decoration: BoxDecoration(
              color: _card,
              borderRadius: BorderRadius.circular(24),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.emoji_events_rounded,
                  size: 60,
                  color: Colors.amber,
                ),
                const SizedBox(height: 12),
                Text(
                  doneTitle,
                  style: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                    color: _ink,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  doneLine,
                  textAlign: TextAlign.center,
                  style: TextStyle(color: AppTheme.dim(54)),
                ),
                const SizedBox(height: 14),
                Text(
                  '+$baseCoins Coins',
                  style: const TextStyle(
                    fontSize: 28,
                    fontWeight: FontWeight.w900,
                    color: Colors.amber,
                  ),
                ),
                if (stakesOn) ...[
                  const SizedBox(height: 10),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: (won ? Colors.green : Colors.redAccent)
                          .withOpacity(0.15),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      won
                          ? 'HIGH STAKES WON!  +${fmtCoins(prize)}'
                          : 'High stakes missed  -${fmtCoins(fee)}',
                      style: TextStyle(
                        fontWeight: FontWeight.w900,
                        color: won ? Colors.green : Colors.redAccent,
                      ),
                    ),
                  ),
                ],
                const SizedBox(height: 22),
                if (canAgain) ...[
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: _brand,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                      ),
                      onPressed: onAgain,
                      child: const Text(
                        'Play Again',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                ],
                SizedBox(
                  width: double.infinity,
                  child: TextButton(
                    onPressed: () => Navigator.pop(context),
                    child: Text(
                      'Back to Arcade',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.bold,
                        color: _ink,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
