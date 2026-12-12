import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await MobileAds.instance.initialize();
  runApp(const FlameSpinApp());
}

class AdIds {
  static const String rewardedAndroid = 'ca-app-pub-3940256099942544/5224354917';
  static const String interstitialAndroid = 'ca-app-pub-3940256099942544/1033173712';
  static const int maxLevel = 1000;
}

enum SoundLevel {
  high,
  medium,
  off,
}

class _SynthAudioEngine {
  static int _lastShootMs = 0;
  static int _lastExtinguishMs = 0;

  static double _gainFor(SoundLevel level) {
    switch (level) {
      case SoundLevel.high:
        return 0.85;
      case SoundLevel.medium:
        return 0.42;
      case SoundLevel.off:
        return 0.0;
    }
  }

  static void playWaterShoot(SoundLevel level) {
    final g = _gainFor(level);
    if (g <= 0) return;
    final now = DateTime.now().millisecondsSinceEpoch;
    if (now - _lastShootMs < 85) return;
    _lastShootMs = now;
    SystemSound.play(SystemSoundType.click);
  }

  static void playExtinguishWhoosh(SoundLevel level) {
    final g = _gainFor(level);
    if (g <= 0) return;
    final now = DateTime.now().millisecondsSinceEpoch;
    if (now - _lastExtinguishMs < 110) return;
    _lastExtinguishMs = now;
    HapticFeedback.lightImpact();
  }

  static void playVictoryFanfare(SoundLevel level) {
    final g = _gainFor(level);
    if (g <= 0) return;
    HapticFeedback.mediumImpact();
  }

  static void playMusicStep(SoundLevel level, int step) {
    if (_gainFor(level) <= 0) return;
  }
}

class FlameSpinApp extends StatelessWidget {
  const FlameSpinApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Flame Spin',
      theme: ThemeData.dark().copyWith(
        scaffoldBackgroundColor: const Color(0xFF0A1219),
      ),
      home: const ArenaScreen(),
    );
  }
}

class _Strings {
  final bool isTr;

  const _Strings(this.isTr);

  factory _Strings.fromLocale(Locale locale) {
    return _Strings(locale.languageCode.toLowerCase() == 'tr');
  }

  String level(int n) => 'LEVEL $n';
  String levelScoreLabel(int s) => isTr ? 'LEVEL PUANI: $s' : 'LEVEL SCORE: $s';
  String get totalLabel => isTr ? 'TOPLAM' : 'TOTAL';
  String frozenCountdown(String sec) => isTr ? 'DONDU: ${sec}s' : 'FROZEN: ${sec}s';
  String rainCountdown(String sec) => isTr ? 'YAĞMUR: ${sec}s' : 'RAIN: ${sec}s';
  String comboLabel(int c) => isTr ? '${c}x KOMBO' : '${c}x COMBO';

  String get dragonIntroBanner =>
      isTr ? 'EJDERHALAR ALEV PÜSKÜRTÜYOR...' : 'DRAGONS BREATHING FLAMES...';
  String get freeze5Banner => isTr ? 'ALEVLER 5 SANİYE DURDURULDU' : 'FLAMES FROZEN FOR 5s';
  String get freeze10Banner => isTr ? 'ALEVLER 10 SANİYE DURDURULDU' : 'FLAMES FROZEN FOR 10s';
  String get rainCloudBanner =>
      isTr ? 'YAĞMUR BULUTU AKTİF: DAMLALAR ALEVLERİ VURUYOR' : 'RAIN CLOUD ACTIVE: DROPS EXTINGUISH & SPLIT';
  String get squad2Banner => isTr ? '2X SU DAMLASI AKTİF (6 SN)' : '2X WATER DROPLETS ACTIVE (6s)';
  String get squad3Banner => isTr ? '3X SU DAMLASI AKTİF (5 SN)' : '3X WATER DROPLETS ACTIVE (5s)';

  String levelCompleteTitle(int lvl) => isTr ? 'LEVEL $lvl BİTTİ' : 'LEVEL $lvl COMPLETE';
  String get nextLevelButton => isTr ? 'SONRAKİ LEVEL' : 'NEXT LEVEL';

  String get adPreparing =>
      isTr ? 'Reklam hazırlanıyor, bir saniye sonra tekrar dene.' : 'Ad is loading, please try again in a moment.';
  String outOfLivesTitle(int lvl) => isTr ? 'LEVEL $lvl • HAKLAR BİTTİ' : 'LEVEL $lvl • OUT OF LIVES';
  String scoreSummary(int lvlPts, int totPts) =>
      isTr ? 'Level Puanı: $lvlPts  •  Toplam: $totPts' : 'Level Score: $lvlPts  •  Total: $totPts';
  String get gameOverHint => isTr
      ? 'Joystick ile hareket et, hortum düğmesiyle su sık. Yalnızca ana itfaiyeci yanar.'
      : 'Move with the joystick and spray with the hose button. Only the main firefighter takes damage.';
  String get watchAdForLives => isTr ? 'REKLAM İZLE • +3 HAK KAZAN' : 'WATCH AD • GET +3 LIVES';
  String get restartFromLevel1 => isTr ? "Level 1'den Yeni Tur Başlat" : 'Start New Run from Level 1';

  String get settingsTitle => isTr ? 'AYARLAR' : 'SETTINGS';
  String get soundVolumeLabel => isTr ? 'SES SEVİYESİ' : 'SOUND VOLUME';
  String get soundHigh => isTr ? 'Yüksek' : 'High';
  String get soundMedium => isTr ? 'Orta' : 'Medium';
  String get soundOff => isTr ? 'Kapalı' : 'Off';
  String get swapControlsLabel => isTr ? 'Kontrol Yerlerini Değiştir' : 'Swap Control Positions';
  String get swapControlsDesc => isTr
      ? 'Hortum düğmesini sola, hareket joystickini sağa alır'
      : 'Moves the spray button to the left and joystick to the right';
  String get closeLabel => isTr ? 'KAPAT' : 'CLOSE';
}

enum BonusKind {
  freeze5,
  freeze10,
  rainCloud,
  squad2,
  squad3,
}

enum RainCloudStage {
  none,
  orbRising,
  raining,
}

enum FanVariant {
  turbine,
  industrial,
  aero,
  vent,
}

class DragonIntroActor {
  Offset pos;
  final bool facingRight;
  bool hasLaunched;
  bool watching;
  double watchTimer;
  bool exiting;
  double breathTimer;

  DragonIntroActor({
    required this.pos,
    required this.facingRight,
    this.hasLaunched = false,
    this.watching = false,
    this.watchTimer = 5.0,
    this.exiting = false,
    this.breathTimer = 0,
  });
}

class RainDrop {
  Offset pos;
  double vy;
  double length;

  RainDrop({
    required this.pos,
    required this.vy,
    this.length = 12,
  });
}

class FlameOrb {
  Offset pos;
  Offset vel;
  double radius;
  int tier;
  int armor;
  int hitCooldown;
  double phase;
  double spinAngle;
  double spinSpeed;

  FlameOrb({
    required this.pos,
    required this.vel,
    required this.radius,
    required this.tier,
    this.armor = 1,
    this.hitCooldown = 0,
    this.phase = 0,
    this.spinAngle = 0,
    this.spinSpeed = 4.0,
  });
}

class WaterJetLine {
  double x;
  double topY;
  final double bottomY;
  final int dropletCount;
  bool anchoredAtTop = false;
  double anchorTimer = 0;

  WaterJetLine({
    required this.x,
    required this.topY,
    required this.bottomY,
    this.dropletCount = 3,
  });
}

class StaticObstacleFan {
  final Rect rect;
  final FanVariant variant;

  const StaticObstacleFan({
    required this.rect,
    required this.variant,
  });
}

class BonusPickup {
  Offset pos;
  double vy;
  double radius;
  BonusKind kind;

  BonusPickup({
    required this.pos,
    required this.vy,
    required this.kind,
    this.radius = 18,
  });
}

class EffectParticle {
  Offset pos;
  Offset vel;
  double life;
  double maxLife;
  Color color;
  double size;

  EffectParticle({
    required this.pos,
    required this.vel,
    required this.life,
    required this.maxLife,
    required this.color,
    this.size = 3.2,
  });
}

class SmokePuff {
  Offset pos;
  Offset vel;
  double radius;
  double grow;
  double life;
  double maxLife;

  SmokePuff({
    required this.pos,
    required this.vel,
    required this.radius,
    required this.grow,
    required this.life,
    required this.maxLife,
  });
}

class ArenaScreen extends StatefulWidget {
  const ArenaScreen({super.key});

  @override
  State<ArenaScreen> createState() => _ArenaScreenState();
}

class _ArenaScreenState extends State<ArenaScreen> {
  Timer? _loopTimer;
  Timer? _musicTimer;
  final Random _rng = Random();

  RewardedAd? _rewardedAd;
  InterstitialAd? _interstitialAd;

  int level = 1;
  int lives = 3;
  int totalScore = 0;
  int levelScore = 0;
  int combo = 0;
  int comboDecayFrames = 0;

  double freezeTimer = 0;
  double squad2Timer = 0;
  double squad3Timer = 0;

  bool isDragonIntro = false;
  double dragonIntroElapsed = 0;
  List<DragonIntroActor> dragons = [];

  RainCloudStage rainStage = RainCloudStage.none;
  Offset rainOrbPos = Offset.zero;
  double rainCloudTimer = 0;
  double rainSpawnAcc = 0;
  List<RainDrop> rainDrops = [];

  String bannerText = '';
  double bannerTimer = 0;

  bool isLevelCompleted = false;
  bool isGameOver = false;
  bool isShowingAd = false;
  bool isSettingsOpen = false;
  bool swapControls = false;
  SoundLevel soundLevel = SoundLevel.high;
  int _musicStep = 0;
  bool hasUsedRewardThisRun = false;
  int invulnFrames = 0;
  double shakeIntensity = 0;
  double worldTime = 0;

  Size arenaSize = const Size(360, 560);
  double playerX = 180;

  Offset joystickDelta = Offset.zero;
  double get moveDir => joystickDelta.dx.clamp(-1.0, 1.0);

  List<WaterJetLine> waterLines = [];
  List<FlameOrb> flames = [];
  List<StaticObstacleFan> fans = [];
  List<BonusPickup> bonuses = [];
  List<EffectParticle> particles = [];
  List<SmokePuff> smokePuffs = [];

  _Strings get _s {
    if (mounted) {
      return _Strings.fromLocale(Localizations.localeOf(context));
    }
    return _Strings.fromLocale(WidgetsBinding.instance.platformDispatcher.locale);
  }

  @override
  void initState() {
    super.initState();
    _loadRewardedAd();
    _loadInterstitialAd();
    _startLevel(1, resetTotalScore: true, resetLives: true);
    _loopTimer = Timer.periodic(const Duration(milliseconds: 16), (_) => _onTick());
    _musicTimer = Timer.periodic(const Duration(milliseconds: 240), (_) {
      if (!mounted || isGameOver || isLevelCompleted || isShowingAd || isSettingsOpen) return;
      _SynthAudioEngine.playMusicStep(soundLevel, _musicStep++);
    });
  }

  void _loadRewardedAd() {
    if (_rewardedAd != null) return;
    RewardedAd.load(
      adUnitId: AdIds.rewardedAndroid,
      request: const AdRequest(),
      rewardedAdLoadCallback: RewardedAdLoadCallback(
        onAdLoaded: (ad) => _rewardedAd = ad,
        onAdFailedToLoad: (_) => _rewardedAd = null,
      ),
    );
  }

  void _loadInterstitialAd() {
    if (_interstitialAd != null) return;
    InterstitialAd.load(
      adUnitId: AdIds.interstitialAndroid,
      request: const AdRequest(),
      adLoadCallback: InterstitialAdLoadCallback(
        onAdLoaded: (ad) => _interstitialAd = ad,
        onAdFailedToLoad: (_) => _interstitialAd = null,
      ),
    );
  }

  void _showEndOfLevelAd(VoidCallback onAfterAd) {
    if (_interstitialAd == null) {
      _loadInterstitialAd();
      onAfterAd();
      return;
    }

    final ad = _interstitialAd!;
    _interstitialAd = null;
    isShowingAd = true;

    ad.fullScreenContentCallback = FullScreenContentCallback(
      onAdDismissedFullScreenContent: (a) {
        a.dispose();
        _loadInterstitialAd();
        if (mounted) {
          setState(() => isShowingAd = false);
        }
        onAfterAd();
      },
      onAdFailedToShowFullScreenContent: (a, _) {
        a.dispose();
        _loadInterstitialAd();
        if (mounted) {
          setState(() => isShowingAd = false);
        }
        onAfterAd();
      },
    );
    ad.show();
  }

