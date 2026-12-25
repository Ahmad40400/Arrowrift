import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../economy/economy_config.dart';
import '../providers/game_provider.dart';
import '../theme/app_theme.dart';
import 'arcade_kit.dart' show fmtCoins;

// ============================================================================
// ARCADE PERKS & TROPHY ROOM (NEW)
//  * Extra Daily Plays : permanent perk, +1 arcade play per day per level.
//  * Trophy Room       : cosmetic collectibles with big prices (coin sink).
// All prices live in economy_config.dart (Eco / TrophyConfig).
// ============================================================================

Color get _brand => AppTheme.brand;
Color get _accent => AppTheme.accent;
Color get _bg => AppTheme.bg;
Color get _card => AppTheme.card;
Color get _ink => AppTheme.ink;

const List<IconData> _trophyIcons = [
  Icons.emoji_events_rounded,
  Icons.military_tech_rounded,
  Icons.bolt_rounded,
  Icons.star_rounded,
  Icons.shield_rounded,
  Icons.workspace_premium_rounded,
  Icons.local_fire_department_rounded,
  Icons.diamond_rounded,
  Icons.public_rounded,
  Icons.auto_awesome_rounded,
];

class PerksScreen extends StatelessWidget {
  const PerksScreen({super.key});

  void _toast(BuildContext context, String msg) {
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(msg), duration: const Duration(seconds: 2)),
    );
  }

  Future<bool> _confirm(BuildContext context, String what, int price) async {
    final bool? ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: _card,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text('Buy $what?', style: TextStyle(color: _ink)),
        content: Text(
          'This costs ${fmtCoins(price)} coins.',
          style: TextStyle(color: AppTheme.dim(54)),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(
              'Buy',
              style: TextStyle(color: _brand, fontWeight: FontWeight.bold),
            ),
          ),
        ],
      ),
    );
    return ok == true;
  }

  @override
  Widget build(BuildContext context) {
    final GameProvider g = context.watch<GameProvider>();
    final int owned = g.ownedTrophies.length;

    return ThemedScaffold(
      backgroundColor: _bg,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        centerTitle: true,
        title: Text(
          'ARCADE PERKS',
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
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
          children: [
            // ------------------------------------------------ balance
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              decoration: BoxDecoration(
                color: _card,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: Colors.amber.withOpacity(0.35)),
              ),
              child: Row(
                children: [
                  const Icon(Icons.monetization_on_rounded,
                      color: Colors.amber, size: 26),
                  const SizedBox(width: 10),
                  Text(
                    fmtCoins(g.totalPoints),
                    style: TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w900,
                      color: _ink,
                    ),
                  ),
                  const Spacer(),
                  Text(
                    'YOUR COINS',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 1.2,
                      color: AppTheme.dim(45),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 22),

            // -------------------------------------------- extra plays
            _sectionTitle('EXTRA DAILY PLAYS'),
            const SizedBox(height: 10),
            _extraPlays(context, g),
            const SizedBox(height: 26),

            // ------------------------------------------------ trophies
            Row(
              children: [
                Expanded(child: _sectionTitle('TROPHY ROOM')),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                    color: _accent.withOpacity(0.14),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    '${TrophyConfig.rankFor(owned)}  $owned/${TrophyConfig.all.length}',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w900,
                      color: _accent,
                      letterSpacing: 0.8,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              'Collect them all. Pure bragging rights.',
              style: TextStyle(fontSize: 12, color: AppTheme.dim(54)),
            ),
            const SizedBox(height: 12),
            for (final TrophyDef t in TrophyConfig.all) _trophyTile(context, g, t),
          ],
        ),
      ),
    );
  }

  Widget _sectionTitle(String s) => Text(
    s,
    style: TextStyle(
      fontSize: 14,
      fontWeight: FontWeight.bold,
      color: AppTheme.dim(45),
      letterSpacing: 1.5,
    ),
  );

  // ------------------------------------------------------- extra plays card
  Widget _extraPlays(BuildContext context, GameProvider g) {
    final int? nextPrice = g.nextExtraPlayPrice;
    final bool maxed = nextPrice == null;
    final int price = nextPrice ?? 0;
    final bool afford = !maxed && g.totalPoints >= price;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: _card,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: _brand.withOpacity(0.25)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: _brand.withOpacity(0.14),
                  shape: BoxShape.circle,
                ),
                child: Icon(Icons.add_circle_rounded, color: _brand, size: 26),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Arcade plays per day: ${g.minigameDailyLimit}',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w900,
                        color: _ink,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Permanent. Every level adds 1 play every day.',
                      style: TextStyle(fontSize: 12, color: AppTheme.dim(54)),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            children: List.generate(Eco.extraPlayPrices.length, (i) {
              final bool on = i < g.arcadeExtraPlays;
              return Expanded(
                child: Container(
                  margin: const EdgeInsets.symmetric(horizontal: 3),
                  height: 8,
                  decoration: BoxDecoration(
                    color: on ? _brand : _brand.withOpacity(0.15),
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
              );
            }),
          ),
          const SizedBox(height: 14),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: _brand,
                foregroundColor: Colors.white,
                disabledBackgroundColor: AppTheme.grey(300),
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              onPressed: maxed
                  ? null
                  : () async {
                      if (!afford) {
                        _toast(context, 'Not enough coins yet.');
                        return;
                      }
                      if (!await _confirm(context, '+1 daily play', price)) {
                        return;
                      }
                      final bool ok =
                          context.read<GameProvider>().buyExtraArcadePlay();
                      if (ok) _toast(context, 'Done! +1 arcade play per day.');
                    },
              child: Text(
                maxed
                    ? 'MAXED OUT'
                    : 'BUY +1 PLAY  -  ${fmtCoins(price)} coins',
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ----------------------------------------------------------- trophy tile
  Widget _trophyTile(BuildContext context, GameProvider g, TrophyDef t) {
    final bool has = g.hasTrophy(t.id);
    final bool afford = g.totalPoints >= t.price;
    final Color tc = Color(t.colorValue);
    final IconData ic = _trophyIcons[t.iconCode % _trophyIcons.length];

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: _card,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: has ? tc.withOpacity(0.6) : AppTheme.grey(300),
          width: has ? 1.6 : 1,
        ),
        boxShadow: has
            ? [BoxShadow(color: tc.withOpacity(0.25), blurRadius: 16)]
            : [],
      ),
      child: Row(
        children: [
          Container(
            width: 52,
            height: 52,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: has ? tc.withOpacity(0.2) : AppTheme.grey(300),
            ),
            child: Icon(ic, size: 28, color: has ? tc : AppTheme.grey(500)),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  t.name,
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w900,
                    color: has ? _ink : AppTheme.dim(54),
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  t.blurb,
                  style: TextStyle(fontSize: 12, color: AppTheme.dim(54)),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          if (has)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: tc.withOpacity(0.18),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                'OWNED',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w900,
                  color: tc,
                ),
              ),
            )
          else
            GestureDetector(
              onTap: () async {
                if (!afford) {
                  _toast(context, 'Not enough coins yet.');
                  return;
                }
                if (!await _confirm(context, t.name, t.price)) return;
                final bool ok = context.read<GameProvider>().buyTrophy(t.id);
                if (ok) _toast(context, '${t.name} added to your Trophy Room!');
              },
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                decoration: BoxDecoration(
                  color: afford ? _brand : AppTheme.grey(300),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.monetization_on_rounded,
                        color: Colors.amber, size: 14),
                    const SizedBox(width: 4),
                    Text(
                      fmtCoins(t.price),
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w900,
                        color: Colors.white,
                      ),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}
