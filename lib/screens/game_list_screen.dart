import 'package:pangteojyo/l10n/app_localizations.dart';
import 'package:pangteojyo/screens/game01_screen.dart';
import 'package:pangteojyo/screens/game02_screen.dart';
import 'package:pangteojyo/screens/game03_screen.dart';
import 'package:pangteojyo/screens/game04_screen.dart';
import 'package:pangteojyo/screens/settings_screen.dart';
import 'package:pangteojyo/utils/app_const.dart';
import 'package:pangteojyo/utils/game_storage.dart';
import 'package:pangteojyo/widgets/app_version_text.dart';
import 'package:flutter/material.dart';

class GameItem {
  final String title;
  final String description;
  final String imageAsset;
  final Color color;
  final WidgetBuilder builder;
  final String bestScoreKey;

  /// 최고 기록(0 초과)을 받아 목록에 보여줄 문구를 만든다.
  final String Function(int best) bestTextBuilder;

  const GameItem({
    required this.title,
    required this.description,
    required this.imageAsset,
    required this.color,
    required this.builder,
    required this.bestScoreKey,
    required this.bestTextBuilder,
  });
}

class GameListScreen extends StatefulWidget {
  const GameListScreen({super.key});

  @override
  State<GameListScreen> createState() => _GameListScreenState();
}

class _GameListScreenState extends State<GameListScreen> {
  /// 게임별 최고 기록 (key: SharedPreferences 키)
  final Map<String, int> _bestScores = {};

  @override
  void initState() {
    super.initState();
    GameStorage.bestScoreChanged.addListener(_loadBestScores);
    _loadBestScores();
  }

  @override
  void dispose() {
    GameStorage.bestScoreChanged.removeListener(_loadBestScores);
    super.dispose();
  }

  Future<void> _loadBestScores() async {
    final keys = [
      GameStorage.bestScoreGame01,
      GameStorage.bestScoreGame02,
      GameStorage.bestScoreGame03,
      GameStorage.bestScoreGame04,
    ];

    final scores = await Future.wait(
      keys.map(
        (key) async => MapEntry(key, await GameStorage.getBestScore(key)),
      ),
    );

    if (!mounted) return;

    setState(() {
      _bestScores
        ..clear()
        ..addEntries(scores);
    });
  }

  List<GameItem> _buildGames(AppLocalizations l10n, {bool game01 = true, bool game02 = true, bool game03 = true, bool game04 = true}) {
    return [
      if (game01)
        GameItem(
          title: l10n.game01Title,
          description: l10n.game01Description,
          imageAsset: 'assets/game_item/game_item_01.png',
          color: AppConst.game01Color,
          builder: (context) => const Game01Screen(),
          bestScoreKey: GameStorage.bestScoreGame01,
          bestTextBuilder: l10n.game01BestScore,
        ),
      if (game02)
        GameItem(
          title: l10n.game02Title,
          description: l10n.game02Description,
          imageAsset: 'assets/game_item/game_item_02.png',
          color: AppConst.game02Color,
          builder: (context) => const Game02Screen(),
          bestScoreKey: GameStorage.bestScoreGame02,
          bestTextBuilder: (best) => l10n.game02BestScore(best),
        ),
      if (game03)
        GameItem(
          title: l10n.game03Title,
          description: l10n.game03Description,
          imageAsset: 'assets/game_item/game_item_03.png',
          color: AppConst.game03Color,
          builder: (context) => const Game03Screen(),
          bestScoreKey: GameStorage.bestScoreGame03,
          bestTextBuilder: (best) => l10n.game03BestScore(best),
        ),
      if (game04)
        GameItem(
          title: l10n.game04Title,
          description: l10n.game04Description,
          imageAsset: 'assets/game_item/game_item_04.png',
          color: AppConst.game04Color,
          builder: (context) => const Game04Screen(),
          bestScoreKey: GameStorage.bestScoreGame04,
          bestTextBuilder: (best) => l10n.game04BestTime((best / 1000).toStringAsFixed(2)),
        ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final List<GameItem> games = _buildGames(l10n, game01: true, game02: true, game03: false, game04: true);

    return Scaffold(
      backgroundColor: AppConst.bgColor,
      appBar: AppBar(
        backgroundColor: AppConst.bgColor,
        surfaceTintColor: Colors.transparent,
        title: Text(l10n.gameListScreenTitle),
        actions: [
          IconButton(
            tooltip: l10n.settingsScreenTitle,
            icon: const Icon(Icons.settings_rounded),
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const SettingsScreen()),
            ),
          ),
        ],
      ),
      body: SafeArea(
        top: false,
        child: Column(
          children: [
            Expanded(
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final bestTexts = games.map((game) {
                    final int best = _bestScores[game.bestScoreKey] ?? 0;
                    return best == 0
                        ? l10n.gameListScreenNoRecord
                        : game.bestTextBuilder(best);
                  }).toList();
                  final cardHeight = _sharedCardHeight(
                    games,
                    bestTexts,
                    constraints.maxWidth - 32,
                    MediaQuery.textScalerOf(context),
                    Directionality.of(context),
                  ) * (Localizations.localeOf(context).languageCode == 'en' ? 1.2 : 1.0);
                  return ListView.separated(
                    padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
                    itemCount: games.length,
                    separatorBuilder: (context, index) =>
                        const SizedBox(height: 12),
                    itemBuilder: (context, index) {
                      final game = games[index];
                      return _GameCard(
                        game: game,
                        bestText: bestTexts[index],
                        height: cardHeight,
                        onTap: () {
                          Navigator.of(
                            context,
                          ).push(MaterialPageRoute(builder: game.builder));
                        },
                      );
                    },
                  );
                },
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(0, 8, 0, 12),
              child: Center(child: AppVersionText(color: Colors.white)),
            ),
          ],
        ),
      ),
    );
  }
}

