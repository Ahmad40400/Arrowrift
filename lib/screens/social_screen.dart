import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';

import '../providers/game_provider.dart';
import '../theme/app_theme.dart';
import 'progress_screen.dart';

/// Sirf game data PARHTA hai, kuch change nahi karta.
class SocialScreen extends StatefulWidget {
  const SocialScreen({super.key});

  @override
  State<SocialScreen> createState() => _SocialScreenState();
}

class _SocialScreenState extends State<SocialScreen> {
  final GlobalKey _cardKey = GlobalKey();
  bool _sharing = false;

  void _message(String text) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  }

  Future<void> _shareText(String text) async {
    try {
      await Share.share(text);
    } catch (_) {
      _message('Share nahi ho saka. Dobara try karein.');
    }
  }

  Future<void> _shareCard(String text) async {
    if (_sharing) return;
    setState(() => _sharing = true);
    try {
      final boundary =
          _cardKey.currentContext!.findRenderObject() as RenderRepaintBoundary;
      final image = await boundary.toImage(pixelRatio: 3);
      final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
      image.dispose();
      await Share.shareXFiles(
        [XFile.fromData(bytes!.buffer.asUint8List(), mimeType: 'image/png')],
        text: text,
        fileNameOverrides: ['arrowrift_progress.png'],
      );
    } catch (_) {
      _message('Image share nahi ho saki. Text share use karein.');
    } finally {
      if (mounted) setState(() => _sharing = false);
    }
  }

  static const _ranks = [
    (0, 'Rookie'),
    (5, 'Challenger'),
    (12, 'Expert'),
    (22, 'Master'),
    (35, 'Rift Legend'),
  ];

  Color _shade(double lightness) {
    final hsl = HSLColor.fromColor(AppTheme.brand);
    return hsl.withLightness(lightness).toColor();
  }

  BoxDecoration get _panel => BoxDecoration(
    color: AppTheme.card,
    borderRadius: BorderRadius.circular(22),
    boxShadow: [
      BoxShadow(
        color: Colors.black.withOpacity(0.05),
        blurRadius: 16,
        offset: const Offset(0, 8),
      ),
    ],
  );

  TextStyle _text(
    double size, [
    FontWeight weight = FontWeight.w800,
    Color? c,
  ]) => TextStyle(fontSize: size, fontWeight: weight, color: c ?? AppTheme.ink);

  @override
  Widget build(BuildContext context) {
    final game = context.watch<GameProvider>();
    final all = ProgressScreen.achievements;
    final unlocked = all.where((a) => a.isUnlocked(game)).toList();
    final upcoming = all.where((a) => !a.isUnlocked(game)).toList()
      ..sort((a, b) => b.progress(game).compareTo(a.progress(game)));
    final rank = _ranks.lastWhere((r) => unlocked.length >= r.$1).$2;
    final next = _ranks.where((r) => r.$1 > unlocked.length).firstOrNull;
    final summary =
        'My Arrowrift progress ($rank)\n'
        'Classic level: ${game.classicUnlockedLevel}\n'
        'Pro level: ${game.proUnlockedLevel}\n'
        'Arcade wins: ${game.arcadeGamesWon}\n'
        'Streak: ${game.streakCount} days\n'
        'Badges: ${unlocked.length}/${all.length}\n'
        'Can you beat me?';

    return Scaffold(
      backgroundColor: AppTheme.bg,
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
          children: [
            Row(
              children: [
                IconButton.filled(
                  tooltip: 'Back',
                  style: IconButton.styleFrom(
                    backgroundColor: AppTheme.card,
                    foregroundColor: AppTheme.ink,
                  ),
                  onPressed: () => Navigator.pop(context),
                  icon: const Icon(Icons.arrow_back_rounded),
                ),
                const SizedBox(width: 12),
                Text('SOCIAL BOARD', style: _text(24, FontWeight.w900)),
              ],
            ),
            const SizedBox(height: 18),
            RepaintBoundary(
              key: _cardKey,
              child: _playerCard(game, rank, next, unlocked.length, all.length),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                _action(
                  Icons.image_rounded,
                  _sharing ? 'Wait...' : 'Share card',
                  () => _shareCard(summary),
                  primary: true,
                ),
                const SizedBox(width: 10),
                _action(
                  Icons.share_rounded,
                  'Share text',
                  () => _shareText(summary),
                ),
                const SizedBox(width: 10),
                _action(Icons.copy_rounded, 'Copy', () async {
                  await Clipboard.setData(ClipboardData(text: summary));
                  _message('Copied!');
                }),
              ],
            ),
            if (unlocked.isNotEmpty) ...[
              const SizedBox(height: 28),
              Text('Your badges', style: _text(18, FontWeight.w900)),
              const SizedBox(height: 12),
              for (final a in unlocked.reversed) _badge(a, game, true),
            ],
            if (upcoming.isNotEmpty) ...[
              const SizedBox(height: 28),
              Text('Up next', style: _text(18, FontWeight.w900)),
              const SizedBox(height: 12),
              for (final a in upcoming.take(4)) _badge(a, game, false),
            ],
          ],
        ),
      ),
    );
  }

  Widget _action(
    IconData icon,
    String label,
    VoidCallback onTap, {
    bool primary = false,
  }) {
    final fg = primary ? Colors.white : AppTheme.ink;
    return Expanded(
      child: Material(
        color: primary ? _shade(0.45) : AppTheme.card,
        borderRadius: BorderRadius.circular(18),
        child: InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 14),
            child: Column(
              children: [
                Icon(icon, color: fg),
                const SizedBox(height: 6),
                Text(label, style: _text(12, FontWeight.w700, fg)),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _badge(Achievement a, GameProvider game, bool done) {
    final value = a.progress(game);
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: _panel,
      child: Row(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: a.color.withOpacity(0.15),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(a.unlockedIcon, color: a.color),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(a.title, style: _text(14)),
                Text(
                  a.description,
                  style: _text(12, FontWeight.w500, AppTheme.dim(54)),
                ),
                if (!done) ...[
                  const SizedBox(height: 8),
                  LinearProgressIndicator(
                    value: value,
                    minHeight: 6,
                    borderRadius: BorderRadius.circular(6),
                    color: a.color,
                    backgroundColor: a.color.withOpacity(0.14),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(width: 10),
          if (done)
            IconButton(
              tooltip: 'Share badge',
              icon: Icon(Icons.share_rounded, color: AppTheme.ink),
              onPressed: () => _shareText(
                'I unlocked "${a.title}" in Arrowrift! ${a.description}.',
              ),
            )
          else
            Text('${(value * 100).floor()}%', style: _text(12)),
        ],
      ),
    );
  }

  Widget _playerCard(
    GameProvider game,
    String rank,
    (int, String)? next,
    int badges,
    int total,
  ) {
    const white = Colors.white;
    Widget stat(IconData icon, String value, String label) => Expanded(
      child: Container(
        margin: const EdgeInsets.all(4),
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 4),
        decoration: BoxDecoration(
          color: white.withOpacity(0.13),
          borderRadius: BorderRadius.circular(16),
        ),
        child: Column(
          children: [
            Icon(icon, color: white, size: 18),
            const SizedBox(height: 6),
            FittedBox(
              child: Text(value, style: _text(20, FontWeight.w900, white)),
            ),
            Text(label, style: _text(11, FontWeight.w600, Colors.white70)),
          ],
        ),
      ),
    );

    return ClipRRect(
      borderRadius: BorderRadius.circular(28),
      child: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [_shade(0.48), _shade(0.24)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),
        child: Stack(
          children: [
            // game ke arrows wala background motif
            for (final m in const [
              (-20.0, -10.0, 0.6, 130.0),
              (240.0, 40.0, -0.8, 90.0),
              (200.0, -30.0, 2.4, 110.0),
            ])
              Positioned(
                left: m.$1,
                top: m.$2,
                child: Transform.rotate(
                  angle: m.$3,
                  child: Icon(
                    Icons.north_rounded,
                    size: m.$4,
                    color: white.withOpacity(0.07),
                  ),
                ),
              ),
            Padding(
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    'Arrowrift',
                    style: _text(14, FontWeight.w800, Colors.white70),
                  ),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      const CircleAvatar(
                        radius: 30,
                        backgroundColor: Colors.amber,
                        child: Icon(
                          Icons.emoji_events_rounded,
                          color: white,
                          size: 32,
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              rank,
                              style: _text(26, FontWeight.w900, white),
                            ),
                            Text(
                              '$badges of $total badges',
                              style: _text(12, FontWeight.w600, Colors.white70),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  LinearProgressIndicator(
                    value: next == null ? 1 : badges / next.$1,
                    minHeight: 8,
                    borderRadius: BorderRadius.circular(8),
                    color: Colors.amber,
                    backgroundColor: white.withOpacity(0.2),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    next == null
                        ? 'Top rank reached'
                        : '${next.$1 - badges} more badges to ${next.$2}',
                    style: _text(12, FontWeight.w600, Colors.white70),
                  ),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      stat(
                        Icons.grid_view_rounded,
                        '${game.classicUnlockedLevel}',
                        'Classic level',
                      ),
                      stat(
                        Icons.bolt_rounded,
                        '${game.proUnlockedLevel}',
                        'Pro level',
                      ),
                      stat(
                        Icons.local_fire_department_rounded,
                        '${game.streakCount}',
                        'Day streak',
                      ),
                    ],
                  ),
                  Row(
                    children: [
                      stat(
                        Icons.sports_esports_rounded,
                        '${game.arcadeGamesWon}',
                        'Arcade wins',
                      ),
                      stat(
                        Icons.monetization_on_rounded,
                        '${game.lifetimeCoinsEarned}',
                        'Coins earned',
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