  void _watchRewardedAd() {
    if (hasUsedRewardThisRun) return;
    if (_rewardedAd == null) {
      _loadRewardedAd();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(_s.adPreparing)),
      );
      return;
    }

    final ad = _rewardedAd!;
    _rewardedAd = null;
    bool earnedReward = false;
    isShowingAd = true;

    ad.fullScreenContentCallback = FullScreenContentCallback(
      onAdDismissedFullScreenContent: (a) {
        a.dispose();
        _loadRewardedAd();
        if (mounted) {
          setState(() {
            isShowingAd = false;
            if (earnedReward) {
              hasUsedRewardThisRun = true;
              lives = 3;
              isGameOver = false;
              invulnFrames = 85;
              waterLines.clear();
              joystickDelta = Offset.zero;
              playerX = arenaSize.width * 0.5;
            }
          });
        }
      },
      onAdFailedToShowFullScreenContent: (a, _) {
        a.dispose();
        _loadRewardedAd();
        if (mounted) {
          setState(() => isShowingAd = false);
        }
      },
    );

    ad.show(
      onUserEarnedReward: (_, __) {
        earnedReward = true;
      },
    );
  }

  void _showBanner(String text) {
    bannerText = text;
    bannerTimer = 2.0;
  }

  List<double> _activeFirefighterXs() {
    final w = arenaSize.width;
    final mainX = playerX.clamp(36.0, w - 36.0);
    return [mainX];
  }

  int _currentDropletCount() {
    if (squad3Timer > 0) return 9;
    if (squad2Timer > 0) return 6;
    return 3;
  }

  void _startLevel(int targetLevel, {bool resetTotalScore = false, bool resetLives = false}) {
    final clampedLevel = targetLevel.clamp(1, AdIds.maxLevel);
    level = clampedLevel;
    levelScore = 0;
    combo = 0;
    comboDecayFrames = 0;
    freezeTimer = 0;
    squad2Timer = 0;
    squad3Timer = 0;
    rainStage = RainCloudStage.none;
    rainCloudTimer = 0;
    rainDrops.clear();
    bannerTimer = 0;
    isLevelCompleted = false;
    joystickDelta = Offset.zero;

    if (resetTotalScore) totalScore = 0;
    if (resetLives) {
      lives = 3;
      hasUsedRewardThisRun = false;
    }

    isGameOver = false;
    waterLines.clear();
    bonuses.clear();
    particles.clear();
    smokePuffs.clear();
    flames.clear();
    invulnFrames = 55;

    final w = arenaSize.width;
    final h = arenaSize.height;
    final floorY = h - 34;
    playerX = w * 0.5;

    const fanOrder = [
      FanVariant.turbine,
      FanVariant.industrial,
      FanVariant.aero,
      FanVariant.vent,
    ];
    final depthFactor = ((clampedLevel - 1) / 8.0).clamp(0.0, 1.0);
    final fanCount = clampedLevel <= 2 ? 2 : 3;
    final nextFans = <StaticObstacleFan>[];

    final baseWidth = (44.0 + depthFactor * 24.0) * (w / 360.0);
    final baseHeight = 26.0 + depthFactor * 12.0;
    final baseY = h * (0.24 + depthFactor * 0.22);

    final topRowCount = min(2, fanCount);
    final topSlotFractions = topRowCount == 1 ? [0.5] : [0.22, 0.78];

    for (int i = 0; i < fanCount; i++) {
      final variant = fanOrder[(clampedLevel + i) % fanOrder.length];
      final sizeVar = 0.94 + ((clampedLevel + i) % 2) * 0.1;
      final fw = (baseWidth * sizeVar).roundToDouble();
      final fh = (baseHeight * sizeVar).roundToDouble();
      final jitterX = (((clampedLevel * 17 + i * 31) % 15) - 7).toDouble();

      double cx;
      double fy;
      if (i < topRowCount) {
        final staggerY = (i.isEven ? -1.0 : 1.0) * (6.0 + depthFactor * 8.0);
        cx = w * topSlotFractions[i] + jitterX;
        fy = (baseY + staggerY).clamp(h * 0.20, h * 0.48);
      } else {
        final lowerSide = clampedLevel.isEven ? 0.34 : 0.66;
        cx = w * lowerSide + jitterX * 0.6;
        fy = (h * (0.56 + depthFactor * 0.12)).clamp(h * 0.54, max(h * 0.56, floorY - fh - 46));
      }

      final fx = (cx - fw * 0.5).clamp(14.0, max(16.0, w - fw - 14.0));
      nextFans.add(
        StaticObstacleFan(
          rect: Rect.fromLTWH(fx.toDouble(), fy.toDouble(), fw.toDouble(), fh.toDouble()),
          variant: variant,
        ),
      );
    }
    fans = nextFans;

    final topY = max(46.0, h * 0.10);
    isDragonIntro = true;
    dragonIntroElapsed = 0;
    dragons = [
      DragonIntroActor(
        pos: Offset(-46, topY),
        facingRight: true,
      ),
      DragonIntroActor(
        pos: Offset(w + 46, topY + 12),
        facingRight: false,
      ),
    ];
    _showBanner(_s.dragonIntroBanner);
    setState(() {});
  }

  void _spawnFlamesFromDragon(DragonIntroActor dragon, int flameIndex) {
    final speedCurve = min(level - 1, 140) * 2.8;
    final baseSpeed = 58.0 + speedCurve;
    final angleDeg = -25.0 + _rng.nextDouble() * 110.0;
    final rad = angleDeg * pi / 180.0;
    final dirX = dragon.facingRight ? cos(rad) : -cos(rad);
    final dirY = sin(rad);
    final speedMag = baseSpeed * (0.85 + _rng.nextDouble() * 0.35);

    final mouthPos = Offset(
      dragon.pos.dx + (dragon.facingRight ? 26 : -26),
      dragon.pos.dy + 6,
    );

    _spawnSparks(mouthPos, const Color(0xFFFB923C), 14);

    flames.add(
      FlameOrb(
        pos: mouthPos,
        vel: Offset(dirX * speedMag * 1.35, dirY * speedMag * 1.4),
        radius: 27.2,
        tier: 3,
        armor: level >= 2 && flameIndex == 0 ? 2 : 1,
        phase: _rng.nextDouble() * pi * 2,
        spinAngle: _rng.nextDouble() * pi * 2,
        spinSpeed: (dragon.facingRight ? 1.0 : -1.0) * (3.0 + min(level, 120) * 0.12),
      ),
    );
  }

  void _updateDragons(double dt, double w) {
    if (dragons.isEmpty) return;

    dragonIntroElapsed += dt;
    final targetLeftX = w * 0.24;
    final targetRightX = w * 0.76;
    int nextFlameIdx = flames.length;
    final totalToLaunch = min(1 + (level ~/ 2), 4);

    for (int i = 0; i < dragons.length; i++) {
      final d = dragons[i];
      if (!d.hasLaunched && !d.watching && !d.exiting) {
        final goalX = d.facingRight ? targetLeftX : targetRightX;
        final dx = goalX - d.pos.dx;
        if (dx.abs() > 6) {
          d.pos = Offset(d.pos.dx + dx.sign * 210 * dt, d.pos.dy);
        } else {
          d.pos = Offset(goalX, d.pos.dy);
          d.breathTimer += dt;
          if (_rng.nextDouble() < 0.65) {
            _spawnSparks(
              Offset(d.pos.dx + (d.facingRight ? 26 : -26), d.pos.dy + 6),
              const Color(0xFFFACC15),
              2,
            );
          }
          if (d.breathTimer >= 0.42 + i * 0.14) {
            final countForThis = i == 0 ? (totalToLaunch / 2).ceil() : (totalToLaunch / 2).floor();
            for (int k = 0; k < max(1, countForThis); k++) {
              _spawnFlamesFromDragon(d, nextFlameIdx++);
            }
            d.hasLaunched = true;
            d.watching = true;
            d.watchTimer = 5.0;
            HapticFeedback.mediumImpact();
          }
        }
      } else if (d.watching) {
        d.watchTimer -= dt;
        if (d.watchTimer <= 0) {
          d.watching = false;
          d.exiting = true;
        }
      } else if (d.exiting) {
        final exitSpeed = 240 * dt;
        if (d.facingRight) {
          d.pos = Offset(d.pos.dx - exitSpeed, d.pos.dy - 85 * dt);
        } else {
          d.pos = Offset(d.pos.dx + exitSpeed, d.pos.dy - 85 * dt);
        }
      }
    }

    if (isDragonIntro && dragons.every((d) => d.hasLaunched)) {
      if (flames.isEmpty) {
        final count = min(1 + (level ~/ 2), 4);
        for (int k = 0; k < count; k++) {
          _spawnFlamesFromDragon(dragons.first, k);
        }
      }
      isDragonIntro = false;
    }

    dragons.removeWhere(
      (d) => d.exiting && (d.pos.dx < -75 || d.pos.dx > w + 75 || d.pos.dy < -65),
    );
  }

  void _onNextLevelPressed() {
    final completed = level;
    if (completed >= AdIds.maxLevel) {
      _startLevel(1, resetTotalScore: true, resetLives: true);
      return;
    }
    if (completed % 4 == 0) {
      _showEndOfLevelAd(() {
        _startLevel(completed + 1, resetTotalScore: false, resetLives: false);
      });
    } else {
      _startLevel(completed + 1, resetTotalScore: false, resetLives: false);
    }
  }

  void _fireWater() {
    if (isGameOver || isLevelCompleted || isDragonIntro || isShowingAd || isSettingsOpen) return;
    final shooters = _activeFirefighterXs();
    if (waterLines.length >= shooters.length) return;

    final floorY = arenaSize.height - 34;
    final drops = _currentDropletCount();
    waterLines = shooters
        .map(
          (x) => WaterJetLine(
            x: x,
            topY: floorY - 36,
            bottomY: floorY - 36,
            dropletCount: drops,
          ),
        )
        .toList();

    for (final x in shooters) {
      _spawnJetSpray(Offset(x, floorY - 42), 8);
    }
    _SynthAudioEngine.playWaterShoot(soundLevel);
    HapticFeedback.lightImpact();
  }

  void _addPoints(int pts) {
    levelScore += pts;
    totalScore += pts;
  }

  void _spawnJetSpray(Offset origin, int count) {
    for (int i = 0; i < count; i++) {
      particles.add(
        EffectParticle(
          pos: origin,
          vel: Offset((_rng.nextDouble() - 0.5) * 90, -140 - _rng.nextDouble() * 140),
          life: 0.25 + _rng.nextDouble() * 0.2,
          maxLife: 0.45,
          color: const Color(0xFF38BDF8),
          size: 3.4,
        ),
      );
    }
  }

  void _spawnSparks(Offset origin, Color color, int count) {
    for (int i = 0; i < count; i++) {
      final angle = _rng.nextDouble() * pi * 2;
      final speed = 45 + _rng.nextDouble() * 165;
      final life = 0.25 + _rng.nextDouble() * 0.35;
      particles.add(
        EffectParticle(
          pos: origin,
          vel: Offset(cos(angle) * speed, sin(angle) * speed),
          life: life,
          maxLife: life,
          color: color,
          size: 3.2,
        ),
      );
    }
  }

  void _spawnExtinguishSmoke(Offset origin) {
    for (int i = 0; i < 16; i++) {
      final angle = -pi * 0.5 + (_rng.nextDouble() - 0.5) * 1.4;
      final speed = 25 + _rng.nextDouble() * 65;
      final life = 0.85 + _rng.nextDouble() * 0.65;
      smokePuffs.add(
        SmokePuff(
          pos: Offset(origin.dx + (_rng.nextDouble() - 0.5) * 16, origin.dy + (_rng.nextDouble() - 0.5) * 12),
          vel: Offset(cos(angle) * speed, sin(angle) * speed - 20),
          radius: 7 + _rng.nextDouble() * 9,
          grow: 18 + _rng.nextDouble() * 14,
          life: life,
          maxLife: life,
        ),
      );
    }
  }

  void _maybeDropBonus(Offset pos) {
    if (_rng.nextDouble() > 0.08) return;
    const kinds = BonusKind.values;
    final kind = kinds[_rng.nextInt(kinds.length)];
    bonuses.add(
      BonusPickup(
        pos: pos,
        vy: 88,
        kind: kind,
      ),
    );
  }

  void _startRainCloudSequence() {
    final floorY = arenaSize.height - 34;
    rainStage = RainCloudStage.orbRising;
    rainOrbPos = Offset(playerX.clamp(36.0, arenaSize.width - 36.0), floorY - 36);
    rainCloudTimer = 0;
    rainSpawnAcc = 0;
    rainDrops.clear();
    _spawnSparks(rainOrbPos, Colors.cyanAccent, 12);
  }

  void _collectBonus(BonusPickup b) {
    final s = _s;
    HapticFeedback.mediumImpact();
    switch (b.kind) {
      case BonusKind.freeze5:
        freezeTimer = max(freezeTimer, 5.0);
        _spawnSparks(b.pos, Colors.cyanAccent, 14);
        _showBanner(s.freeze5Banner);
        break;
      case BonusKind.freeze10:
        freezeTimer = max(freezeTimer, 10.0);
        _spawnSparks(b.pos, Colors.lightBlueAccent, 16);
        _showBanner(s.freeze10Banner);
        break;
      case BonusKind.rainCloud:
        _startRainCloudSequence();
        _showBanner(s.rainCloudBanner);
        break;
      case BonusKind.squad2:
        squad3Timer = 0;
        squad2Timer = 6.0;
        _spawnSparks(b.pos, Colors.orangeAccent, 14);
        _showBanner(s.squad2Banner);
        break;
      case BonusKind.squad3:
        squad2Timer = 0;
        squad3Timer = 5.0;
        _spawnSparks(b.pos, Colors.amberAccent, 16);
        _showBanner(s.squad3Banner);
        break;
    }
  }

  void _emitSplitFlames(FlameOrb f, List<FlameOrb> targetList) {
    _spawnSparks(f.pos, const Color(0xFFFB923C), 14);
    _maybeDropBonus(f.pos);

    if (f.tier > 1) {
      final newTier = f.tier - 1;
      final newRadius = f.radius * 0.68;
      final minVx = (64.0 + min(level - 1, 140) * 2.8).clamp(62.0, 175.0);
      final vxMag = max(minVx, f.vel.dx.abs() * 1.08);
      targetList.add(
        FlameOrb(
          pos: Offset(f.pos.dx - 10, f.pos.dy),
          vel: Offset(-vxMag, -160),
          radius: newRadius,
          tier: newTier,
          armor: 1,
          hitCooldown: 10,
          phase: f.phase + 0.8,
          spinAngle: f.spinAngle,
          spinSpeed: -f.spinSpeed.abs(),
        ),
      );
      targetList.add(
        FlameOrb(
          pos: Offset(f.pos.dx + 10, f.pos.dy),
          vel: Offset(vxMag, -160),
          radius: newRadius,
          tier: newTier,
          armor: 1,
          hitCooldown: 10,
          phase: f.phase + 1.6,
          spinAngle: f.spinAngle,
          spinSpeed: f.spinSpeed.abs(),
        ),
      );
    } else {
      _spawnSparks(f.pos, Colors.cyanAccent, 10);
      _spawnExtinguishSmoke(f.pos);
      _SynthAudioEngine.playExtinguishWhoosh(soundLevel);
      _addPoints(45 * level * max(1, combo));
    }
  }

  List<Offset> _dropletCentersForLine(WaterJetLine line) {
    final floorStartY = line.bottomY;
    const ceilingY = 12.0;
    final leadY = line.topY.clamp(ceilingY, floorStartY);
    final count = max(1, line.dropletCount);
    const gapSpacing = 34.0;

    final centers = <Offset>[];
    for (int i = 0; i < count; i++) {
      final dy = leadY + i * gapSpacing;
      if (dy <= floorStartY + 2) {
        centers.add(Offset(line.x, dy));
      }
    }
    if (centers.isEmpty) {
      centers.add(Offset(line.x, leadY));
    }
    return centers;
  }

  void _onTick() {
    if (!mounted || isGameOver || isLevelCompleted || isShowingAd || isSettingsOpen) return;
    const dt = 1 / 60;
    worldTime += dt;

    final w = arenaSize.width;
    final h = arenaSize.height;
    final floorY = h - 34;
    final cloudY = max(44.0, h * 0.11);

    if (invulnFrames > 0) invulnFrames--;
    if (shakeIntensity > 0) shakeIntensity = max(0, shakeIntensity - 24 * dt);
    if (freezeTimer > 0) freezeTimer = max(0, freezeTimer - dt);
    if (squad2Timer > 0) squad2Timer = max(0, squad2Timer - dt);
    if (squad3Timer > 0) squad3Timer = max(0, squad3Timer - dt);
    if (bannerTimer > 0) bannerTimer = max(0, bannerTimer - dt);

    if (comboDecayFrames > 0) {
      comboDecayFrames--;
      if (comboDecayFrames == 0) combo = 0;
    }

    _updateDragons(dt, w);

    final isFrozen = freezeTimer > 0;
    final levelFactor = 1.0 + min(level - 1, 140) * 0.035;

    playerX = (playerX + moveDir * 320 * dt).clamp(36.0, w - 36.0);
    final shooters = _activeFirefighterXs();
    final mainFighterCenter = Offset(shooters.first, floorY - 30);

    if (rainStage == RainCloudStage.orbRising) {
      rainOrbPos = Offset(rainOrbPos.dx, rainOrbPos.dy - 540 * dt);
      if (_rng.nextDouble() < 0.7) {
        particles.add(
          EffectParticle(
            pos: rainOrbPos,
            vel: Offset((_rng.nextDouble() - 0.5) * 60, 40 + _rng.nextDouble() * 50),
            life: 0.22,
            maxLife: 0.22,
            color: Colors.cyanAccent,
            size: 3.4,
          ),
        );
      }
      if (rainOrbPos.dy <= cloudY) {
        rainOrbPos = Offset(rainOrbPos.dx, cloudY);
        rainStage = RainCloudStage.raining;
        rainCloudTimer = 4.2;
        shakeIntensity = max(shakeIntensity, 6.5);
        _spawnSparks(rainOrbPos, Colors.lightBlueAccent, 26);
        HapticFeedback.mediumImpact();
      }
    } else if (rainStage == RainCloudStage.raining) {
      rainCloudTimer -= dt;
      rainSpawnAcc += dt;
      final cloudCenterX = (w * 0.5 + sin(worldTime * 1.4) * (w * 0.24)).clamp(70.0, w - 70.0);
      while (rainSpawnAcc >= 0.055) {
        rainSpawnAcc -= 0.055;
        final dropX = cloudCenterX + (_rng.nextDouble() - 0.5) * 116;
        rainDrops.add(
          RainDrop(
            pos: Offset(dropX, cloudY + 14),
            vy: 340 + _rng.nextDouble() * 110,
            length: 11 + _rng.nextDouble() * 6,
          ),
        );
      }
      if (rainCloudTimer <= 0) {
        rainStage = RainCloudStage.none;
        rainDrops.clear();
      }
    }

    final remainingDrops = <RainDrop>[];
    final dropHitFlameIndices = <int>{};
    for (final d in rainDrops) {
      d.pos = Offset(d.pos.dx, d.pos.dy + d.vy * dt);
      if (d.pos.dy > floorY) continue;

      bool hitAny = false;
      for (int idx = 0; idx < flames.length; idx++) {
        final f = flames[idx];
        if (f.hitCooldown > 0) continue;
        final dx = (d.pos.dx - f.pos.dx).abs();
        final dy = (d.pos.dy - f.pos.dy).abs();
        if (dx <= f.radius + 3 && dy <= f.radius + d.length * 0.5) {
          dropHitFlameIndices.add(idx);
          hitAny = true;
          _spawnSparks(d.pos, Colors.lightBlueAccent, 7);
          break;
        }
      }
      if (!hitAny) {
        remainingDrops.add(d);
      }
    }
    rainDrops = remainingDrops;

    final nextLines = <WaterJetLine>[];
    for (final line in waterLines) {
      if (!line.anchoredAtTop) {
        line.topY -= 420 * dt;
        if (_rng.nextDouble() < 0.65) {
          particles.add(
            EffectParticle(
              pos: Offset(line.x + (_rng.nextDouble() - 0.5) * 10, line.topY + 10),
              vel: Offset((_rng.nextDouble() - 0.5) * 45, 90 + _rng.nextDouble() * 80),
              life: 0.22,
              maxLife: 0.22,
              color: const Color(0xFF7DD3FC),
              size: 3.2,
            ),
          );
        }
        if (line.topY <= 12) {
          line.topY = 12;
          line.anchoredAtTop = true;
          line.anchorTimer = 0.22;
          HapticFeedback.selectionClick();
        }
        nextLines.add(line);
      } else {
        line.anchorTimer -= dt;
        if (line.anchorTimer > 0) {
          nextLines.add(line);
        }
      }
    }
    waterLines = nextLines;

    final remainingBonuses = <BonusPickup>[];
    for (final b in bonuses) {
      b.pos = Offset(b.pos.dx, b.pos.dy + b.vy * dt);
      bool picked = false;
      for (final sx in shooters) {
        final sCenter = Offset(sx, floorY - 30);
        if ((b.pos - sCenter).distance <= b.radius + 36) {
          _collectBonus(b);
          picked = true;
          break;
        }
      }
      if (!picked && b.pos.dy < floorY + 12) {
        remainingBonuses.add(b);
      }
    }
    bonuses = remainingBonuses;

    particles.removeWhere((p) {
      p.pos += p.vel * dt;
      p.life -= dt;
      return p.life <= 0;
    });

    smokePuffs.removeWhere((s) {
      s.pos += s.vel * dt;
      s.vel = Offset(s.vel.dx * 0.96, s.vel.dy);
      s.radius += s.grow * dt;
      s.life -= dt;
      return s.life <= 0;
    });

    final gravity = isFrozen ? 0.0 : (205.0 * levelFactor);
    final nextFlames = <FlameOrb>[];
    bool hitMainPlayer = false;

    for (int fIdx = 0; fIdx < flames.length; fIdx++) {
      final f = flames[fIdx];
      if (f.hitCooldown > 0) f.hitCooldown--;
      if (!isFrozen) {
        f.phase += 6.5 * dt;
        f.spinAngle += f.spinSpeed * dt;
        f.pos = Offset(
          f.pos.dx + f.vel.dx * dt,
          f.pos.dy + f.vel.dy * dt,
        );
        f.vel = Offset(f.vel.dx, f.vel.dy + gravity * dt);

        if (f.pos.dx - f.radius < 8) {
          f.pos = Offset(8 + f.radius, f.pos.dy);
          f.vel = Offset(f.vel.dx.abs(), f.vel.dy);
          f.spinSpeed = f.spinSpeed.abs();
        } else if (f.pos.dx + f.radius > w - 8) {
          f.pos = Offset(w - 8 - f.radius, f.pos.dy);
          f.vel = Offset(-f.vel.dx.abs(), f.vel.dy);
          f.spinSpeed = -f.spinSpeed.abs();
        }

        if (f.pos.dy + f.radius > floorY) {
          f.pos = Offset(f.pos.dx, floorY - f.radius);
          final bounceVy = -((250.0 + f.tier * 40.0) * levelFactor).clamp(235.0, 445.0);
          f.vel = Offset(f.vel.dx, bounceVy);
        }

        if (f.pos.dy - f.radius < 12) {
          f.pos = Offset(f.pos.dx, 12 + f.radius);
          f.vel = Offset(f.vel.dx, f.vel.dy.abs());
        }

        for (final fan in fans) {
          final closestX = f.pos.dx.clamp(fan.rect.left, fan.rect.right);
          final closestY = f.pos.dy.clamp(fan.rect.top, fan.rect.bottom);
          final dx = f.pos.dx - closestX;
          final dy = f.pos.dy - closestY;
          if (dx * dx + dy * dy < f.radius * f.radius) {
            if (dy.abs() >= dx.abs()) {
              if (f.pos.dy < fan.rect.center.dy) {
                f.pos = Offset(f.pos.dx, fan.rect.top - f.radius);
                f.vel = Offset(f.vel.dx, -f.vel.dy.abs());
              } else {
                f.pos = Offset(f.pos.dx, fan.rect.bottom + f.radius);
                f.vel = Offset(f.vel.dx, f.vel.dy.abs());
              }
            } else {
              if (f.pos.dx < fan.rect.center.dx) {
                f.pos = Offset(fan.rect.left - f.radius, f.pos.dy);
                f.vel = Offset(-f.vel.dx.abs(), f.vel.dy);
                f.spinSpeed = -f.spinSpeed.abs();
              } else {
                f.pos = Offset(fan.rect.right + f.radius, f.pos.dy);
                f.vel = Offset(f.vel.dx.abs(), f.vel.dy);
                f.spinSpeed = f.spinSpeed.abs();
              }
            }
          }
        }
      }

      bool splitNow = false;

      if (dropHitFlameIndices.contains(fIdx) && f.hitCooldown == 0) {
        f.hitCooldown = 10;
        f.armor = 0;
        combo += 1;
        comboDecayFrames = 150;
        _addPoints(25 * level * max(1, combo));
        splitNow = true;
      }

      if (!splitNow && f.hitCooldown == 0) {
        for (int i = waterLines.length - 1; i >= 0; i--) {
          final line = waterLines[i];
          final droplets = _dropletCentersForLine(line);
          bool hitByDroplet = false;
          for (final dropPt in droplets) {
            if ((dropPt - f.pos).distance <= f.radius + 18) {
              hitByDroplet = true;
              break;
            }
          }

          if (hitByDroplet) {
            f.hitCooldown = 8;
            f.armor -= 1;
            combo += 1;
            comboDecayFrames = 150;
            final mult = max(1, combo);
            _addPoints(20 * level * mult);
            shakeIntensity = max(shakeIntensity, 4.0);
            _spawnSparks(f.pos, const Color(0xFF38BDF8), 10);
            HapticFeedback.selectionClick();

            if (!line.anchoredAtTop) {
              waterLines.removeAt(i);
            }

            if (f.armor <= 0) {
              splitNow = true;
            }
            break;
          }
        }
      }

      if (splitNow) {
        _emitSplitFlames(f, nextFlames);
      } else {
        nextFlames.add(f);
      }

      if (invulnFrames == 0) {
        if ((f.pos - mainFighterCenter).distance <= f.radius + 20) {
          hitMainPlayer = true;
        }
      }
    }

    flames = nextFlames;

    if (hitMainPlayer) {
      _handleDamage();
    } else if (!isGameOver && !isDragonIntro && flames.isEmpty) {
      _addPoints(100 * level);
      shakeIntensity = 6.0;
      isLevelCompleted = true;
      waterLines.clear();
      bonuses.clear();
      rainStage = RainCloudStage.none;
      rainDrops.clear();
      dragons.clear();
      joystickDelta = Offset.zero;
      _SynthAudioEngine.playVictoryFanfare(soundLevel);
      HapticFeedback.mediumImpact();
      setState(() {});
      return;
    }

    setState(() {});
  }

  void _handleDamage() {
    HapticFeedback.heavyImpact();
    shakeIntensity = 11.0;
    combo = 0;
    lives -= 1;
    waterLines.clear();

    if (lives > 0) {
      invulnFrames = 80;
      joystickDelta = Offset.zero;
      playerX = arenaSize.width * 0.5;
    } else {
      isGameOver = true;
      joystickDelta = Offset.zero;
      _loadRewardedAd();
    }
  }

  @override
  void dispose() {
    _loopTimer?.cancel();
    _musicTimer?.cancel();
    _rewardedAd?.dispose();
    _interstitialAd?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = _s;
    final hue = (level * 38) % 360;
    final levelAccent = HSVColor.fromAHSV(1.0, hue.toDouble(), 0.80, 0.96).toColor();

    final joystickWidget = _HorizontalJoystick(
      delta: joystickDelta,
      onChanged: (d) {
        setState(() {
          joystickDelta = d;
        });
      },
    );

    final sprayButtonWidget = Expanded(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 186),
        child: GestureDetector(
          onTapDown: (_) => _fireWater(),
          child: Container(
            height: 94,
            decoration: BoxDecoration(
              color: squad3Timer > 0
                  ? Colors.amberAccent
                  : (squad2Timer > 0 ? Colors.cyanAccent : const Color(0xFF38BDF8)),
              borderRadius: BorderRadius.circular(22),
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFF38BDF8).withOpacity(0.32),
                  blurRadius: 12,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Stack(
              alignment: Alignment.center,
              children: [
                const SizedBox(
                  width: 96,
                  height: 76,
                  child: CustomPaint(painter: _HoseSprayIconPainter()),
                ),
                if (squad2Timer > 0 || squad3Timer > 0)
                  Positioned(
                    top: 6,
                    right: 10,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                      decoration: BoxDecoration(
                        color: const Color(0xFF0A1219).withOpacity(0.85),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        squad3Timer > 0 ? '3X' : '2X',
                        style: const TextStyle(
                          color: Colors.amberAccent,
                          fontSize: 10,
                          fontWeight: FontWeight.w900,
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

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Container(
              height: 64,
              padding: const EdgeInsets.symmetric(horizontal: 14),
              decoration: const BoxDecoration(
                color: Color(0xFF0E1A24),
                border: Border(bottom: BorderSide(color: Colors.white12)),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        s.level(level),
                        style: const TextStyle(
                          fontWeight: FontWeight.w900,
                          fontSize: 16,
                          letterSpacing: 1.0,
                          color: Colors.white,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        s.levelScoreLabel(levelScore),
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 11.5,
                          color: levelAccent,
                        ),
                      ),
                    ],
                  ),
                  Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        s.totalLabel,
                        style: const TextStyle(
                          fontSize: 9.5,
                          fontWeight: FontWeight.w700,
                          color: Colors.white54,
                          letterSpacing: 0.8,
                        ),
                      ),
                      Text(
                        '$totalScore',
                        style: const TextStyle(
                          fontWeight: FontWeight.w900,
                          fontSize: 18,
                          color: Colors.white,
                        ),
                      ),
                      if (rainStage == RainCloudStage.raining)
                        Text(
                          s.rainCountdown(rainCloudTimer.toStringAsFixed(1)),
                          style: const TextStyle(
                            fontSize: 10.5,
                            fontWeight: FontWeight.w800,
                            color: Color(0xFF7DD3FC),
                          ),
                        )
                      else if (freezeTimer > 0)
                        Text(
                          s.frozenCountdown(freezeTimer.toStringAsFixed(1)),
                          style: const TextStyle(
                            fontSize: 10.5,
                            fontWeight: FontWeight.w800,
                            color: Colors.cyanAccent,
                          ),
                        )
                      else if (combo > 1)
                        Text(
                          s.comboLabel(combo),
                          style: const TextStyle(
                            fontSize: 10.5,
                            fontWeight: FontWeight.w800,
                            color: Colors.amberAccent,
                          ),
                        ),
                    ],
                  ),
                  Row(
                    children: [
                      ...List.generate(3, (i) {
                        final active = i < lives;
                        return Padding(
                          padding: const EdgeInsets.only(left: 3),
                          child: Icon(
                            active ? Icons.favorite_rounded : Icons.favorite_border_rounded,
                            color: active ? Colors.redAccent : Colors.white24,
                            size: 20,
                          ),
                        );
                      }),
                      const SizedBox(width: 8),
                      InkWell(
                        onTap: () {
                          setState(() {
                            isSettingsOpen = !isSettingsOpen;
                            joystickDelta = Offset.zero;
                          });
                        },
                        borderRadius: BorderRadius.circular(10),
                        child: Container(
                          padding: const EdgeInsets.all(6),
                          decoration: BoxDecoration(
                            color: Colors.white.withOpacity(0.08),
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(color: Colors.white12),
                          ),
                          child: const Icon(
                            Icons.settings_rounded,
                            color: Colors.white70,
                            size: 19,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),

            Expanded(
              child: LayoutBuilder(
                builder: (context, constraints) {
                  arenaSize = Size(constraints.maxWidth, constraints.maxHeight);
                  final shakeOffset = shakeIntensity > 0
                      ? Offset(
                          (_rng.nextDouble() - 0.5) * 2 * shakeIntensity,
                          (_rng.nextDouble() - 0.5) * 2 * shakeIntensity,
                        )
                      : Offset.zero;

                  final blink = invulnFrames > 0 && (invulnFrames ~/ 6) % 2 == 0;
                  final shooters = _activeFirefighterXs();
                  final cloudY = max(44.0, arenaSize.height * 0.11);
                  final cloudCenterX =
                      (arenaSize.width * 0.5 + sin(worldTime * 1.4) * (arenaSize.width * 0.24))
                          .clamp(70.0, arenaSize.width - 70.0);

                  return Stack(
                    children: [
                      Transform.translate(
                        offset: shakeOffset,
                        child: CustomPaint(
                          size: arenaSize,
                          painter: _SettlementArenaPainter(
                            level: level,
                            flames: flames,
                            fans: fans,
                            bonuses: bonuses,
                            particles: particles,
                            smokePuffs: smokePuffs,
                            waterLines: waterLines,
                            dropletCentersProvider: _dropletCentersForLine,
                            dragons: dragons,
                            rainStage: rainStage,
                            rainOrbPos: rainOrbPos,
                            rainCloudCenter: Offset(cloudCenterX, cloudY),
                            rainDrops: rainDrops,
                            fighterXs: shooters,
                            isFrozen: freezeTimer > 0,
                            worldTime: worldTime,
                            blink: blink,
                          ),
                        ),
                      ),

                      if (bannerTimer > 0 && !isGameOver && !isLevelCompleted)
                        Positioned(
                          top: 12,
                          left: 20,
                          right: 20,
                          child: Center(
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                              decoration: BoxDecoration(
                                color: Colors.black.withOpacity(0.75),
                                borderRadius: BorderRadius.circular(20),
                                border: Border.all(color: const Color(0xFF38BDF8).withOpacity(0.6)),
                              ),
                              child: Text(
                                bannerText,
                                textAlign: TextAlign.center,
                                style: const TextStyle(
                                  color: Color(0xFF7DD3FC),
                                  fontWeight: FontWeight.w800,
                                  fontSize: 12,
                                  letterSpacing: 0.4,
                                ),
                              ),
                            ),
                          ),
                        ),

                      if (isLevelCompleted && !isGameOver)
                        Container(
                          color: Colors.black.withOpacity(0.84),
                          padding: const EdgeInsets.symmetric(horizontal: 28),
                          child: Center(
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  s.levelCompleteTitle(level),
                                  style: const TextStyle(
                                    fontSize: 26,
                                    fontWeight: FontWeight.w900,
                                    color: Colors.white,
                                    letterSpacing: 1.0,
                                  ),
                                ),
                                const SizedBox(height: 10),
                                Text(
                                  s.scoreSummary(levelScore, totalScore),
                                  style: const TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.w700,
                                    color: Colors.amberAccent,
                                  ),
                                ),
                                const SizedBox(height: 26),
                                SizedBox(
                                  width: double.infinity,
                                  height: 54,
                                  child: ElevatedButton.icon(
                                    onPressed: _onNextLevelPressed,
                                    icon: const Icon(Icons.arrow_forward_rounded),
                                    label: Text(
                                      s.nextLevelButton,
                                      style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 15),
                                    ),
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: Colors.amber,
                                      foregroundColor: Colors.black,
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(14),
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),

                      if (isGameOver)
                        Container(
                          color: Colors.black.withOpacity(0.88),
                          padding: const EdgeInsets.symmetric(horizontal: 28),
                          child: Center(
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  s.outOfLivesTitle(level),
                                  style: const TextStyle(
                                    fontSize: 21,
                                    fontWeight: FontWeight.w900,
                                    color: Colors.white,
                                  ),
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  s.scoreSummary(levelScore, totalScore),
                                  style: const TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w700,
                                    color: Colors.amberAccent,
                                  ),
                                ),
                                const SizedBox(height: 10),
                                Text(
                                  s.gameOverHint,
                                  textAlign: TextAlign.center,
                                  style: const TextStyle(color: Colors.white70, fontSize: 13),
                                ),
                                const SizedBox(height: 22),
                                if (!hasUsedRewardThisRun)
                                  SizedBox(
                                    width: double.infinity,
                                    height: 52,
                                    child: ElevatedButton.icon(
                                      onPressed: _watchRewardedAd,
                                      icon: const Icon(Icons.play_circle_fill_rounded),
                                      label: Text(
                                        s.watchAdForLives,
                                        style: const TextStyle(fontWeight: FontWeight.w900),
                                      ),
                                      style: ElevatedButton.styleFrom(
                                        backgroundColor: Colors.amber,
                                        foregroundColor: Colors.black,
                                        shape: RoundedRectangleBorder(
                                          borderRadius: BorderRadius.circular(14),
                                        ),
                                      ),
                                    ),
                                  ),
                                const SizedBox(height: 12),
                                TextButton(
                                  onPressed: () => _startLevel(1, resetTotalScore: true, resetLives: true),
                                  child: Text(
                                    s.restartFromLevel1,
                                    style: const TextStyle(color: Color(0xFF38BDF8), fontWeight: FontWeight.w700),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),

                      if (isSettingsOpen)
                        Container(
                          color: Colors.black.withOpacity(0.84),
                          padding: const EdgeInsets.symmetric(horizontal: 24),
                          child: Center(
                            child: Container(
                              padding: const EdgeInsets.all(20),
                              decoration: BoxDecoration(
                                color: const Color(0xFF0E1A24),
                                borderRadius: BorderRadius.circular(20),
                                border: Border.all(color: Colors.white12),
                              ),
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  Text(
                                    s.settingsTitle,
                                    textAlign: TextAlign.center,
                                    style: const TextStyle(
                                      fontSize: 18,
                                      fontWeight: FontWeight.w900,
                                      color: Colors.white,
                                      letterSpacing: 1.0,
                                    ),
                                  ),
                                  const SizedBox(height: 16),
                                  Text(
                                    s.soundVolumeLabel,
                                    style: const TextStyle(
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.w800,
                                      color: Colors.white60,
                                    ),
                                  ),
                                  const SizedBox(height: 8),
                                  Row(
                                    children: [
                                      _SoundOptionChip(
                                        label: s.soundHigh,
                                        selected: soundLevel == SoundLevel.high,
                                        onTap: () => setState(() => soundLevel = SoundLevel.high),
                                      ),
                                      const SizedBox(width: 8),
                                      _SoundOptionChip(
                                        label: s.soundMedium,
                                        selected: soundLevel == SoundLevel.medium,
                                        onTap: () => setState(() => soundLevel = SoundLevel.medium),
                                      ),
                                      const SizedBox(width: 8),
                                      _SoundOptionChip(
                                        label: s.soundOff,
                                        selected: soundLevel == SoundLevel.off,
                                        onTap: () => setState(() => soundLevel = SoundLevel.off),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 16),
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                                    decoration: BoxDecoration(
                                      color: Colors.white.withOpacity(0.05),
                                      borderRadius: BorderRadius.circular(14),
                                    ),
                                    child: Row(
                                      children: [
                                        Expanded(
                                          child: Column(
                                            crossAxisAlignment: CrossAxisAlignment.start,
                                            children: [
                                              Text(
                                                s.swapControlsLabel,
                                                style: const TextStyle(
                                                  fontWeight: FontWeight.w800,
                                                  fontSize: 13,
                                                  color: Colors.white,
                                                ),
                                              ),
                                              const SizedBox(height: 2),
                                              Text(
                                                s.swapControlsDesc,
                                                style: const TextStyle(
                                                  fontSize: 11,
                                                  color: Colors.white60,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                        Switch(
                                          value: swapControls,
                                          activeColor: const Color(0xFF38BDF8),
                                          onChanged: (val) => setState(() => swapControls = val),
                                        ),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(height: 18),
                                  SizedBox(
                                    height: 46,
                                    child: ElevatedButton(
                                      onPressed: () => setState(() => isSettingsOpen = false),
                                      style: ElevatedButton.styleFrom(
                                        backgroundColor: const Color(0xFF38BDF8),
                                        foregroundColor: Colors.black,
                                        shape: RoundedRectangleBorder(
                                          borderRadius: BorderRadius.circular(12),
                                        ),
                                      ),
                                      child: Text(
                                        s.closeLabel,
                                        style: const TextStyle(fontWeight: FontWeight.w900),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                    ],
                  );
                },
              ),
            ),

            Container(
              height: 124,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              decoration: const BoxDecoration(
                color: Color(0xFF0B151D),
                border: Border(top: BorderSide(color: Colors.white12)),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: swapControls
                    ? [
                        sprayButtonWidget,
                        const SizedBox(width: 14),
                        joystickWidget,
                      ]
                    : [
                        joystickWidget,
                        const SizedBox(width: 14),
                        sprayButtonWidget,
                      ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SoundOptionChip extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _SoundOptionChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 10),
          decoration: BoxDecoration(
            color: selected ? const Color(0xFF38BDF8) : Colors.white.withOpacity(0.07),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: selected ? const Color(0xFF7DD3FC) : Colors.white12,
            ),
          ),
          child: Text(
            label,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontWeight: FontWeight.w800,
              fontSize: 12.5,
              color: selected ? Colors.black : Colors.white70,
            ),
          ),
        ),
      ),
    );
  }
}

class _HoseSprayIconPainter extends CustomPainter {
  const _HoseSprayIconPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final sx = size.width / 84.0;
    final sy = size.height / 64.0;
    canvas.save();
    canvas.scale(sx, sy);

    final hoseOuter = Paint()
      ..color = const Color(0xFF0F172A)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 10.0
      ..strokeCap = StrokeCap.round;
    final hoseInner = Paint()
      ..color = const Color(0xFF334155)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 5.2
      ..strokeCap = StrokeCap.round;
    final hosePath = Path()
      ..moveTo(5, 53)
      ..cubicTo(14, 53, 20, 44, 28, 38);
    canvas.drawPath(hosePath, hoseOuter);
    canvas.drawPath(hosePath, hoseInner);

    final nozzleOutline = Path()
      ..moveTo(24, 34)
      ..lineTo(40, 23)
      ..lineTo(46, 31)
      ..lineTo(30, 42)
      ..close();
    canvas.drawPath(nozzleOutline, Paint()..color = const Color(0xFF0F172A));

    final nozzleCore = Path()
      ..moveTo(26, 35)
      ..lineTo(39, 26)
      ..lineTo(43, 30)
      ..lineTo(30, 39)
      ..close();
    canvas.drawPath(nozzleCore, Paint()..color = const Color(0xFFFACC15));

    final jetTop = Path()
      ..moveTo(44, 25)
      ..cubicTo(56, 15, 68, 11, 80, 9);
    canvas.drawPath(
      jetTop,
      Paint()
        ..color = Colors.white
        ..style = PaintingStyle.stroke
        ..strokeWidth = 5.5
        ..strokeCap = StrokeCap.round,
    );

    final jetMid = Path()
      ..moveTo(45, 29)
      ..cubicTo(58, 23, 70, 22, 82, 23);
    canvas.drawPath(
      jetMid,
      Paint()
        ..color = const Color(0xFFE0F2FE)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 5.0
        ..strokeCap = StrokeCap.round,
    );

    final jetBot = Path()
      ..moveTo(43, 33)
      ..cubicTo(55, 32, 66, 35, 78, 41);
    canvas.drawPath(
      jetBot,
      Paint()
        ..color = const Color(0xFFBAE6FD)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4.2
        ..strokeCap = StrokeCap.round,
    );

    canvas.drawCircle(const Offset(63, 8), 3.2, Paint()..color = Colors.white);
    canvas.drawCircle(const Offset(76, 17), 3.6, Paint()..color = Colors.white);
    canvas.drawCircle(const Offset(69, 33), 3.1, Paint()..color = const Color(0xFFE0F2FE));
    canvas.drawCircle(const Offset(80, 34), 2.6, Paint()..color = Colors.white);

    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _HorizontalJoystick extends StatelessWidget {
  final Offset delta;
  final ValueChanged<Offset> onChanged;

  const _HorizontalJoystick({
    required this.delta,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    const double padWidth = 148;
    const double padHeight = 102;
    const double maxRadius = 46;

    void handleDrag(Offset localPos) {
      final center = const Offset(padWidth / 2, padHeight / 2);
      final dx = (localPos.dx - center.dx).clamp(-maxRadius, maxRadius);
      onChanged(Offset(dx / maxRadius, 0));
    }

    return GestureDetector(
      onPanStart: (details) => handleDrag(details.localPosition),
      onPanUpdate: (details) => handleDrag(details.localPosition),
      onPanEnd: (_) => onChanged(Offset.zero),
      onPanCancel: () => onChanged(Offset.zero),
      child: Container(
        width: padWidth,
        height: padHeight,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(51),
          color: Colors.white.withOpacity(0.08),
          border: Border.all(color: Colors.white24, width: 2),
        ),
        child: Stack(
          alignment: Alignment.center,
          children: [
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 14),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Icon(Icons.chevron_left_rounded, color: Colors.white30, size: 22),
                  Icon(Icons.chevron_right_rounded, color: Colors.white30, size: 22),
                ],
              ),
            ),
            Transform.translate(
              offset: Offset(delta.dx * maxRadius, 0),
              child: Container(
                width: 52,
                height: 52,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: delta.dx.abs() > 0.05
                      ? Colors.cyanAccent.withOpacity(0.88)
                      : Colors.white.withOpacity(0.32),
                  border: Border.all(color: Colors.white54, width: 2),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SettlementArenaPainter extends CustomPainter {
  final int level;
  final List<FlameOrb> flames;
  final List<StaticObstacleFan> fans;
  final List<BonusPickup> bonuses;
  final List<EffectParticle> particles;
  final List<SmokePuff> smokePuffs;
  final List<WaterJetLine> waterLines;
  final List<Offset> Function(WaterJetLine line) dropletCentersProvider;
  final List<DragonIntroActor> dragons;
  final RainCloudStage rainStage;
  final Offset rainOrbPos;
  final Offset rainCloudCenter;
  final List<RainDrop> rainDrops;
  final List<double> fighterXs;
  final bool isFrozen;
  final double worldTime;
  final bool blink;

  _SettlementArenaPainter({
    required this.level,
    required this.flames,
    required this.fans,
    required this.bonuses,
    required this.particles,
    required this.smokePuffs,
    required this.waterLines,
    required this.dropletCentersProvider,
    required this.dragons,
    required this.rainStage,
    required this.rainOrbPos,
    required this.rainCloudCenter,
    required this.rainDrops,
    required this.fighterXs,
    required this.isFrozen,
    required this.worldTime,
    required this.blink,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final floorY = h - 34;

    final terrainPalettes = [
      (
        top: const Color(0xFF1C3829),
        mid: const Color(0xFF152B20),
        bot: const Color(0xFF0F2018),
        grassLight: const Color(0xFF2D5A42),
        grassSoft: const Color(0x2486EFAC),
      ),
      (
        top: const Color(0xFF213A2C),
        mid: const Color(0xFF182D22),
        bot: const Color(0xFF112219),
        grassLight: const Color(0xFF35664B),
        grassSoft: const Color(0x24A7F3D0),
      ),
      (
        top: const Color(0xFF19323D),
        mid: const Color(0xFF132630),
        bot: const Color(0xFF0D1B22),
        grassLight: const Color(0xFF285263),
        grassSoft: const Color(0x217DD3FC),
      ),
      (
        top: const Color(0xFF2A3622),
        mid: const Color(0xFF1F2919),
        bot: const Color(0xFF161E12),
        grassLight: const Color(0xFF475C38),
        grassSoft: const Color(0x21D9F99D),
      ),
    ];
    final pal = terrainPalettes[level % terrainPalettes.length];

    final terrainPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: isFrozen
            ? const [Color(0xFF163C4F), Color(0xFF102B3A), Color(0xFF0A1C26)]
            : [pal.top, pal.mid, pal.bot],
        stops: const [0.0, 0.55, 1.0],
      ).createShader(Rect.fromLTWH(0, 0, w, floorY));
    canvas.drawRect(Rect.fromLTWH(0, 0, w, h), terrainPaint);

    _drawDistantMountains(canvas, w, h * 0.13);
    _drawCurvingRiver(canvas, w, h, floorY);

    final meadowPaint = Paint()..color = pal.grassSoft;
    final patches = [
      (w * 0.18, h * 0.18, 46.0, 20.0, -0.15),
      (w * 0.80, h * 0.19, 48.0, 22.0, 0.12),
      (w * 0.22, h * 0.45, 48.0, 20.0, 0.08),
      (w * 0.78, h * 0.47, 44.0, 21.0, -0.10),
      (w * 0.20, h * 0.77, 54.0, 23.0, -0.06),
      (w * 0.80, h * 0.76, 50.0, 21.0, 0.14),
    ];
    for (final (mx, my, rx, ry, rot) in patches) {
      canvas.save();
      canvas.translate(mx, my);
      canvas.rotate(rot);
      canvas.drawOval(Rect.fromCenter(center: Offset.zero, width: rx * 2, height: ry * 2), meadowPaint);
      canvas.restore();
    }

    final tuftPaint = Paint()
      ..color = pal.grassLight
      ..strokeWidth = 1.4
      ..strokeCap = StrokeCap.round;
    final tufts = [
      Offset(w * 0.10, h * 0.16),
      Offset(w * 0.38, h * 0.17),
      Offset(w * 0.66, h * 0.16),
      Offset(w * 0.90, h * 0.15),
      Offset(w * 0.09, h * 0.39),
      Offset(w * 0.46, h * 0.38),
      Offset(w * 0.91, h * 0.40),
      Offset(w * 0.11, h * 0.73),
      Offset(w * 0.45, h * 0.74),
      Offset(w * 0.88, h * 0.72),
    ];
    for (final g in tufts) {
      canvas.drawLine(Offset(g.dx - 3, g.dy + 2), Offset(g.dx - 5, g.dy - 4), tuftPaint);
      canvas.drawLine(Offset(g.dx, g.dy + 2), Offset(g.dx, g.dy - 6), tuftPaint);
      canvas.drawLine(Offset(g.dx + 3, g.dy + 2), Offset(g.dx + 5, g.dy - 3), tuftPaint);
    }

    _drawCurvedCobblestoneRoads(canvas, w, h, floorY);
    _drawStreetProps(canvas, w, h, floorY);

    final treeSpots = [
      Offset(w * 0.13, h * 0.19),
      Offset(w * 0.87, h * 0.20),
      Offset(w * 0.15, h * 0.77),
      Offset(w * 0.85, h * 0.76),
    ];
    for (int i = 0; i < treeSpots.length; i++) {
      _drawDetailedTree(canvas, treeSpots[i], i);
    }

    canvas.drawRect(
      Rect.fromLTWH(0, floorY, w, h - floorY),
      Paint()..color = const Color(0xFF1B2430),
    );
    canvas.drawLine(
      Offset(0, floorY),
      Offset(w, floorY),
      Paint()
        ..color = isFrozen ? Colors.cyanAccent : const Color(0xFF38BDF8)
        ..strokeWidth = 2.5,
    );

    for (final fan in fans) {
      _drawObstacleFan(canvas, fan);
    }

    for (final d in dragons) {
      _drawDragon(canvas, d);
    }

    if (rainStage == RainCloudStage.orbRising) {
      canvas.drawCircle(rainOrbPos, 14, Paint()..color = Colors.cyanAccent.withOpacity(0.32));
      canvas.drawCircle(rainOrbPos, 9, Paint()..color = const Color(0xFF38BDF8));
      canvas.drawCircle(rainOrbPos, 4.5, Paint()..color = Colors.white);
    } else if (rainStage == RainCloudStage.raining) {
      _drawRainCloud(canvas, rainCloudCenter);
      final dropPaint = Paint()
        ..color = const Color(0xFF7DD3FC)
        ..strokeWidth = 2.4
        ..strokeCap = StrokeCap.round;
      for (final d in rainDrops) {
        canvas.drawLine(d.pos, Offset(d.pos.dx, d.pos.dy + d.length), dropPaint);
      }
    }

    for (final line in waterLines) {
      final droplets = dropletCentersProvider(line);
      for (int i = 0; i < droplets.length; i++) {
        final pt = droplets[i];
        const dropR = 13.2;
        canvas.drawCircle(
          pt,
          dropR + 4.2,
          Paint()..color = const Color(0xFF38BDF8).withOpacity(0.35),
        );
        canvas.drawOval(
          Rect.fromCenter(center: pt, width: dropR * 1.45, height: dropR * 2.1),
          Paint()..color = const Color(0xFF38BDF8),
        );
        canvas.drawOval(
          Rect.fromCenter(center: Offset(pt.dx, pt.dy - 2.4), width: dropR * 0.78, height: dropR * 1.25),
          Paint()..color = Colors.white.withOpacity(0.92),
        );
      }
    }

    for (final b in bonuses) {
      Color fill;
      Color border;
      String? badgeLabel;
      switch (b.kind) {
        case BonusKind.freeze5:
          fill = const Color(0xFF0E7490);
          border = Colors.cyanAccent;
          badgeLabel = '5';
          break;
        case BonusKind.freeze10:
          fill = const Color(0xFF1D4ED8);
          border = Colors.lightBlueAccent;
          badgeLabel = '10';
          break;
        case BonusKind.rainCloud:
          fill = const Color(0xFF0369A1);
          border = const Color(0xFF7DD3FC);
          badgeLabel = null;
          break;
        case BonusKind.squad2:
          fill = const Color(0xFFC2410C);
          border = Colors.orangeAccent;
          badgeLabel = '2X';
          break;
        case BonusKind.squad3:
          fill = const Color(0xFF991B1B);
          border = Colors.amberAccent;
          badgeLabel = '3X';
          break;
      }

      canvas.drawCircle(b.pos, b.radius, Paint()..color = fill);
      canvas.drawCircle(
        b.pos,
        b.radius,
        Paint()
          ..color = border
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.4,
      );

      if (b.kind == BonusKind.rainCloud) {
        final cPaint = Paint()..color = Colors.white;
        canvas.drawCircle(Offset(b.pos.dx - 5.5, b.pos.dy - 1.5), 4.8, cPaint);
        canvas.drawCircle(Offset(b.pos.dx + 5.5, b.pos.dy - 1.5), 4.8, cPaint);
        canvas.drawCircle(Offset(b.pos.dx, b.pos.dy - 5), 6.0, cPaint);
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromLTWH(b.pos.dx - 8.5, b.pos.dy - 1.5, 17, 5.5),
            const Radius.circular(2.8),
          ),
          cPaint,
        );
        final rPaint = Paint()
          ..color = const Color(0xFF7DD3FC)
          ..strokeWidth = 2.0
          ..strokeCap = StrokeCap.round;
        canvas.drawLine(Offset(b.pos.dx - 4.5, b.pos.dy + 5.5), Offset(b.pos.dx - 6, b.pos.dy + 10), rPaint);
        canvas.drawLine(Offset(b.pos.dx, b.pos.dy + 5.5), Offset(b.pos.dx - 1.5, b.pos.dy + 10), rPaint);
        canvas.drawLine(Offset(b.pos.dx + 4.5, b.pos.dy + 5.5), Offset(b.pos.dx + 3, b.pos.dy + 10), rPaint);
      } else if (b.kind == BonusKind.freeze5 || b.kind == BonusKind.freeze10) {
        const clockR = 13.0;
        canvas.drawCircle(b.pos, clockR, Paint()..color = const Color(0xFF082F49));
        canvas.drawCircle(
          b.pos,
          clockR,
          Paint()
            ..color = Colors.white
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.8,
        );
        canvas.drawLine(
          Offset(b.pos.dx, b.pos.dy - clockR),
          Offset(b.pos.dx, b.pos.dy - clockR - 2.8),
          Paint()
            ..color = Colors.white
            ..strokeWidth = 2.2
            ..strokeCap = StrokeCap.round,
        );
        canvas.drawLine(
          Offset(b.pos.dx - 2.6, b.pos.dy - clockR - 2.8),
          Offset(b.pos.dx + 2.6, b.pos.dy - clockR - 2.8),
          Paint()
            ..color = Colors.white
            ..strokeWidth = 1.8
            ..strokeCap = StrokeCap.round,
        );
        final tp = TextPainter(
          text: TextSpan(
            text: badgeLabel!,
            style: const TextStyle(color: Colors.white, fontSize: 10.5, fontWeight: FontWeight.w900),
          ),
          textDirection: TextDirection.ltr,
        )..layout();
        tp.paint(canvas, Offset(b.pos.dx - tp.width / 2, b.pos.dy - tp.height / 2 + 0.5));
      } else {
        final tp = TextPainter(
          text: TextSpan(
            text: badgeLabel!,
            style: const TextStyle(color: Colors.white, fontSize: 10.5, fontWeight: FontWeight.w900),
          ),
          textDirection: TextDirection.ltr,
        )..layout();
        tp.paint(canvas, Offset(b.pos.dx - tp.width / 2, b.pos.dy - tp.height / 2));
      }
    }

    for (final f in flames) {
      _drawFlame(canvas, f);
    }

    for (final p in particles) {
      final alpha = (p.life / p.maxLife).clamp(0.0, 1.0);
      canvas.drawCircle(p.pos, p.size, Paint()..color = p.color.withOpacity(alpha));
    }

    for (final s in smokePuffs) {
      final alpha = (s.life / s.maxLife).clamp(0.0, 1.0) * 0.65;
      canvas.drawCircle(s.pos, s.radius, Paint()..color = const Color(0xFFCBD5E1).withOpacity(alpha));
    }

    if (!blink) {
      for (int i = 0; i < fighterXs.length; i++) {
        _drawFirefighterWithHose(canvas, fighterXs[i], floorY, isMain: i == 0);
      }
    }
  }

  void _drawObstacleFan(Canvas canvas, StaticObstacleFan fan) {
    final r = fan.rect;
    canvas.drawRRect(
      RRect.fromRectAndRadius(r.shift(const Offset(3, 4)), const Radius.circular(8)),
      Paint()..color = Colors.black.withOpacity(0.42),
    );

    Color frameColor;
    Color rimColor;
    Color bladeColor;
    switch (fan.variant) {
      case FanVariant.turbine:
        frameColor = const Color(0xFF1E293B);
        rimColor = const Color(0xFF38BDF8);
        bladeColor = const Color(0xFFBAE6FD);
        break;
      case FanVariant.industrial:
        frameColor = const Color(0xFF27272A);
        rimColor = const Color(0xFFF59E0B);
        bladeColor = const Color(0xFFFDE68A);
        break;
      case FanVariant.aero:
        frameColor = const Color(0xFF162E3B);
        rimColor = const Color(0xFF2DD4BF);
        bladeColor = const Color(0xFF99F6E4);
        break;
      case FanVariant.vent:
        frameColor = const Color(0xFF1F2937);
        rimColor = const Color(0xFF94A3B8);
        bladeColor = const Color(0xFFE2E8F0);
        break;
    }

    final boxRRect = RRect.fromRectAndRadius(r, const Radius.circular(8));
    canvas.drawRRect(boxRRect, Paint()..color = frameColor);
    canvas.drawRRect(
      boxRRect,
      Paint()
        ..color = rimColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.0,
    );

    final screwPaint = Paint()..color = const Color(0xFF64748B);
    for (final pt in [
      Offset(r.left + 4.5, r.top + 4.5),
      Offset(r.right - 4.5, r.top + 4.5),
      Offset(r.left + 4.5, r.bottom - 4.5),
      Offset(r.right - 4.5, r.bottom - 4.5),
    ]) {
      canvas.drawCircle(pt, 1.5, screwPaint);
    }

    final center = r.center;
    final fanR = min(r.width, r.height) * 0.42;
    canvas.drawCircle(center, fanR, Paint()..color = const Color(0xFF090D16));

    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.rotate(worldTime * 12.0);
    final bladePaint = Paint()..color = bladeColor.withOpacity(0.9);
    for (int b = 0; b < 5; b++) {
      canvas.save();
      canvas.rotate((b * 2 * pi) / 5);
      final bladePath = Path()
        ..moveTo(0, 0)
        ..quadraticBezierTo(fanR * 0.42, -fanR * 0.36, fanR * 0.92, -fanR * 0.12)
        ..quadraticBezierTo(fanR * 0.65, fanR * 0.28, 0, 0)
        ..close();
      canvas.drawPath(bladePath, bladePaint);
      canvas.restore();
    }
    canvas.restore();

    canvas.drawCircle(
      center,
      fanR,
      Paint()
        ..color = rimColor.withOpacity(0.8)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.4,
    );
    canvas.drawCircle(
      center,
      fanR * 0.56,
      Paint()
        ..color = rimColor.withOpacity(0.45)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.0,
    );
    canvas.drawCircle(center, fanR * 0.24, Paint()..color = rimColor);
  }

  void _drawDistantMountains(Canvas canvas, double w, double horizonY) {
    final farPath = Path()
      ..moveTo(0, horizonY + 4)
      ..lineTo(0, horizonY - 20)
      ..lineTo(w * 0.14, horizonY - 36)
      ..lineTo(w * 0.29, horizonY - 18)
      ..lineTo(w * 0.48, horizonY - 42)
      ..lineTo(w * 0.67, horizonY - 22)
      ..lineTo(w * 0.85, horizonY - 38)
      ..lineTo(w, horizonY - 21)
      ..lineTo(w, horizonY + 4)
      ..close();

    canvas.drawPath(
      farPath,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: const [Color(0xFF274059), Color(0xFF152433)],
        ).createShader(Rect.fromLTWH(0, horizonY - 46, w, 54)),
    );

    final nearPath = Path()
      ..moveTo(0, horizonY + 6)
      ..lineTo(w * 0.08, horizonY - 14)
      ..lineTo(w * 0.21, horizonY - 29)
      ..lineTo(w * 0.36, horizonY - 11)
      ..lineTo(w * 0.56, horizonY - 27)
      ..lineTo(w * 0.74, horizonY - 13)
      ..lineTo(w * 0.91, horizonY - 26)
      ..lineTo(w, horizonY - 10)
      ..lineTo(w, horizonY + 6)
      ..close();

    canvas.drawPath(
      nearPath,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: const [Color(0xFF334C63), Color(0xFF1A2C3A)],
        ).createShader(Rect.fromLTWH(0, horizonY - 32, w, 40)),
    );

    final snowPaint = Paint()..color = const Color(0xFFE2E8F0).withOpacity(0.52);
    final peaks = [
      (w * 0.21, horizonY - 29, 9.0),
      (w * 0.56, horizonY - 27, 8.5),
      (w * 0.91, horizonY - 26, 7.5),
    ];
    for (final (px, py, ps) in peaks) {
      final cap = Path()
        ..moveTo(px, py)
        ..lineTo(px - ps, py + ps * 0.95)
        ..lineTo(px - ps * 0.3, py + ps * 0.72)
        ..lineTo(px, py + ps * 1.05)
        ..lineTo(px + ps * 0.35, py + ps * 0.75)
        ..lineTo(px + ps, py + ps * 0.95)
        ..close();
      canvas.drawPath(cap, snowPaint);
    }
  }

  void _drawCurvingRiver(Canvas canvas, double w, double h, double floorY) {
    final startX = w * (0.64 + ((level % 3) - 1) * 0.06);
    final midX1 = w * 0.52 + sin(level.toDouble()) * 18;
    final midX2 = w * 0.72 + cos(level.toDouble()) * 16;
    final endX = w * 0.58;

    double riverCenterAt(double t) {
      final inv = 1 - t;
      return inv * inv * inv * startX +
          3 * inv * inv * t * midX1 +
          3 * inv * t * t * midX2 +
          t * t * t * endX;
    }

    final riverPath = Path();
    for (int step = 0; step <= 24; step++) {
      final t = step / 24.0;
      final ry = h * 0.05 + t * (floorY - h * 0.05);
      final rx = riverCenterAt(t);
      if (step == 0) {
        riverPath.moveTo(rx, ry);
      } else {
        riverPath.lineTo(rx, ry);
      }
    }

    canvas.drawPath(
      riverPath,
      Paint()
        ..color = const Color(0xFF94A3B8).withOpacity(0.24)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 28
        ..strokeCap = StrokeCap.round,
    );

    canvas.drawPath(
      riverPath,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF0284C7), Color(0xFF0369A1), Color(0xFF075985)],
        ).createShader(Rect.fromLTWH(0, 0, w, floorY))
        ..style = PaintingStyle.stroke
        ..strokeWidth = 22
        ..strokeCap = StrokeCap.round,
    );

    final ripplePaint = Paint()
      ..color = const Color(0xFFBAE6FD).withOpacity(0.36)
      ..strokeWidth = 1.6
      ..strokeCap = StrokeCap.round;
    final flowShift = (worldTime * 26) % 28;
    for (double t = 0.08; t < 0.95; t += 0.14) {
      final ry = h * 0.05 + t * (floorY - h * 0.05) + (flowShift - 14) * 0.25;
      final rx = riverCenterAt(t);
      final rippleW = 4 + sin(worldTime * 4 + t * 12) * 2.5;
      canvas.drawLine(Offset(rx - rippleW, ry), Offset(rx + rippleW, ry), ripplePaint);
    }
  }

  void _drawCurvedCobblestoneRoads(Canvas canvas, double w, double h, double floorY) {
    final y1Base = h * (level.isEven ? 0.25 : 0.30);
    final y2Base = h * (level.isEven ? 0.65 : 0.60);

    final road1Pts = <Offset>[];
    final road2Pts = <Offset>[];
    for (int i = 0; i <= 28; i++) {
      final t = i / 28.0;
      final x = t * w;
      final y1 = y1Base + sin(t * pi * 1.65 + level * 0.7) * 14;
      final y2 = y2Base + cos(t * pi * 1.45 - level * 0.5) * 16;
      road1Pts.add(Offset(x, y1));
      road2Pts.add(Offset(x, y2));
    }

    void strokeWeatheredRoad(List<Offset> pts, double roadWidth) {
      final roadPath = Path()..moveTo(pts.first.dx, pts.first.dy);
      for (int i = 1; i < pts.length; i++) {
        roadPath.lineTo(pts[i].dx, pts[i].dy);
      }

      canvas.drawPath(
        roadPath,
        Paint()
          ..color = const Color(0xFF64748B)
          ..style = PaintingStyle.stroke
          ..strokeWidth = roadWidth + 4
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round,
      );

      canvas.drawPath(
        roadPath,
        Paint()
          ..color = const Color(0xFF3B4252)
          ..style = PaintingStyle.stroke
          ..strokeWidth = roadWidth
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round,
      );

      const stonePalette = [
        Color(0xFF4C566A),
        Color(0xFF434C5E),
        Color(0xFF5E677A),
        Color(0xFF3B4252),
      ];
      final stoneBorderPaint = Paint()
        ..color = const Color(0xFF0F172A).withOpacity(0.55)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.8;

      for (int i = 0; i < pts.length - 1; i++) {
        final pA = pts[i];
        final pB = pts[i + 1];
        final segLen = (pB - pA).distance;
        if (segLen < 0.1) continue;
        final nx = -(pB.dy - pA.dy) / segLen;
        final ny = (pB.dx - pA.dx) / segLen;
        final angle = atan2(pB.dy - pA.dy, pB.dx - pA.dx);

        for (int r = -1; r <= 1; r++) {
          final offsetDist = r * (roadWidth * 0.28) + (((i + r + 3) % 2) - 0.5) * 1.4;
          final sx = (pA.dx + pB.dx) * 0.5 + nx * offsetDist;
          final sy = (pA.dy + pB.dy) * 0.5 + ny * offsetDist;
          if (sy > floorY - 3) continue;

          canvas.save();
          canvas.translate(sx, sy);
          canvas.rotate(angle);
          final stoneRect = RRect.fromRectAndRadius(
            const Rect.fromLTWH(-5.5, -3.2, 11, 6.4),
            const Radius.circular(2),
          );
          canvas.drawRRect(
            stoneRect,
            Paint()..color = stonePalette[(i * 3 + r + 6) % stonePalette.length],
          );
          canvas.drawRRect(stoneRect, stoneBorderPaint);
          canvas.restore();
        }
      }
    }

    strokeWeatheredRoad(road1Pts, 20);
    strokeWeatheredRoad(road2Pts, 22);
  }

  void _drawStreetProps(Canvas canvas, double w, double h, double floorY) {
    final lightSpots = [
      Offset(w * 0.28, h * 0.22),
      Offset(w * 0.76, h * 0.24),
      Offset(w * 0.26, h * 0.62),
    ];

    final polePaint = Paint()
      ..color = const Color(0xFF1E293B)
      ..strokeWidth = 2.6
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    for (final spot in lightSpots) {
      final lampPos = Offset(spot.dx + 8, spot.dy - 2);
      canvas.drawCircle(
        lampPos,
        24,
        Paint()
          ..shader = RadialGradient(
            colors: [
              const Color(0xFFFEF08A).withOpacity(0.32),
              const Color(0xFFFEF08A).withOpacity(0.0),
            ],
          ).createShader(Rect.fromCircle(center: lampPos, radius: 24)),
      );

      final armPath = Path()
        ..moveTo(spot.dx, spot.dy + 8)
        ..lineTo(spot.dx, spot.dy - 11)
        ..lineTo(spot.dx + 9, spot.dy - 11);
      canvas.drawPath(armPath, polePaint);

      canvas.drawCircle(Offset(spot.dx + 9, spot.dy - 9.5), 2.5, Paint()..color = const Color(0xFFFEF08A));
    }

    final tlX = w * 0.43;
    final tlY = h * 0.26;

    canvas.drawOval(
      Rect.fromCenter(center: Offset(tlX, tlY + 11), width: 12, height: 5),
      Paint()..color = Colors.black.withOpacity(0.35),
    );
    canvas.drawLine(
      Offset(tlX, tlY + 10),
      Offset(tlX, tlY - 6),
      Paint()
        ..color = const Color(0xFF334155)
        ..strokeWidth = 2.5,
    );

    final boxRect = RRect.fromRectAndRadius(
      Rect.fromLTWH(tlX - 4.5, tlY - 21, 9, 16),
      const Radius.circular(2.5),
    );
    canvas.drawRRect(boxRect, Paint()..color = const Color(0xFF0F172A));
    canvas.drawRRect(
      boxRect,
      Paint()
        ..color = const Color(0xFF94A3B8)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2,
    );

    final phase = (worldTime * 0.9).floor() % 3;
    final colors = [
      phase == 0 ? const Color(0xFFEF4444) : const Color(0xFF450A0A),
      phase == 1 ? const Color(0xFFFACC15) : const Color(0xFF422006),
      phase == 2 ? const Color(0xFF22C55E) : const Color(0xFF052E16),
    ];
    for (int i = 0; i < 3; i++) {
      canvas.drawCircle(Offset(tlX, tlY - 17.5 + i * 4.5), 1.8, Paint()..color = colors[i]);
    }
  }

  void _drawDragon(Canvas canvas, DragonIntroActor d) {
    final flap = sin(worldTime * 15) * 11;
    final tailWave = sin(worldTime * 11) * 6;
    canvas.save();
    canvas.translate(d.pos.dx, d.pos.dy);
    if (!d.facingRight) {
      canvas.scale(-1, 1);
    }

    canvas.drawOval(
      Rect.fromCenter(center: const Offset(0, 22), width: 52, height: 14),
      Paint()..color = Colors.black.withOpacity(0.28),
    );

    final tailPath = Path()
      ..moveTo(-16, 3)
      ..quadraticBezierTo(-34, -2 + tailWave, -44, -8 - tailWave);
    canvas.drawPath(
      tailPath,
      Paint()
        ..color = const Color(0xFF7F1D1D)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 7
        ..strokeCap = StrokeCap.round,
    );

    final tailTip = Path()
      ..moveTo(-42, -8 - tailWave)
      ..lineTo(-50, -13 - tailWave)
      ..lineTo(-45, -3 - tailWave)
      ..close();
    canvas.drawPath(tailTip, Paint()..color = const Color(0xFFF59E0B));

    final backWing = Path()
      ..moveTo(-2, -6)
      ..quadraticBezierTo(-16, -28 + flap * 0.7, -28, -14 + flap * 0.5)
      ..lineTo(-14, -4)
      ..close();
    canvas.drawPath(
      backWing,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.bottomRight,
          end: Alignment.topLeft,
          colors: [Color(0xFF7F1D1D), Color(0xFF450A0A)],
        ).createShader(const Rect.fromLTWH(-28, -32, 28, 30)),
    );

    canvas.save();
    canvas.rotate(-0.08);
    canvas.drawOval(
      Rect.fromCenter(center: Offset.zero, width: 40, height: 22),
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFFDC2626), Color(0xFF991B1B), Color(0xFFF59E0B)],
          stops: [0.0, 0.55, 1.0],
        ).createShader(const Rect.fromLTWH(-20, -14, 40, 28)),
    );
    canvas.restore();

    canvas.drawOval(
      Rect.fromCenter(center: const Offset(2, 5), width: 26, height: 10),
      Paint()..color = const Color(0xFFFDE047).withOpacity(0.35),
    );

    final spinePaint = Paint()..color = const Color(0xFFFBBF24);
    for (double sx = -10; sx <= 8; sx += 6) {
      final spine = Path()
        ..moveTo(sx - 2.5, -8)
        ..lineTo(sx, -15)
        ..lineTo(sx + 2.5, -8)
        ..close();
      canvas.drawPath(spine, spinePaint);
    }

    final wingPath = Path()
      ..moveTo(4, -7)
      ..quadraticBezierTo(-6, -30 + flap, -22, -24 + flap)
      ..quadraticBezierTo(-18, -12 + flap * 0.6, -24, -8 + flap * 0.4)
      ..lineTo(-6, -5)
      ..close();
    canvas.drawPath(
      wingPath,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.bottomRight,
          end: Alignment.topLeft,
          colors: [Color(0xFFEF4444), Color(0xFF991B1B), Color(0xFF7F1D1D)],
          stops: [0.0, 0.65, 1.0],
        ).createShader(const Rect.fromLTWH(-24, -34, 30, 30)),
    );
    canvas.drawPath(
      wingPath,
      Paint()
        ..color = const Color(0xFFFCA5A5)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2,
    );

    final headPath = Path()
      ..moveTo(11, -6)
      ..quadraticBezierTo(22, -12, 31, -4)
      ..lineTo(28, 6)
      ..quadraticBezierTo(18, 8, 11, 5)
      ..close();
    canvas.drawPath(headPath, Paint()..color = const Color(0xFFB91C1C));

    final hornPath = Path()
      ..moveTo(19, -9)
      ..quadraticBezierTo(10, -21, 3, -18)
      ..moveTo(15, -8)
      ..quadraticBezierTo(7, -18, 1, -15);
    canvas.drawPath(
      hornPath,
      Paint()
        ..color = const Color(0xFFFDE68A)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.6
        ..strokeCap = StrokeCap.round,
    );

    canvas.save();
    canvas.translate(23, -4);
    canvas.rotate(-0.2);
    canvas.drawOval(
      Rect.fromCenter(center: Offset.zero, width: 6.6, height: 4.4),
      Paint()..color = const Color(0xFFFEF08A),
    );
    canvas.restore();
    canvas.drawOval(
      Rect.fromCenter(center: const Offset(23.6, -4), width: 2.2, height: 3.8),
      Paint()..color = const Color(0xFF090D16),
    );

    if (!d.hasLaunched) {
      final reach = 58 + sin(worldTime * 26) * 7;
      final breathPath = Path()
        ..moveTo(28, -2)
        ..quadraticBezierTo(44, -14 + sin(worldTime * 22) * 4, 28 + reach, -3)
        ..quadraticBezierTo(46, 3, 28 + reach * 0.9, 9)
        ..quadraticBezierTo(42, 11, 28, 4)
        ..close();
      canvas.drawPath(
        breathPath,
        Paint()
          ..shader = LinearGradient(
            colors: [
              Colors.white,
              const Color(0xFFFEF08A),
              const Color(0xFFF97316),
              const Color(0xFFDC2626).withOpacity(0.0),
            ],
            stops: const [0.0, 0.25, 0.65, 1.0],
          ).createShader(Rect.fromLTWH(28, -14, reach, 28)),
      );
    }

    canvas.restore();
  }

  void _drawRainCloud(Canvas canvas, Offset c) {
    final pulse = 1.0 + sin(worldTime * 8) * 0.05;
    canvas.save();
    canvas.translate(c.dx, c.dy);
    canvas.scale(pulse, pulse);

    canvas.drawCircle(Offset.zero, 44, Paint()..color = const Color(0xFF7DD3FC).withOpacity(0.18));

    final cloudPaint = Paint()..color = const Color(0xFF64748B);
    canvas.drawCircle(const Offset(-26, 2), 18, cloudPaint);
    canvas.drawCircle(const Offset(26, 2), 18, cloudPaint);
    canvas.drawCircle(const Offset(-10, -8), 22, cloudPaint);
    canvas.drawCircle(const Offset(12, -6), 20, cloudPaint);
    canvas.drawRRect(
      RRect.fromRectAndRadius(const Rect.fromLTWH(-32, -2, 64, 22), const Radius.circular(11)),
      cloudPaint,
    );

    canvas.drawRRect(
      RRect.fromRectAndRadius(const Rect.fromLTWH(-34, -14, 68, 34), const Radius.circular(16)),
      Paint()
        ..color = const Color(0xFF7DD3FC)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.0,
    );

    canvas.restore();
  }

  void _drawDetailedTree(Canvas canvas, Offset t, int idx) {
    canvas.drawOval(
      Rect.fromCenter(center: Offset(t.dx + 2, t.dy + 10), width: 28, height: 12),
      Paint()..color = const Color(0xFF02080C).withOpacity(0.38),
    );
    canvas.drawRect(
      Rect.fromLTWH(t.dx - 2.4, t.dy + 2, 4.8, 9),
      Paint()..color = const Color(0xFF5C3A21),
    );

    final leafSets = [
      (const Color(0xFF15803D), const Color(0xFF22C55E), const Color(0xFF86EFAC)),
      (const Color(0xFF0F766E), const Color(0xFF14B8A6), const Color(0xFF5EEAD4)),
      (const Color(0xFF3F6212), const Color(0xFF65A30D), const Color(0xFFBEF264)),
    ];
    final pal = leafSets[idx % leafSets.length];

    canvas.drawCircle(Offset(t.dx - 6, t.dy + 1), 9.5, Paint()..color = pal.$1);
    canvas.drawCircle(Offset(t.dx + 6, t.dy + 1), 9.5, Paint()..color = pal.$1);
    canvas.drawCircle(Offset(t.dx, t.dy - 4), 11.5, Paint()..color = pal.$2);
    canvas.drawCircle(Offset(t.dx - 3, t.dy - 7), 5.0, Paint()..color = pal.$3);
  }

  void _drawFlame(Canvas canvas, FlameOrb f) {
    final r = f.radius;
    final flicker = isFrozen ? 0.0 : sin(f.phase + worldTime * 6) * (r * 0.16);
    final sideTongue = isFrozen ? 0.0 : cos(f.phase * 1.4 + worldTime * 8) * (r * 0.14);

    canvas.save();
    canvas.translate(f.pos.dx, f.pos.dy);
    canvas.rotate(f.spinAngle * 0.25);

    final glowRadius = r * 1.55;
    final haloPaint = Paint()
      ..shader = RadialGradient(
        colors: isFrozen
            ? [Colors.cyanAccent.withOpacity(0.36), Colors.cyanAccent.withOpacity(0.0)]
            : [
                const Color(0xFFFB923C).withOpacity(0.42),
                const Color(0xFFEF4444).withOpacity(0.16),
                const Color(0xFFEF4444).withOpacity(0.0),
              ],
        stops: isFrozen ? const [0.0, 1.0] : const [0.0, 0.6, 1.0],
      ).createShader(Rect.fromCircle(center: Offset(0, r * 0.1), radius: glowRadius));
    canvas.drawCircle(Offset(0, r * 0.1), glowRadius, haloPaint);

    // Tırtıklı çok dilli alev silüeti
    final tipY = -r * 1.45 + flicker;
    final outerPath = Path()
      ..moveTo(0, tipY)
      ..lineTo(r * 0.34, -r * 0.82 - sideTongue * 0.5)
      ..lineTo(r * 0.68, -r * 1.06 + sideTongue)
      ..lineTo(r * 0.78, -r * 0.42)
      ..lineTo(r * 1.16 + sideTongue * 0.6, -r * 0.34)
      ..quadraticBezierTo(r * 1.08, r * 0.48, r * 0.56, r * 0.88)
      ..lineTo(0, r * 0.98)
      ..lineTo(-r * 0.56, r * 0.88)
      ..quadraticBezierTo(-r * 1.08, r * 0.48, -r * 1.16 - sideTongue * 0.6, -r * 0.34)
      ..lineTo(-r * 0.78, -r * 0.42)
      ..lineTo(-r * 0.68, -r * 1.06 - sideTongue)
      ..lineTo(-r * 0.34, -r * 0.82 + sideTongue * 0.5)
      ..close();

    final outerPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: isFrozen
            ? const [Color(0xFFCFFAFE), Color(0xFF06B6D4), Color(0xFF0369A1)]
            : f.armor > 1
                ? const [Color(0xFFFEF08A), Color(0xFFF97316), Color(0xFFDC2626), Color(0xFF7F1D1D)]
                : const [Color(0xFFFDE047), Color(0xFFF97316), Color(0xFFC2410C)],
        stops: isFrozen
            ? const [0.0, 0.45, 1.0]
            : f.armor > 1
                ? const [0.0, 0.35, 0.75, 1.0]
                : const [0.0, 0.45, 1.0],
      ).createShader(Rect.fromLTRB(-r * 1.2, tipY, r * 1.2, r * 0.98));
    canvas.drawPath(outerPath, outerPaint);

    canvas.drawPath(
      outerPath,
      Paint()
        ..color = isFrozen ? const Color(0xFF67E8F9) : (f.armor > 1 ? const Color(0xFFFDE047) : const Color(0xFFFED7AA))
        ..style = PaintingStyle.stroke
        ..strokeWidth = f.armor > 1 ? 2.4 : 1.5
        ..strokeJoin = StrokeJoin.round,
    );

    final innerTipY = -r * 0.88 + flicker * 0.6;
    final midPath = Path()
      ..moveTo(sideTongue * 0.3, innerTipY)
      ..lineTo(r * 0.32, -r * 0.32)
      ..lineTo(r * 0.56, -r * 0.42)
      ..quadraticBezierTo(r * 0.64, r * 0.42, 0, r * 0.78)
      ..quadraticBezierTo(-r * 0.64, r * 0.42, -r * 0.56, -r * 0.42)
      ..lineTo(-r * 0.32, -r * 0.32)
      ..close();

    final midPaint = Paint()
      ..shader = RadialGradient(
        center: const Alignment(0, 0.25),
        radius: 0.85,
        colors: isFrozen
            ? const [Colors.white, Color(0xFF38BDF8)]
            : const [Colors.white, Color(0xFFFEF08A), Color(0xFFFB923C)],
        stops: isFrozen ? const [0.0, 1.0] : const [0.0, 0.5, 1.0],
      ).createShader(Rect.fromCircle(center: Offset(0, r * 0.25), radius: r * 0.85));
    canvas.drawPath(midPath, midPaint);

    canvas.restore();
  }

  void _drawFirefighterWithHose(Canvas canvas, double fx, double floorY, {required bool isMain}) {
    final alpha = isMain ? 1.0 : 0.36;

    canvas.save();
    canvas.translate(fx, floorY);
    canvas.scale(2.0, 2.0);

    canvas.drawOval(
      Rect.fromCenter(center: const Offset(0, 2), width: 28, height: 9),
      Paint()..color = Colors.black.withOpacity(0.42 * alpha),
    );

    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(center: const Offset(0, -12), width: 22, height: 22),
        const Radius.circular(6),
      ),
      Paint()..color = const Color(0xFFEA580C).withOpacity(alpha),
    );

    canvas.drawLine(
      const Offset(-9, -12),
      const Offset(9, -12),
      Paint()
        ..color = const Color(0xFFFEF08A).withOpacity(alpha)
        ..strokeWidth = 2.5,
    );

    canvas.drawCircle(
      const Offset(0, -27),
      7.5,
      Paint()..color = const Color(0xFFFCD34D).withOpacity(alpha),
    );
    canvas.drawArc(
      Rect.fromCircle(center: const Offset(0, -28), radius: 9.5),
      pi,
      pi,
      true,
      Paint()..color = const Color(0xFFDC2626).withOpacity(alpha),
    );

    final hosePath = Path()
      ..moveTo(8, -14)
      ..quadraticBezierTo(17, -18, 4, -24);
    canvas.drawPath(
      hosePath,
      Paint()
        ..color = const Color(0xFFCBD5E1).withOpacity(alpha)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3.2
        ..strokeCap = StrokeCap.round,
    );
    canvas.drawCircle(
      const Offset(4, -25),
      3.2,
      Paint()..color = Colors.cyanAccent.withOpacity(alpha),
    );

    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _SettlementArenaPainter oldDelegate) => true;
}