/// 게임 목록 카드: 고정된 높이와 정보 배치로 각 항목을 한눈에 읽을 수 있다.
class _GameCard extends StatelessWidget {
  final GameItem game;
  final String bestText;
  final double height;
  final VoidCallback onTap;

  const _GameCard({
    required this.game,
    required this.bestText,
    required this.height,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final Color color = game.color;
    return Container(
      height: height,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(26),
        boxShadow: [
          BoxShadow(
            color: color.withValues(alpha: 0.13),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(26),
        clipBehavior: Clip.antiAlias,
        child: Ink(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(26),
            border: Border.all(color: color, width: 2),
          ),
          child: InkWell(
            borderRadius: BorderRadius.circular(26),
            onTap: onTap,
            child: Stack(
              children: [
                Padding(
                  padding: const EdgeInsets.all(10),
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      final double imageSize = constraints.maxWidth / 3;
                      return Row(
                        children: [
                          SizedBox(
                            width: imageSize,
                            child: AspectRatio(
                              aspectRatio: 1,
                              child: ClipRRect(
                                borderRadius: BorderRadius.circular(18),
                                child: Image.asset(
                                  game.imageAsset,
                                  fit: BoxFit.cover,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  game.title,
                                  style: const TextStyle(
                                    fontSize: 18,
                                    height: 1.15,
                                    fontWeight: FontWeight.w800,
                                    color: AppConst.cardTitleColor,
                                  ),
                                ),
                                const SizedBox(height: 3),
                                Text(
                                  game.description,
                                  style: TextStyle(
                                    fontSize: 13,
                                    height: 1.35,
                                    color: Colors.blueGrey.shade700,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Row(
                                  crossAxisAlignment: CrossAxisAlignment.center,
                                  children: [
                                    Icon(
                                      Icons.emoji_events_rounded,
                                      size: 16,
                                      color: color,
                                    ),
                                    const SizedBox(width: 5),
                                    Expanded(
                                      child: Text(
                                        bestText,
                                        textAlign: TextAlign.left,
                                        style: TextStyle(
                                          fontSize: 12,
                                          fontWeight: FontWeight.w700,
                                          color: color,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ],
                      );
                    },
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

double _sharedCardHeight(
  List<GameItem> games,
  List<String> bestTexts,
  double cardWidth,
  TextScaler textScaler,
  TextDirection textDirection,
) {
  final double imageSize = (cardWidth - 20) / 3;
  final double textWidth = cardWidth - 20 - imageSize - 14;
  double tallestText = 0;

  double measure(String text, TextStyle style, double width) {
    final painter = TextPainter(
      text: TextSpan(text: text, style: style),
      textDirection: textDirection,
      textScaler: textScaler,
    )..layout(maxWidth: width);
    return painter.height;
  }

  for (var i = 0; i < games.length; i++) {
    final game = games[i];
    final titleHeight = measure(
      game.title,
      const TextStyle(fontSize: 18, height: 1.15, fontWeight: FontWeight.w800),
      textWidth,
    );
    final descriptionHeight = measure(
      game.description,
      const TextStyle(fontSize: 13, height: 1.35),
      textWidth,
    );
    final recordHeight = measure(
      bestTexts[i],
      const TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
      textWidth - 21,
    );
    final contentHeight =
        titleHeight +
        7 +
        descriptionHeight +
        4 +
        recordHeight.clamp(16, double.infinity).toDouble();
    if (contentHeight > tallestText) tallestText = contentHeight;
  }

  return (tallestText + 20)
      .clamp(imageSize + 20, double.infinity)
      .toDouble();
}
