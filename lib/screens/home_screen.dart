import 'package:pangteojyo/l10n/app_localizations.dart';
import 'package:pangteojyo/screens/game_list_screen.dart';
import 'package:pangteojyo/utils/app_bgm.dart';
import 'package:pangteojyo/utils/app_const.dart';
import 'package:pangteojyo/widgets/app_version_text.dart';
import 'package:flutter/material.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  late AnimationController _animationController;
  late Animation<double> _fadeAnimation;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    AppBgm.home.start(); // 이미 재생 중이면 무시됨

    // 애니메이션 컨트롤러 설정 (1초 단위로 왕복)
    _animationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1000),
    )..repeat(reverse: true); // 무한 반복 (투명해졌다가 다시 나타남)

    // 투명도 변화 비율 설정
    _fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _animationController,
        curve: Curves.easeInOut,
      ),
    );
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      AppBgm.home.resume();
    } else if (state == AppLifecycleState.inactive || state == AppLifecycleState.hidden || state == AppLifecycleState.paused) {
      AppBgm.home.pause();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    // 위젯 파괴 시 컨트롤러 메모리 해제
    _animationController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;

    // 현재 앱에서 사용하는 언어 코드
    final languageCode = Localizations.localeOf(context).languageCode;

    // 언어별 홈 이미지 경로
    final String homeImage = switch (languageCode) {
      'ko' => 'assets/home_001_ko.png',
      _ => 'assets/home_001_en.png',
    };

    return Scaffold(
      body: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () {
          Navigator.of(context).push(
            MaterialPageRoute(
              builder: (context) => const GameListScreen(),
            ),
          );
        },
        child: Container(
          width: double.infinity,
          height: double.infinity,
          color: AppConst.bgColor,
          child: Stack(
            children: [
              Center(
                child: Image.asset(
                  homeImage,
                  fit: BoxFit.contain,
                  width: double.infinity,
                  height: double.infinity,
                ),
              ),
              Positioned(
                bottom: 60,
                left: 0,
                right: 0,
                child: Center(
                  // FadeTransition으로 감싸 깜빡이는 효과 적용
                  child: FadeTransition(
                    opacity: _fadeAnimation,
                    child: Text(
                      l10n.homeScreenTapToStart,
                      style: const TextStyle(
                        fontSize: 34,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                        shadows: [
                          Shadow(
                            offset: Offset(0, 2),
                            blurRadius: 4.0,
                            color: Color(0x80000000), // 그림자
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              Positioned(
                bottom: 16,
                left: 0,
                right: 0,
                child: Center(
                  child: AppVersionText(
                    color: Colors.white,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
