import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/game_provider.dart';
import '../theme/app_theme.dart';
import '../theme/diamond_themes.dart';

/// Diamond themes ki shop: har card mein live preview.
class DiamondThemesScreen extends StatelessWidget {
  const DiamondThemesScreen({super.key});

  Future<void> _tap(
    BuildContext context,
    GameProvider game,
    ArrowTheme t,
  ) async {
    final messenger = ScaffoldMessenger.of(context);
    void say(String m) => messenger.showSnackBar(SnackBar(content: Text(m)));

    if (game.isThemeUnlocked(t.id)) {
      game.setActiveTheme(t.id);
      return;
    }
    if (game.totalDiamonds < t.diamondPrice) {
      say('${t.diamondPrice - game.totalDiamonds} aur diamonds chahiye.');
      return;
    }
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text('Buy ${t.name}?'),
        content: Text('${t.diamondPrice} diamonds kharch honge.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(c, true),
            child: const Text('Buy'),
          ),
        ],
      ),
    );
    if (ok == true && game.buyDiamondTheme(t.id)) say('${t.name} unlocked!');
  }

  @override
  Widget build(BuildContext context) {
    final game = context.watch<GameProvider>();
    return ThemedScaffold(
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        iconTheme: IconThemeData(color: AppTheme.ink),
        title: Text(
          'Diamond Themes  💎 ${game.totalDiamonds}',
          style: TextStyle(color: AppTheme.ink, fontSize: 17),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          for (final t in diamondThemes)
            Container(
              height: 190,
              margin: const EdgeInsets.only(bottom: 16),
              clipBehavior: Clip.antiAlias,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(22),
                border: Border.all(color: t.accent, width: 1.5),
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [t.bg, t.bg2],
                ),
              ),
              child: Stack(
                children: [
                  Positioned.fill(child: LiveBackdrop(theme: t)),
                  Positioned(
                    left: 16,
                    right: 16,
                    bottom: 14,
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                t.name,
                                style: TextStyle(
                                  color: t.ink,
                                  fontSize: 19,
                                  fontWeight: FontWeight.w900,
                                ),
                              ),
                              Text(
                                t.tagline,
                                style: TextStyle(color: t.muted, fontSize: 11),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        FilledButton(
                          style: FilledButton.styleFrom(
                            backgroundColor: t.brand,
                            foregroundColor: Colors.white,
                          ),
                          onPressed: game.activeThemeId == t.id
                              ? null
                              : () => _tap(context, game, t),
                          child: Text(
                            game.activeThemeId == t.id
                                ? 'Active'
                                : game.isThemeUnlocked(t.id)
                                ? 'Use'
                                : '💎 ${t.diamondPrice}',
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
