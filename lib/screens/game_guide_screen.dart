import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';

import '../economy/economy_config.dart';
import '../theme/app_theme.dart';

class _Chapter {
  final IconData icon;
  final String title;
  final List<(IconData, String, String)> points;
  const _Chapter(this.icon, this.title, this.points);
}

/// Poori game ki guide: har feature ka ek page.
class GameGuideScreen extends StatefulWidget {
  const GameGuideScreen({super.key});

  @override
  State<GameGuideScreen> createState() => _GameGuideScreenState();
}

class _GameGuideScreenState extends State<GameGuideScreen> {
  final PageController _pages = PageController();
  int _page = 0;

  // Prices economy_config se aati hain, is liye guide khud update rahegi.
  static final List<_Chapter> _chapters = [
    const _Chapter(Icons.touch_app_rounded, 'How to Play', [
      (
        Icons.flag_rounded,
        'Goal',
        'Clear every arrow from the board before time runs out.',
      ),
      (
        Icons.touch_app_rounded,
        'Tap',
        'An arrow flies out the way it points, if its path is clear.',
      ),
      (
        Icons.favorite_rounded,
        'Lives',
        'You get 3 lives. Tapping a blocked arrow costs one.',
      ),
      (
        Icons.star_rounded,
        'Stars',
        'Finish fast for 3 stars and more coins (first 30% of the time in Classic, 10% in Pro).',
      ),
    ]),
    const _Chapter(Icons.map_rounded, 'Modes & Levels', [
      (
        Icons.grid_view_rounded,
        'Classic',
        '2000 levels, from easy to legendary.',
      ),
      (
        Icons.military_tech_rounded,
        'Pro',
        '500 levels for an extreme challenge.',
      ),
      (
        Icons.lock_open_rounded,
        'Unlocking',
        'Play in order. You pay coins to unlock the next level.',
      ),
      (
        Icons.local_fire_department_rounded,
        'Boss',
        'Every 100th level is a boss. Time Freeze is not allowed there.',
      ),
      (
        Icons.replay_rounded,
        'Replay',
        'Replaying old levels earns a smaller reward, with a daily limit.',
      ),
      (
        Icons.today_rounded,
        'Daily Challenge',
        'A new challenge level every day with bonus coins.',
      ),
    ]),
    _Chapter(Icons.bolt_rounded, 'Power-ups', [
      (
        Icons.ac_unit_rounded,
        'Time Freeze',
        'Stops the timer for 15 seconds. ${Eco.freezeCoinPrice} coins.',
      ),
      (
        Icons.favorite_rounded,
        'Extra Life',
        'Adds one heart during a level. ${Eco.healthCoinPrice} coins.',
      ),
      (
        Icons.auto_fix_high_rounded,
        'Auto-Solve',
        'Solves the level for you, at half the payout. ${Eco.autoSolveCoinPrice} coins or ${Eco.autoSolveDiamondPrice} diamonds.',
      ),
      (
        Icons.lightbulb_rounded,
        'Tip',
        'Save Freeze and Auto-Solve for the really big grids.',
      ),
    ]),
    _Chapter(Icons.diamond_rounded, 'Coins & Diamonds', [
      (
        Icons.monetization_on_rounded,
        'Coins',
        'Earned from levels, arcade and rewards. Used to unlock and buy.',
      ),
      (
        Icons.diamond_rounded,
        'Diamonds',
        'Rare currency from special rewards.',
      ),
      (
        Icons.swap_horiz_rounded,
        'Exchange',
        '${Eco.exchangeDiamonds} diamonds = ${Eco.exchangeCoins} coins, in the Shop.',
      ),
      (
        Icons.card_giftcard_rounded,
        'Blind Gift',
        'Open one surprise gift in the Shop every day.',
      ),
    ]),
    _Chapter(Icons.local_fire_department_rounded, 'Daily Streak', [
      (
        Icons.calendar_month_rounded,
        'Log in daily',
        'Claim a bigger coin reward each day.',
      ),
      (Icons.diamond_rounded, 'Day 7', '${Eco.streakDay7Diamonds} diamonds.'),
      (
        Icons.ac_unit_rounded,
        'Streak Freeze',
        'Covers one missed day. ${Eco.streakFreezeCoinPrice} coins, hold up to ${Eco.streakFreezeMaxHeld}.',
      ),
    ]),
    const _Chapter(Icons.emoji_events_rounded, 'Events', [
      (
        Icons.place_rounded,
        'Where',
        'Open Events from the mode selection screen.',
      ),
      (
        Icons.play_circle_rounded,
        'Join',
        'Tap Start Event, then play to fill the progress bar.',
      ),
      (
        Icons.redeem_rounded,
        'Claim',
        'Finish the target and claim your reward before the event closes.',
      ),
    ]),
    const _Chapter(Icons.sports_esports_rounded, 'Arcade', [
      (
        Icons.sports_esports_rounded,
        'Mini-games',
        'Quick games that pay coins: memory, numbers, maths, colours, reflexes and more.',
      ),
      (
        Icons.timelapse_rounded,
        'Daily plays',
        '5 plays per day. The limit resets daily.',
      ),
      (
        Icons.leaderboard_rounded,
        'Records',
        'Each game card shows your best score.',
      ),
      (
        Icons.casino_rounded,
        'High Stakes',
        'Optional entry fee for a big prize. Miss the top reward and the fee is lost.',
      ),
    ]),
    const _Chapter(Icons.workspace_premium_rounded, 'Perks & Trophies', [
      (
        Icons.place_rounded,
        'Where',
        'Open Arcade Perks from the Arcade screen.',
      ),
      (
        Icons.add_circle_rounded,
        'Extra plays',
        'Buy a permanent +1 arcade play per day.',
      ),
      (
        Icons.emoji_events_rounded,
        'Trophy Room',
        'Collect trophies and climb ranks up to Legend.',
      ),
    ]),
    _Chapter(Icons.shopping_bag_rounded, 'Shop, Themes & Grids', [
      (Icons.bolt_rounded, 'Power-ups', 'Buy them and store them for later.'),
      (
        Icons.palette_rounded,
        'Themes',
        'Regular ${Eco.themePrice} coins, Premium ${Eco.premiumThemePrice} coins.',
      ),
      (
        Icons.dashboard_customize_rounded,
        'Custom grids',
        'New board shapes: ${Eco.gridPrice} or ${Eco.premiumGridPrice} coins.',
      ),
      (
        Icons.visibility_rounded,
        'Free trial',
        'Preview a theme or grid for a few minutes before buying.',
      ),
      (
        Icons.info_rounded,
        'Note',
        'Daily Challenge and boss levels always use the square board.',
      ),
    ]),
    const _Chapter(Icons.bar_chart_rounded, 'Stats & Social', [
      (
        Icons.bar_chart_rounded,
        'Stats',
        'See your records, fastest clears, streaks and badges.',
      ),
      (
        Icons.share_rounded,
        'Social Board',
        'Open it from Stats and share your progress with friends.',
      ),
    ]),
    const _Chapter(Icons.settings_rounded, 'Settings', [
      (
        Icons.volume_up_rounded,
        'Audio',
        'Turn music and sound effects on or off.',
      ),
      (
        Icons.help_outline_rounded,
        'How to Play',
        'Replays the guided tutorial.',
      ),
      (Icons.menu_book_rounded, 'Game Guide', 'Opens these pages again.'),
      (
        Icons.delete_forever_rounded,
        'Reset Progress',
        'Deletes all levels and coins. This cannot be undone.',
      ),
    ]),
  ];

  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final bool last = _page == _chapters.length - 1;
    return ThemedScaffold(
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        iconTheme: IconThemeData(color: AppTheme.ink),
        title: Text(
          'GAME GUIDE  ${_page + 1}/${_chapters.length}',
          style: TextStyle(
            color: AppTheme.ink,
            fontWeight: FontWeight.w900,
            fontSize: 16,
          ),
        ),
      ),
      body: SafeArea(
        child: Column(
          children: [
            TweenAnimationBuilder<double>(
              tween: Tween<double>(end: (_page + 1) / _chapters.length),
              duration: const Duration(milliseconds: 400),
              curve: Curves.easeOutCubic,
              builder: (context, v, _) => LinearProgressIndicator(
                value: v,
                color: AppTheme.accent,
                backgroundColor: AppTheme.line,
              ),
            ),
            Expanded(
              child: PageView.builder(
                controller: _pages,
                itemCount: _chapters.length,
                onPageChanged: (p) => setState(() => _page = p),
                itemBuilder: (context, i) => _buildPage(_chapters[i]),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
              child: SizedBox(
                width: double.infinity,
                height: 50,
                child: FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: AppTheme.accent,
                  ),
                  onPressed: () {
                    if (last) {
                      Navigator.pop(context);
                    } else {
                      _pages.nextPage(
                        duration: const Duration(milliseconds: 420),
                        curve: Curves.easeInOutCubic,
                      );
                    }
                  },
                  child: Text(last ? 'GOT IT' : 'NEXT'),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPage(_Chapter c) {
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        Center(
              child: Container(
                width: 104,
                height: 104,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: LinearGradient(
                    colors: [AppTheme.brand, AppTheme.accent],
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: AppTheme.accent.withOpacity(0.45),
                      blurRadius: 30,
                    ),
                  ],
                ),
                child: Icon(c.icon, size: 52, color: Colors.white),
              ),
            )
            .animate()
            .scale(
              begin: const Offset(0.3, 0.3),
              duration: 700.ms,
              curve: Curves.elasticOut,
            )
            .shimmer(delay: 600.ms, duration: 1000.ms),
        const SizedBox(height: 8),
        Text(
          c.title,
          textAlign: TextAlign.center,
          style: TextStyle(
            color: AppTheme.ink,
            fontSize: 24,
            fontWeight: FontWeight.w900,
          ),
        ).animate().fadeIn(delay: 150.ms).slideY(begin: 0.4, end: 0),
        const SizedBox(height: 16),
        for (final (n, (icon, head, body)) in c.points.indexed)
          Container(
                margin: const EdgeInsets.only(bottom: 10),
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: AppTheme.card,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: AppTheme.line),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: AppTheme.accent.withOpacity(0.14),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(icon, size: 22, color: AppTheme.accent),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            head,
                            style: TextStyle(
                              color: AppTheme.ink,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            body,
                            style: TextStyle(
                              color: AppTheme.muted,
                              height: 1.35,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              )
              .animate()
              .fadeIn(delay: (220 + n * 90).ms, duration: 350.ms)
              .slideX(begin: 0.2, end: 0, curve: Curves.easeOutCubic),
      ],
    );
  }
}
