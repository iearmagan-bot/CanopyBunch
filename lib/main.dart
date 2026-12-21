import 'dart:async';
import 'dart:math';
import 'dart:typed_data';
import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/material.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  try {
    await MobileAds.instance.initialize();
  } catch (_) {}
  runApp(const CanopyBunchApp());
}

enum NesneTuru { muz, coconut, ananas, para100, para200 }

class AdMobYapilandirma {
  // Yayina alirken kendi AdMob Rewarded Ad Unit ID degerinle degistir.
  static const String rewardedAdUnitId =
      'ca-app-pub-7472928682194302/6058369082';
}

class OdulluReklamYoneticisi {
  RewardedAd? _rewardedAd;
  bool _yukleniyor = false;

  bool get reklamHazir => _rewardedAd != null;

  void reklamYukle({VoidCallback? onHazir}) {
    if (_yukleniyor || _rewardedAd != null) return;
    _yukleniyor = true;

    try {
      RewardedAd.load(
        adUnitId: AdMobYapilandirma.rewardedAdUnitId,
        request: const AdRequest(),
        rewardedAdLoadCallback: RewardedAdLoadCallback(
          onAdLoaded: (RewardedAd ad) {
            _yukleniyor = false;
            _rewardedAd = ad;
            onHazir?.call();
          },
          onAdFailedToLoad: (LoadAdError error) {
            _yukleniyor = false;
            _rewardedAd = null;
          },
        ),
      );
    } catch (_) {
      _yukleniyor = false;
      _rewardedAd = null;
    }
  }

  Future<bool> reklamGosterVeOdulAl() async {
    if (_rewardedAd == null) {
      reklamYukle();
      return false;
    }

    final ad = _rewardedAd!;
    _rewardedAd = null;
    final completer = Completer<bool>();
    bool odulKazanildi = false;

    ad.fullScreenContentCallback = FullScreenContentCallback(
      onAdDismissedFullScreenContent: (RewardedAd dismissedAd) {
        dismissedAd.dispose();
        reklamYukle();
        if (!completer.isCompleted) {
          completer.complete(odulKazanildi);
        }
      },
      onAdFailedToShowFullScreenContent:
          (RewardedAd failedAd, AdError error) {
        failedAd.dispose();
        reklamYukle();
        if (!completer.isCompleted) {
          completer.complete(false);
        }
      },
    );

    try {
      await ad.show(
        onUserEarnedReward: (AdWithoutView adView, RewardItem rewardItem) {
          odulKazanildi = true;
        },
      );
    } catch (_) {
      ad.dispose();
      reklamYukle();
      if (!completer.isCompleted) {
        completer.complete(false);
      }
    }

    return completer.future;
  }

  void kapat() {
    _rewardedAd?.dispose();
    _rewardedAd = null;
  }
}

class OyuncuMetinleri {
  final Locale locale;

  const OyuncuMetinleri(this.locale);

  bool get isTr => locale.languageCode.toLowerCase() == 'tr';

  String get appTitle => 'CanopyBunch';
  String get bestLabel => isTr ? 'REKOR' : 'BEST';
  String get scoreLabel => isTr ? 'PUAN' : 'SCORE';
  String get rankLabel => isTr ? 'Genel Sıra' : 'Global Rank';
  String get top10Title =>
      isTr ? 'LEADERBOARD - İLK 10' : 'LEADERBOARD - TOP 10';

  String missToast() => isTr ? 'ISKA! (-1)' : 'MISS! (-1)';

  String get settingsTitle => isTr ? 'Ayarlar' : 'Settings';
  String get soundToggleLabel => isTr ? 'Ses & Müzik' : 'Sound & Music';
  String get soundOn => isTr ? 'Açık' : 'On';
  String get soundOff => isTr ? 'Kapalı' : 'Off';
  String get googleProfileTitle =>
      isTr ? 'Oyuncu Profili' : 'Player Profile';
  String get signInGoogle =>
      isTr ? 'Profil Oluştur / Bağla' : 'Create / Connect Profile';
  String get connectedGoogle => isTr ? 'Bağlı' : 'Connected';
  String get editProfileBtn => isTr ? 'Adı Düzenle' : 'Edit Name';
  String get editProfileDialogTitle =>
      isTr ? 'Oyuncu Adı' : 'Player Name';
  String get saveBtn => isTr ? 'Kaydet' : 'Save';
  String get closeBtn => isTr ? 'Kapat' : 'Close';

  String get pausedTitle => isTr ? 'OYUN DURAKLATILDI' : 'GAME PAUSED';
  String get resumeBtn => isTr ? 'DEVAM ET' : 'RESUME';
  String get restartGameBtn => isTr ? 'YENİDEN BAŞLAT' : 'RESTART';

  String get gameOver => isTr ? 'HAKLAR BİTTİ!' : 'OUT OF LIVES!';
  String get newBest => isTr ? '🎉 YENİ REKOR KIRDIN!' : '🎉 NEW BEST SCORE!';
  String get yourScore => isTr ? 'Puanın' : 'Your Score';
  String get bestScore => isTr ? 'Rekor' : 'Best';

  String watchAdForLives(int kalanAdHak, bool hazir) => isTr
      ? (hazir
          ? 'REKLAM İZLE (+3 HAK • $kalanAdHak/2)'
          : 'REKLAM HAZIRLANIYOR (+3 HAK • $kalanAdHak/2)')
      : (hazir
          ? 'WATCH AD (+3 LIVES • $kalanAdHak/2)'
          : 'LOADING AD (+3 LIVES • $kalanAdHak/2)');

  String adLimitCooldownMsg(String mmss) => isTr
      ? 'Reklam hakkı doldu. Bekleme süresi: $mmss'
      : 'Ad limit reached. Cooldown remaining: $mmss';

  String adNotReadyMsg() => isTr
      ? 'Reklam şu an yükleniyor, lütfen tekrar dene.'
      : 'Ad is loading, please try again.';

  String get playAgain => isTr ? 'YENİDEN BAŞLA' : 'PLAY AGAIN';
}

class OrmanSesMotoru {
  final AudioPlayer _muzikPlayer = AudioPlayer();
  final AudioPlayer _efektPlayer = AudioPlayer();

  late final Uint8List _muzLoopWav;
  late final Uint8List _maymunWav;
  late final Uint8List _yakalaWav;
  late final Uint8List _iskaWav;
  late final Uint8List _bonusWav;

  bool _hazirlandi = false;
  bool _sesAcik = true;

  bool get sesAcik => _sesAcik;

  Future<void> hazirla(bool baslangicAcik) async {
    _sesAcik = baslangicAcik;
    try {
      if (!_hazirlandi) {
        _muzLoopWav = _ormanMuzikDongusuOlustur();
        _maymunWav = _maymunSesiOlustur();
        _yakalaWav = _yakalamaSesiOlustur();
        _iskaWav = _iskaSesiOlustur();
        _bonusWav = _bonusSesiOlustur();

        await _muzikPlayer.setReleaseMode(ReleaseMode.loop);
        await _muzikPlayer.setVolume(0.32);
        await _efektPlayer.setReleaseMode(ReleaseMode.stop);
        await _efektPlayer.setVolume(0.75);
        _hazirlandi = true;
      }

      if (_sesAcik) {
        await muzigiBaslat();
      } else {
        await muzigiDurdur();
      }
    } catch (_) {}
  }

  Future<void> sesDurumunuAyarla(bool acik) async {
    _sesAcik = acik;
    if (!_hazirlandi) return;
    if (_sesAcik) {
      await muzigiBaslat();
    } else {
      await muzigiDurdur();
      try {
        await _efektPlayer.stop();
      } catch (_) {}
    }
  }

  Future<void> muzigiBaslat() async {
    if (!_sesAcik || !_hazirlandi) return;
    try {
      await _muzikPlayer.play(BytesSource(_muzLoopWav));
    } catch (_) {}
  }

  Future<void> muzigiDurdur() async {
    if (!_hazirlandi) return;
    try {
      await _muzikPlayer.pause();
    } catch (_) {}
  }

  Future<void> maymunSesiCal() async {
    if (!_sesAcik || !_hazirlandi) return;
    try {
      await _efektPlayer.stop();
      await _efektPlayer.play(BytesSource(_maymunWav));
    } catch (_) {}
  }

  Future<void> yakalaSesiCal() async {
    if (!_sesAcik || !_hazirlandi) return;
    try {
      await _efektPlayer.stop();
      await _efektPlayer.play(BytesSource(_yakalaWav));
    } catch (_) {}
  }

  Future<void> bonusSesiCal() async {
    if (!_sesAcik || !_hazirlandi) return;
    try {
      await _efektPlayer.stop();
      await _efektPlayer.play(BytesSource(_bonusWav));
    } catch (_) {}
  }

  Future<void> iskaSesiCal() async {
    if (!_sesAcik || !_hazirlandi) return;
    try {
      await _efektPlayer.stop();
      await _efektPlayer.play(BytesSource(_iskaWav));
    } catch (_) {}
  }

  Future<void> kapat() async {
    try {
      await _muzikPlayer.dispose();
      await _efektPlayer.dispose();
    } catch (_) {}
  }

  Uint8List _wavPaketle(List<double> samples, {int sampleRate = 22050}) {
    final int numSamples = samples.length;
    final int dataSize = numSamples * 2;
    final ByteData buffer = ByteData(44 + dataSize);

    buffer.setUint8(0, 0x52);
    buffer.setUint8(1, 0x49);
    buffer.setUint8(2, 0x46);
    buffer.setUint8(3, 0x46);
    buffer.setUint32(4, 36 + dataSize, Endian.little);
    buffer.setUint8(8, 0x57);
    buffer.setUint8(9, 0x41);
    buffer.setUint8(10, 0x56);
    buffer.setUint8(11, 0x45);

    buffer.setUint8(12, 0x66);
    buffer.setUint8(13, 0x6D);
    buffer.setUint8(14, 0x74);
    buffer.setUint8(15, 0x20);
    buffer.setUint32(16, 16, Endian.little);
    buffer.setUint16(20, 1, Endian.little);
    buffer.setUint16(22, 1, Endian.little);
    buffer.setUint32(24, sampleRate, Endian.little);
    buffer.setUint32(28, sampleRate * 2, Endian.little);
    buffer.setUint16(32, 2, Endian.little);
    buffer.setUint16(34, 16, Endian.little);

    buffer.setUint8(36, 0x64);
    buffer.setUint8(37, 0x61);
    buffer.setUint8(38, 0x74);
    buffer.setUint8(39, 0x61);
    buffer.setUint32(40, dataSize, Endian.little);

    int offset = 44;
    for (int i = 0; i < numSamples; i++) {
      final double clamped = samples[i].clamp(-1.0, 1.0);
      final int pcm = (clamped * 32767).round();
      buffer.setInt16(offset, pcm, Endian.little);
      offset += 2;
    }

    return buffer.buffer.asUint8List();
  }

  Uint8List _ormanMuzikDongusuOlustur() {
    const int sr = 22050;
    const double sureSn = 4.0;
    final int toplam = (sr * sureSn).round();
    final Random r = Random(42);
    final List<double> out = List<double>.filled(toplam, 0.0);

    const List<double> basNotalar = [
      130.81, 130.81, 164.81, 196.00,
      146.83, 146.83, 174.61, 220.00,
      130.81, 130.81, 196.00, 220.00,
      174.61, 196.00, 164.81, 146.83,
    ];
    const List<double> melodiNotalar = [
      523.25, 0, 659.25, 783.99,
      587.33, 659.25, 0, 880.00,
      783.99, 659.25, 523.25, 659.25,
      698.46, 783.99, 659.25, 587.33,
    ];

    for (int i = 0; i < toplam; i++) {
      final double t = i / sr;
      final int adim = ((t / 0.25).floor()) % basNotalar.length;
      final double adimIci = (t % 0.25) / 0.25;

      final double ruzgar = (r.nextDouble() * 2.0 - 1.0) * 0.035;
      final double basZarf = exp(-adimIci * 6.5);
      final double bas =
          sin(2 * pi * basNotalar[adim] * t) * 0.22 * basZarf;

      final double perk = (adim % 2 == 0)
          ? (r.nextDouble() * 2.0 - 1.0) * 0.08 * exp(-adimIci * 22.0)
          : 0.0;

      double melodi = 0.0;
      final double mFrek = melodiNotalar[adim];
      if (mFrek > 0) {
        final double mZarf = sin(min(1.0, adimIci * 1.2) * pi) * 0.65 + 0.35;
        melodi = (sin(2 * pi * mFrek * t) * 0.75 +
                sin(2 * pi * mFrek * 2.0 * t) * 0.25) *
            0.14 *
            mZarf;
      }

      out[i] = ruzgar + bas + perk + melodi;
    }

    return _wavPaketle(out, sampleRate: sr);
  }

  Uint8List _maymunSesiOlustur() {
    const int sr = 22050;
    const double sureSn = 0.34;
    final int toplam = (sr * sureSn).round();
    final List<double> out = List<double>.filled(toplam, 0.0);

    for (int i = 0; i < toplam; i++) {
      final double t = i / sr;
      final double p = t / sureSn;
      final double hece1 = p < 0.45 ? sin((p / 0.45) * pi) : 0.0;
      final double hece2 =
          (p >= 0.45 && p <= 1.0) ? sin(((p - 0.45) / 0.55) * pi) : 0.0;
      final double zarf = max(hece1, hece2);

      final double frekans = 340 + sin(p * pi * 3.0) * 190 + p * 120;
      final double dalga = sin(2 * pi * frekans * t) * 0.65 +
          sin(2 * pi * frekans * 1.5 * t) * 0.25 +
          sin(2 * pi * frekans * 2.2 * t) * 0.10;

      out[i] = dalga * zarf * 0.7;
    }

    return _wavPaketle(out, sampleRate: sr);
  }

  Uint8List _yakalamaSesiOlustur() {
    const int sr = 22050;
    const double sureSn = 0.18;
    final int toplam = (sr * sureSn).round();
    final List<double> out = List<double>.filled(toplam, 0.0);

    for (int i = 0; i < toplam; i++) {
      final double t = i / sr;
      final double p = t / sureSn;
      final double frekans = 520 + p * 440;
      final double zarf = (1.0 - p) * sin(p * pi).clamp(0.0, 1.0);
      out[i] = sin(2 * pi * frekans * t) * zarf * 0.65;
    }

    return _wavPaketle(out, sampleRate: sr);
  }

  Uint8List _bonusSesiOlustur() {
    const int sr = 22050;
    const double sureSn = 0.30;
    final int toplam = (sr * sureSn).round();
    final List<double> out = List<double>.filled(toplam, 0.0);

    for (int i = 0; i < toplam; i++) {
      final double t = i / sr;
      final double p = t / sureSn;
      final double frekans = 640 + sin(p * pi * 2.0) * 280 + p * 350;
      final double zarf = (1.0 - p * 0.6) * sin(p * pi).clamp(0.0, 1.0);
      out[i] = (sin(2 * pi * frekans * t) * 0.7 +
              sin(2 * pi * frekans * 1.5 * t) * 0.3) *
          zarf *
          0.7;
    }

    return _wavPaketle(out, sampleRate: sr);
  }

  Uint8List _iskaSesiOlustur() {
    const int sr = 22050;
    const double sureSn = 0.22;
    final int toplam = (sr * sureSn).round();
    final List<double> out = List<double>.filled(toplam, 0.0);

    for (int i = 0; i < toplam; i++) {
      final double t = i / sr;
      final double p = t / sureSn;
      final double frekans = 230 - p * 95;
      final double zarf = exp(-p * 5.0);
      out[i] = sin(2 * pi * frekans * t) * zarf * 0.65;
    }

    return _wavPaketle(out, sampleRate: sr);
  }
}

class LiderlikGirdisi {
  final String ad;
  final int puan;
  final bool ben;
  final Color renk;

  const LiderlikGirdisi({
    required this.ad,
    required this.puan,
    required this.ben,
    required this.renk,
  });
}

class CanopyBunchApp extends StatefulWidget {
  const CanopyBunchApp({super.key});

  @override
  State<CanopyBunchApp> createState() => _CanopyBunchAppState();
}

class _CanopyBunchAppState extends State<CanopyBunchApp>
    with WidgetsBindingObserver {
  Locale _aktifLocale = _dilCoz(
    WidgetsBinding.instance.platformDispatcher.locales,
  );

  static Locale _dilCoz(List<Locale> cihazDilleri) {
    for (final dil in cihazDilleri) {
      if (dil.languageCode.toLowerCase() == 'tr') {
        return const Locale('tr');
      }
      if (dil.languageCode.toLowerCase() == 'en') {
        return const Locale('en');
      }
    }
    return const Locale('en');
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeLocales(List<Locale>? locales) {
    if (locales == null || locales.isEmpty) return;
    final yeniDil = _dilCoz(locales);
    if (yeniDil != _aktifLocale) {
      setState(() {
        _aktifLocale = yeniDil;
      });
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final metinler = OyuncuMetinleri(_aktifLocale);

    return MaterialApp(
      title: metinler.appTitle,
      debugShowCheckedModeBanner: false,
      locale: _aktifLocale,
      supportedLocales: const [
        Locale('en'),
        Locale('tr'),
      ],
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.green),
        useMaterial3: true,
      ),
      home: OyunEkrani(metinler: metinler),
    );
  }
}

class DuserNesne {
  final int id;
  final NesneTuru tur;
  final int puanDegeri;
  double x;
  double y;
  double vx;
  double vy;
  double aci;
  double donusHizi;

  DuserNesne({
    required this.id,
    required this.tur,
    required this.puanDegeri,
    required this.x,
    required this.y,
    required this.vx,
    required this.vy,
    required this.aci,
    required this.donusHizi,
  });
}

class OyunEkrani extends StatefulWidget {
  final OyuncuMetinleri metinler;

  const OyunEkrani({super.key, required this.metinler});

  @override
  State<OyunEkrani> createState() => _OyunEkraniState();
}

class _OyunEkraniState extends State<OyunEkrani>
    with TickerProviderStateMixin, WidgetsBindingObserver {
  static const int baslangicHakki = 5;
  static const int reklamHakPaketi = 3;
  static const int maxOyundaReklamHakki = 2;
  static const int reklamCooldownSaniye = 600; // 10 dakika

  static const int kademePuanAdimi = 1750;
  static const int agacDegisimPuanAdimi = 1100;
  static const double agacDegisimMinSureSn = 32.0;

  static const String rekorKey = 'canopy_bunch_best_score_v1';
  static const String sesAyariKey = 'canopy_bunch_sound_enabled_v1';
  static const String profilBagliKey = 'canopy_bunch_profile_connected_v1';
  static const String profilAdKey = 'canopy_bunch_profile_name_v1';

  final Random _rnd = Random();
  final OrmanSesMotoru _sesMotoru = OrmanSesMotoru();
  final OdulluReklamYoneticisi _reklamYoneticisi = OdulluReklamYoneticisi();

  late final AnimationController _gameLoopController;
  DateTime? _sonFrameZamani;

  int puan = 0;
  int rekor = 0;
  int kalanHak = baslangicHakki;

  int aktifAgacSayisi = 3;
  int sonAgacDegisimPuani = 0;
  double agacDegisimSureSayaci = 0.0;
  int oncekiHizKademesi = 1;

  int geriSayimDegeri = 3;
  double geriSayimSure = 0.0;

  bool oyunBitti = false;
  bool oyunDuraklatildi = false;
  bool ayarlarAcik = false;
  bool liderlikAcik = false;
  bool yeniRekorKirildi = false;
  bool sesAcik = true;

  bool profilBagli = false;
  String oyuncuAdi = 'CanopyPlayer';

  int buOyundaReklamSayisi = 0;
  bool reklamGosteriliyor = false;
  String? reklamHataMesaji;
  DateTime? reklamCooldownBitisZamani;
  bool cooldownMesajGosteriliyor = false;

  double oyuncuX = 0.5;

  int? aktifMaymunAgac;
  double maymunKalanSure = 0.0;

  double firlatmaSayaci = 0.65;
  int _nesneIdSayaci = 0;
  final List<DuserNesne> _nesneler = [];

  String? anlikBildirimMetni;
  Color anlikBildirimRengi = Colors.white;
  double durumMesajSure = 0.0;

  Timer? _uiSayacTimer;

  OyuncuMetinleri get t => widget.metinler;

  int get aktifHizKademesi {
    return ((puan ~/ kademePuanAdimi) + 1).clamp(1, 4);
  }

  double get _zorlukCarpani {
    final kademeIciOran =
        ((puan % kademePuanAdimi) / kademePuanAdimi).clamp(0.0, 1.0);
    final temelKademeHizi = 1.25 + (aktifHizKademesi - 1) * 0.36;
    final puanIciArtis = kademeIciOran * 0.24;
    return (temelKademeHizi + puanIciArtis) * 1.50;
  }

  double get _firlatmaAraligi {
    return (1.15 / _zorlukCarpani).clamp(0.32, 0.95);
  }

  int _muzPuani(int tier) {
    switch (tier) {
      case 1:
        return 10;
      case 2:
        return 12;
      case 3:
        return 15;
      default:
        return 20;
    }
  }

  int _coconutPuani(int tier) {
    switch (tier) {
      case 1:
        return 20;
      case 2:
        return 22;
      case 3:
        return 25;
      default:
        return 30;
    }
  }

  int _ananasPuani(int tier) {
    switch (tier) {
      case 1:
        return 30;
      case 2:
        return 32;
      case 3:
        return 35;
      default:
        return 40;
    }
  }

  bool get _oyunAktifDegil =>
      oyunBitti ||
      oyunDuraklatildi ||
      ayarlarAcik ||
      liderlikAcik ||
      geriSayimDegeri > 0;

  void _geriSayimBaslat() {
    geriSayimDegeri = 3;
    geriSayimSure = 0.0;
    _sonFrameZamani = DateTime.now();
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _kayitliVerileriYukle();

    _reklamYoneticisi.reklamYukle(
      onHazir: () {
        if (mounted) setState(() {});
      },
    );

    _gameLoopController = AnimationController(
      vsync: this,
      duration: const Duration(days: 1),
    )..addListener(_onTick);
    _gameLoopController.repeat();

    _uiSayacTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      if (reklamCooldownBitisZamani != null) {
        final kalan = reklamCooldownBitisZamani!.difference(DateTime.now());
        if (kalan.isNegative || kalan.inSeconds <= 0) {
          setState(() {
            reklamCooldownBitisZamani = null;
            cooldownMesajGosteriliyor = false;
            buOyundaReklamSayisi = 0;
          });
        } else if (cooldownMesajGosteriliyor) {
          setState(() {});
        }
      }
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.inactive) {
      _sesMotoru.muzigiDurdur();
    } else if (state == AppLifecycleState.resumed && sesAcik) {
      _sesMotoru.muzigiBaslat();
    }
  }

  Future<void> _kayitliVerileriYukle() async {
    bool kayitliSes = true;
    int kayitliRekor = 0;
    bool bagli = false;
    String ad = 'CanopyPlayer';

    try {
      final prefs = await SharedPreferences.getInstance();
      kayitliSes = prefs.getBool(sesAyariKey) ?? true;
      kayitliRekor = prefs.getInt(rekorKey) ?? 0;
      bagli = prefs.getBool(profilBagliKey) ?? false;
      ad = prefs.getString(profilAdKey) ?? 'CanopyPlayer';
    } catch (_) {}

    if (!mounted) return;
    setState(() {
      rekor = kayitliRekor;
      sesAcik = kayitliSes;
      profilBagli = bagli;
      oyuncuAdi = ad;
    });

    try {
      await _sesMotoru.hazirla(kayitliSes);
    } catch (_) {}
  }

  Future<void> _profilBagla() async {
    final yeniAd = profilBagli ? oyuncuAdi : 'Player_${100 + rekor % 900}';
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(profilBagliKey, true);
      await prefs.setString(profilAdKey, yeniAd);
    } catch (_) {}

    if (!mounted) return;
    setState(() {
      profilBagli = true;
      oyuncuAdi = yeniAd;
    });
  }

  Future<void> _profilAdiKaydet(String yeniAd) async {
    final temizAd = yeniAd.trim();
    if (temizAd.isEmpty) return;

    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(profilBagliKey, true);
      await prefs.setString(profilAdKey, temizAd);
    } catch (_) {}

    if (!mounted) return;
    setState(() {
      profilBagli = true;
      oyuncuAdi = temizAd;
    });
  }

  Future<void> _profilAdiDuzenleDialog() async {
    final controller = TextEditingController(text: oyuncuAdi);
    await showDialog<void>(
      context: context,
      builder: (ctx) {
        return AlertDialog(
          backgroundColor: const Color(0xFF16241B),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
            side: const BorderSide(color: Colors.amberAccent, width: 1.5),
          ),
          title: Text(
            t.editProfileDialogTitle,
            style: const TextStyle(
              color: Colors.amberAccent,
              fontWeight: FontWeight.w900,
            ),
          ),
          content: TextField(
            controller: controller,
            maxLength: 20,
            style: const TextStyle(color: Colors.white),
            decoration: const InputDecoration(
              counterStyle: TextStyle(color: Colors.white54),
              enabledBorder: UnderlineInputBorder(
                borderSide: BorderSide(color: Colors.white38),
              ),
              focusedBorder: UnderlineInputBorder(
                borderSide: BorderSide(color: Colors.amberAccent),
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: Text(
                t.closeBtn,
                style: const TextStyle(color: Colors.white70),
              ),
            ),
            ElevatedButton(
              onPressed: () {
                _profilAdiKaydet(controller.text);
                Navigator.of(ctx).pop();
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.amberAccent,
                foregroundColor: Colors.black,
              ),
              child: Text(
                t.saveBtn,
                style: const TextStyle(fontWeight: FontWeight.w900),
              ),
            ),
          ],
        );
      },
    );
    controller.dispose();
  }

  Future<void> _sesAyariniDegistir(bool yeniDurum) async {
    setState(() {
      sesAcik = yeniDurum;
    });

    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(sesAyariKey, yeniDurum);
    } catch (_) {}
    await _sesMotoru.sesDurumunuAyarla(yeniDurum);
  }

  Future<void> _rekoruKaydet(int yeniRekor) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setInt(rekorKey, yeniRekor);
    } catch (_) {}
  }

  void _kademeVeAgacKontrolEt() {
    final yeniKademe = aktifHizKademesi;
    if (yeniKademe != oncekiHizKademesi) {
      oncekiHizKademesi = yeniKademe;
    }

    if (agacDegisimSureSayaci >= agacDegisimMinSureSn &&
        (puan - sonAgacDegisimPuani) >= agacDegisimPuanAdimi) {
      aktifAgacSayisi = aktifAgacSayisi == 3 ? 4 : 3;
      sonAgacDegisimPuani = puan;
      agacDegisimSureSayaci = 0.0;

      if (aktifMaymunAgac != null && aktifMaymunAgac! >= aktifAgacSayisi) {
        aktifMaymunAgac = 0;
      }
    }
  }

  void _bildirimGoster(String metin, Color renk, {double sure = 0.85}) {
    anlikBildirimMetni = metin;
    anlikBildirimRengi = renk;
    durumMesajSure = sure;
  }

  void _onTick() {
    final simdi = DateTime.now();
    if (_sonFrameZamani == null) {
      _sonFrameZamani = simdi;
      return;
    }

    final dt =
        (simdi.difference(_sonFrameZamani!).inMicroseconds / 1000000.0)
            .clamp(0.0, 0.05);
    _sonFrameZamani = simdi;

    if (geriSayimDegeri > 0 &&
        !oyunBitti &&
        !oyunDuraklatildi &&
        !ayarlarAcik &&
        !liderlikAcik) {
      setState(() {
        geriSayimSure += dt;
        if (geriSayimSure >= 0.75) {
          geriSayimSure = 0.0;
          if (geriSayimDegeri > 1) {
            geriSayimDegeri -= 1;
          } else {
            geriSayimDegeri = 0;
          }
        }
      });
      return;
    }

    if (_oyunAktifDegil) return;

    setState(() {
      _guncelle(dt);
    });
  }

  void _guncelle(double dt) {
    agacDegisimSureSayaci += dt;

    if (maymunKalanSure > 0) {
      maymunKalanSure -= dt;
      if (maymunKalanSure <= 0) {
        aktifMaymunAgac = null;
      }
    }

    if (durumMesajSure > 0) {
      durumMesajSure -= dt;
      if (durumMesajSure <= 0) {
        anlikBildirimMetni = null;
      }
    }

    firlatmaSayaci -= dt;
    if (firlatmaSayaci <= 0) {
      _maymunVeNesneFirlat();
      firlatmaSayaci = _firlatmaAraligi * (0.82 + _rnd.nextDouble() * 0.36);
    }

    const double sepetY = 0.82;
    const double sepetYariGenislik = 0.14;
    const double zeminY = 0.91;

    final List<DuserNesne> kalacakNesneler = [];

    for (final nesne in _nesneler) {
      nesne.vy += 0.093 * _zorlukCarpani * dt;
      nesne.x = (nesne.x + nesne.vx * dt).clamp(0.06, 0.94);
      nesne.y += nesne.vy * dt;
      nesne.aci += nesne.donusHizi * dt;

      final dikeyYakin = (nesne.y - sepetY).abs() < 0.055;
      final yatayYakin = (nesne.x - oyuncuX).abs() <= sepetYariGenislik;

      if (dikeyYakin && yatayYakin && nesne.vy > 0) {
        puan += nesne.puanDegeri;
        _bildirimGoster('+${nesne.puanDegeri}', Colors.amberAccent,
            sure: 0.65);

        if (nesne.tur == NesneTuru.para100 || nesne.tur == NesneTuru.para200) {
          _sesMotoru.bonusSesiCal();
        } else {
          _sesMotoru.yakalaSesiCal();
        }

        if (puan > rekor) {
          rekor = puan;
          yeniRekorKirildi = true;
          _rekoruKaydet(rekor);
        }
        _kademeVeAgacKontrolEt();
        continue;
      }

      if (nesne.y >= zeminY) {
        if (nesne.tur == NesneTuru.muz ||
            nesne.tur == NesneTuru.coconut ||
            nesne.tur == NesneTuru.ananas) {
          kalanHak = max(0, kalanHak - 1);
          _bildirimGoster(t.missToast(), Colors.redAccent.shade100, sure: 0.7);
          _sesMotoru.iskaSesiCal();

          if (kalanHak <= 0) {
            oyunBitti = true;
            oyunDuraklatildi = false;
            return;
          }
        }
        continue;
      }

      kalacakNesneler.add(nesne);
    }

    _nesneler
      ..clear()
      ..addAll(kalacakNesneler);
  }

  void _maymunVeNesneFirlat() {
    final int secilenAgac = _rnd.nextInt(aktifAgacSayisi);
    aktifMaymunAgac = secilenAgac;
    maymunKalanSure = 0.55;
    _sesMotoru.maymunSesiCal();

    final double baslangicX = _agacMerkezX(secilenAgac);
    final double hedefeEgilim = (oyuncuX - baslangicX) * 0.22;
    final double rastgeleSapma = (_rnd.nextDouble() - 0.5) * 0.16;

    final double zar = _rnd.nextDouble();
    final int tier = aktifHizKademesi;
    NesneTuru tur = NesneTuru.muz;
    int puanDegeri = _muzPuani(tier);

    if (zar < 0.015) {
      tur = NesneTuru.para200;
      puanDegeri = 200;
    } else if (zar < 0.035) {
      tur = NesneTuru.para100;
      puanDegeri = 100;
    } else if (zar < 0.085) {
      tur = NesneTuru.ananas;
      puanDegeri = _ananasPuani(tier);
    } else if (zar < 0.225) {
      tur = NesneTuru.coconut;
      puanDegeri = _coconutPuani(tier);
    }

    _nesneler.add(
      DuserNesne(
        id: ++_nesneIdSayaci,
        tur: tur,
        puanDegeri: puanDegeri,
        x: baslangicX,
        y: 0.28,
        vx: (hedefeEgilim + rastgeleSapma).clamp(-0.24, 0.24),
        vy: (0.285 + _rnd.nextDouble() * 0.09) * _zorlukCarpani,
        aci: _rnd.nextDouble() * pi * 2,
        donusHizi: (_rnd.nextBool() ? 1 : -1) * (3.6 + _rnd.nextDouble() * 3.2),
      ),
    );
  }

  double _agacMerkezX(int index) {
    const double solKenar = 0.14;
    const double sagKenar = 0.86;
    if (aktifAgacSayisi <= 1) return 0.5;
    return solKenar + (sagKenar - solKenar) * (index / (aktifAgacSayisi - 1));
  }

  Future<void> _reklamIzleHakAl() async {
    if (reklamGosteriliyor) return;
    final now = DateTime.now();

    if (reklamCooldownBitisZamani != null &&
        now.isBefore(reklamCooldownBitisZamani!)) {
      setState(() {
        cooldownMesajGosteriliyor = true;
        reklamHataMesaji = null;
      });
      return;
    }

    if (buOyundaReklamSayisi >= maxOyundaReklamHakki) {
      setState(() {
        reklamCooldownBitisZamani =
            now.add(const Duration(seconds: reklamCooldownSaniye));
        cooldownMesajGosteriliyor = true;
        reklamHataMesaji = null;
      });
      return;
    }

    if (!_reklamYoneticisi.reklamHazir) {
      _reklamYoneticisi.reklamYukle(
        onHazir: () {
          if (mounted) setState(() {});
        },
      );
      setState(() {
        reklamHataMesaji = t.adNotReadyMsg();
      });
      return;
    }

    setState(() {
      reklamGosteriliyor = true;
      reklamHataMesaji = null;
    });

    await _sesMotoru.muzigiDurdur();
    final odulAlindi = await _reklamYoneticisi.reklamGosterVeOdulAl();
    if (sesAcik) {
      await _sesMotoru.muzigiBaslat();
    }

    if (!mounted) return;
    setState(() {
      reklamGosteriliyor = false;
      if (odulAlindi) {
        buOyundaReklamSayisi += 1;
        kalanHak = reklamHakPaketi;
        oyunBitti = false;
        cooldownMesajGosteriliyor = false;
        reklamHataMesaji = null;
        anlikBildirimMetni = null;
        _geriSayimBaslat();
      } else {
        reklamHataMesaji = t.adNotReadyMsg();
      }
    });
  }

  String _mmssFormat(Duration d) {
    final toplamSn = max(0, d.inSeconds);
    final dk = (toplamSn ~/ 60).toString().padLeft(2, '0');
    final sn = (toplamSn % 60).toString().padLeft(2, '0');
    return '$dk:$sn';
  }

  int _genelSiraHesapla() {
    final puanlar = _top10Listesi()
        .map((e) => e.puan)
        .where((p) => !p.isNaN)
        .toList();
    int sira = 1;
    for (final p in puanlar) {
      if (p > rekor) sira += 1;
    }
    return sira;
  }

  List<LiderlikGirdisi> _top10Listesi() {
    const tabanSkorlar = [
      ('JungleAce', 6200, Colors.amber),
      ('Bananator', 5150, Colors.orangeAccent),
      ('CanopyPro', 4280, Colors.lightGreenAccent),
      ('LeafRunner', 3540, Colors.cyanAccent),
      ('Treetop99', 2890, Colors.pinkAccent),
      ('BasketKing', 2240, Colors.tealAccent),
      ('RhythmMonkey', 1760, Colors.amberAccent),
      ('TropikHiz', 1320, Colors.limeAccent),
      ('OrmanKusu', 940, Colors.lightBlueAccent),
      ('NovaCatch', 620, Colors.purpleAccent),
    ];

    final liste = <LiderlikGirdisi>[
      for (int i = 0; i < tabanSkorlar.length; i++)
        LiderlikGirdisi(
          ad: tabanSkorlar[i].$1,
          puan: tabanSkorlar[i].$2,
          ben: false,
          renk: tabanSkorlar[i].$3,
        ),
      LiderlikGirdisi(
        ad: profilBagli ? oyuncuAdi : (t.isTr ? 'Sen' : 'You'),
        puan: rekor,
        ben: true,
        renk: Colors.amberAccent,
      ),
    ];

    liste.sort((a, b) => b.puan.compareTo(a.puan));
    return liste.take(10).toList();
  }

  void _oyunuDuraklat() {
    if (oyunBitti) return;
    setState(() {
      oyunDuraklatildi = true;
    });
  }

  void _oyunuDevamEttir() {
    setState(() {
      oyunDuraklatildi = false;
      _geriSayimBaslat();
    });
  }

  void _ayarlariAc() {
    setState(() {
      ayarlarAcik = true;
    });
  }

  void _ayarlariKapat() {
    setState(() {
      ayarlarAcik = false;
      _sonFrameZamani = DateTime.now();
    });
  }

  void _liderligiAc() {
    setState(() {
      liderlikAcik = true;
    });
  }

  void _liderligiKapat() {
    setState(() {
      liderlikAcik = false;
      _sonFrameZamani = DateTime.now();
    });
  }

  void _oyunuSifirla() {
    setState(() {
      oyunBitti = false;
      oyunDuraklatildi = false;
      ayarlarAcik = false;
      liderlikAcik = false;
      yeniRekorKirildi = false;
      puan = 0;
      kalanHak = baslangicHakki;
      aktifAgacSayisi = 3;
      sonAgacDegisimPuani = 0;
      agacDegisimSureSayaci = 0.0;
      oncekiHizKademesi = 1;
      buOyundaReklamSayisi = 0;
      cooldownMesajGosteriliyor = false;
      reklamHataMesaji = null;
      oyuncuX = 0.5;
      aktifMaymunAgac = null;
      maymunKalanSure = 0;
      firlatmaSayaci = 0.65;
      anlikBildirimMetni = null;
      _nesneler.clear();
      _geriSayimBaslat();
    });
  }

  void _hareketEttir(double localX, double genislik) {
    if (_oyunAktifDegil || genislik <= 0) return;
    setState(() {
      oyuncuX = (localX / genislik).clamp(0.14, 0.86);
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _uiSayacTimer?.cancel();
    _gameLoopController.dispose();
    _reklamYoneticisi.kapat();
    _sesMotoru.kapat();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final genelSira = _genelSiraHesapla();
    final tier = aktifHizKademesi;

    return Scaffold(
      body: LayoutBuilder(
        builder: (context, constraints) {
          final width = constraints.maxWidth;
          final height = constraints.maxHeight;

          return GestureDetector(
            behavior: HitTestBehavior.opaque,
            onPanDown: (details) =>
                _hareketEttir(details.localPosition.dx, width),
            onPanUpdate: (details) =>
                _hareketEttir(details.localPosition.dx, width),
            onTapDown: (details) =>
                _hareketEttir(details.localPosition.dx, width),
            child: Stack(
              children: [
                CustomPaint(
                  size: Size(width, height),
                  painter: OrmanOyunuPainter(
                    agacSayisi: aktifAgacSayisi,
                    agacMerkezXFn: _agacMerkezX,
                    aktifMaymunAgac: aktifMaymunAgac,
                    oyuncuX: oyuncuX,
                    nesneler: _nesneler,
                  ),
                ),
                SafeArea(
                  child: Padding(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                    child: Column(
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Flexible(
                              flex: 3,
                              child: _BilgiRozeti(
                                baslik: '${t.bestLabel} (#$genelSira)',
                                deger: '$rekor',
                                ikon: Icons.emoji_events,
                                vurguRengi: Colors.amber,
                              ),
                            ),
                            const SizedBox(width: 6),
                            Flexible(
                              flex: 4,
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 14, vertical: 6),
                                decoration: BoxDecoration(
                                  color: Colors.black.withOpacity(0.62),
                                  borderRadius: BorderRadius.circular(20),
                                  border: Border.all(
                                      color: Colors.amberAccent, width: 2),
                                ),
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Text(
                                      t.scoreLabel,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        color: Colors.white70,
                                        fontSize: 11,
                                        fontWeight: FontWeight.bold,
                                        letterSpacing: 1.2,
                                      ),
                                    ),
                                    Text(
                                      '$puan',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 26,
                                        fontWeight: FontWeight.w900,
                                        height: 1.1,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                            const SizedBox(width: 6),
                            Flexible(
                              flex: 3,
                              child: _SadeceKalpRozeti(deger: '$kalanHak'),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 10, vertical: 5),
                              decoration: BoxDecoration(
                                color: Colors.black.withOpacity(0.48),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    '$aktifAgacSayisi',
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 12,
                                      fontWeight: FontWeight.w900,
                                    ),
                                  ),
                                  const SizedBox(width: 3),
                                  const Icon(
                                    Icons.park_rounded,
                                    color: Colors.lightGreenAccent,
                                    size: 16,
                                  ),
                                  const SizedBox(width: 8),
                                  _UcgenHizGostergesi(kademe: tier),
                                ],
                              ),
                            ),
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                _KucukKontrolButonu(
                                  ikon: Icons.leaderboard_rounded,
                                  onTap: _liderligiAc,
                                ),
                                const SizedBox(width: 6),
                                _KucukKontrolButonu(
                                  ikon: oyunDuraklatildi
                                      ? Icons.play_arrow_rounded
                                      : Icons.pause_rounded,
                                  onTap: oyunBitti
                                      ? null
                                      : (oyunDuraklatildi
                                          ? _oyunuDevamEttir
                                          : _oyunuDuraklat),
                                ),
                                const SizedBox(width: 6),
                                _KucukKontrolButonu(
                                  ikon: Icons.settings_rounded,
                                  onTap: _ayarlariAc,
                                ),
                              ],
                            ),
                          ],
                        ),
                        if (anlikBildirimMetni != null) ...[
                          const SizedBox(height: 14),
                          Text(
                            anlikBildirimMetni!,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: anlikBildirimRengi,
                              fontSize: 20,
                              fontWeight: FontWeight.w900,
                              shadows: const [
                                Shadow(
                                    blurRadius: 6,
                                    color: Colors.black,
                                    offset: Offset(1, 2)),
                              ],
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
                if (geriSayimDegeri > 0 &&
                    !oyunBitti &&
                    !oyunDuraklatildi &&
                    !ayarlarAcik &&
                    !liderlikAcik)
                  _GeriSayimKatmani(),
                if (oyunDuraklatildi && !oyunBitti) _DuraklatildiKatmani(),
                if (oyunBitti) _HakBittiKatmani(),
                if (ayarlarAcik) _AyarlarKatmani(),
                if (liderlikAcik) _LeaderboardKatmani(),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _GeriSayimKatmani() {
    return IgnorePointer(
      child: Center(
        child: Text(
          '$geriSayimDegeri',
          style: const TextStyle(
            color: Colors.amberAccent,
            fontSize: 96,
            fontWeight: FontWeight.w900,
            height: 1.0,
            shadows: [
              Shadow(blurRadius: 16, color: Colors.black, offset: Offset(0, 4)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _DuraklatildiKatmani() {
    return Container(
      color: Colors.black.withOpacity(0.72),
      child: Center(
        child: Container(
          margin: const EdgeInsets.all(24),
          padding: const EdgeInsets.all(24),
          constraints: const BoxConstraints(maxWidth: 360),
          decoration: BoxDecoration(
            color: const Color(0xFF16241B),
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: Colors.amberAccent, width: 2),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.pause_circle_filled_rounded,
                  color: Colors.amberAccent, size: 54),
              const SizedBox(height: 12),
              Text(
                t.pausedTitle,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 22,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: _oyunuDevamEttir,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.amberAccent,
                    foregroundColor: Colors.black,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  icon: const Icon(Icons.play_arrow_rounded),
                  label: Text(
                    t.resumeBtn,
                    style: const TextStyle(
                        fontWeight: FontWeight.w900, fontSize: 15),
                  ),
                ),
              ),
              const SizedBox(height: 10),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: _oyunuSifirla,
                  style: OutlinedButton.styleFrom(
                    foregroundColor: Colors.white,
                    side: const BorderSide(color: Colors.white38),
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  icon: const Icon(Icons.replay_rounded),
                  label: Text(
                    t.restartGameBtn,
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _AyarlarKatmani() {
    return Container(
      color: Colors.black.withOpacity(0.78),
      child: Center(
        child: Container(
          margin: const EdgeInsets.all(24),
          padding: const EdgeInsets.all(20),
          constraints: const BoxConstraints(maxWidth: 360),
          decoration: BoxDecoration(
            color: const Color(0xFF16241B),
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: Colors.amberAccent, width: 2),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                t.settingsTitle,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 21,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(height: 16),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                decoration: BoxDecoration(
                  color: Colors.black38,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          sesAcik
                              ? Icons.volume_up_rounded
                              : Icons.volume_off_rounded,
                          color: Colors.amberAccent,
                        ),
                        const SizedBox(width: 10),
                        Text(
                          '${t.soundToggleLabel}: ${sesAcik ? t.soundOn : t.soundOff}',
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                            fontSize: 13.5,
                          ),
                        ),
                      ],
                    ),
                    Switch(
                      value: sesAcik,
                      activeColor: Colors.amberAccent,
                      onChanged: (val) => _sesAyariniDegistir(val),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                decoration: BoxDecoration(
                  color: Colors.black38,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                t.googleProfileTitle,
                                style: const TextStyle(
                                  color: Colors.white70,
                                  fontSize: 11.5,
                                ),
                              ),
                              Text(
                                profilBagli ? oyuncuAdi : t.signInGoogle,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 14,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        ElevatedButton(
                          onPressed: profilBagli ? null : _profilBagla,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.lightGreenAccent,
                            foregroundColor: Colors.black,
                          ),
                          child: Text(
                            profilBagli ? t.connectedGoogle : t.signInGoogle,
                            style: const TextStyle(
                                fontSize: 11.5, fontWeight: FontWeight.bold),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Align(
                      alignment: Alignment.centerRight,
                      child: TextButton.icon(
                        onPressed: _profilAdiDuzenleDialog,
                        icon: const Icon(Icons.edit_rounded,
                            color: Colors.amberAccent, size: 16),
                        label: Text(
                          t.editProfileBtn,
                          style: const TextStyle(
                            color: Colors.amberAccent,
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 18),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: _ayarlariKapat,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.amberAccent,
                    foregroundColor: Colors.black,
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  child: Text(
                    t.closeBtn,
                    style: const TextStyle(
                      fontWeight: FontWeight.w900,
                      fontSize: 15,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _LeaderboardKatmani() {
    final top10 = _top10Listesi();
    final sira = _genelSiraHesapla();

    return Container(
      color: Colors.black.withOpacity(0.82),
      child: SafeArea(
        child: Center(
          child: Container(
            margin: const EdgeInsets.all(18),
            padding: const EdgeInsets.all(18),
            constraints: const BoxConstraints(maxWidth: 400, maxHeight: 540),
            decoration: BoxDecoration(
              color: const Color(0xFF16241B),
              borderRadius: BorderRadius.circular(24),
              border: Border.all(color: Colors.amberAccent, width: 2),
            ),
            child: Column(
              children: [
                Text(
                  t.top10Title,
                  style: const TextStyle(
                    color: Colors.amberAccent,
                    fontSize: 18,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  '${profilBagli ? oyuncuAdi : (t.isTr ? "Oyuncu" : "Player")} • ${t.bestScore}: $rekor • ${t.rankLabel}: #$sira',
                  style: const TextStyle(color: Colors.white70, fontSize: 12),
                ),
                const SizedBox(height: 12),
                Expanded(
                  child: ListView.separated(
                    itemCount: top10.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 6),
                    itemBuilder: (context, index) {
                      final item = top10[index];
                      return Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 8),
                        decoration: BoxDecoration(
                          color: item.ben
                              ? Colors.amberAccent.withOpacity(0.18)
                              : Colors.black38,
                          borderRadius: BorderRadius.circular(12),
                          border: item.ben
                              ? Border.all(color: Colors.amberAccent)
                              : null,
                        ),
                        child: Row(
                          children: [
                            Text(
                              '#${index + 1}',
                              style: const TextStyle(
                                color: Colors.amberAccent,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                            const SizedBox(width: 10),
                            CircleAvatar(
                              radius: 14,
                              backgroundColor: item.renk,
                              child: Text(
                                item.ad.characters.first.toUpperCase(),
                                style: const TextStyle(
                                    color: Colors.black,
                                    fontWeight: FontWeight.bold,
                                    fontSize: 12),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                item.ad,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.bold),
                              ),
                            ),
                            Text(
                              '${item.puan}',
                              style: const TextStyle(
                                color: Colors.amberAccent,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                ),
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: _liderligiKapat,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.amberAccent,
                      foregroundColor: Colors.black,
                    ),
                    child: Text(
                      t.closeBtn,
                      style: const TextStyle(fontWeight: FontWeight.w900),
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

  Widget _HakBittiKatmani() {
    final kalanAdHak = max(0, maxOyundaReklamHakki - buOyundaReklamSayisi);
    final cooldownAktif = reklamCooldownBitisZamani != null &&
        DateTime.now().isBefore(reklamCooldownBitisZamani!);
    final kalanSure = cooldownAktif
        ? reklamCooldownBitisZamani!.difference(DateTime.now())
        : Duration.zero;
    final mesajGoster = cooldownMesajGosteriliyor && cooldownAktif;
    final adHazir = _reklamYoneticisi.reklamHazir && !reklamGosteriliyor;

    return Container(
      color: Colors.black.withOpacity(0.85),
      child: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Container(
              width: double.infinity,
              constraints: const BoxConstraints(maxWidth: 420),
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: const Color(0xFF16241B),
                borderRadius: BorderRadius.circular(24),
                border: Border.all(color: Colors.amberAccent, width: 2),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    t.gameOver,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 26,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  if (yeniRekorKirildi) ...[
                    const SizedBox(height: 6),
                    Text(
                      t.newBest,
                      style: const TextStyle(
                        color: Colors.amberAccent,
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                  const SizedBox(height: 12),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: [
                      _OzetKutusu(etiket: t.yourScore, deger: '$puan'),
                      _OzetKutusu(etiket: t.bestScore, deger: '$rekor'),
                    ],
                  ),
                  const SizedBox(height: 16),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      onPressed: reklamGosteriliyor ? null : _reklamIzleHakAl,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.amberAccent,
                        foregroundColor: Colors.black,
                        padding: const EdgeInsets.symmetric(vertical: 13),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      icon: const Icon(Icons.ondemand_video_rounded),
                      label: Text(
                        t.watchAdForLives(kalanAdHak, adHazir),
                        style: const TextStyle(
                            fontWeight: FontWeight.w900, fontSize: 13.5),
                      ),
                    ),
                  ),
                  if (mesajGoster) ...[
                    const SizedBox(height: 10),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: Colors.redAccent.withOpacity(0.18),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: Colors.redAccent),
                      ),
                      child: Text(
                        t.adLimitCooldownMsg(_mmssFormat(kalanSure)),
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 13,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ],
                  if (reklamHataMesaji != null && !mesajGoster) ...[
                    const SizedBox(height: 10),
                    Text(
                      reklamHataMesaji!,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: Colors.amberAccent,
                        fontSize: 12.5,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                  const SizedBox(height: 10),
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      onPressed: _oyunuSifirla,
                      style: OutlinedButton.styleFrom(
                        foregroundColor: Colors.white,
                        side: const BorderSide(color: Colors.white38),
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      icon: const Icon(Icons.replay_rounded),
                      label: Text(
                        t.playAgain,
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _SadeceKalpRozeti extends StatelessWidget {
  final String deger;

  const _SadeceKalpRozeti({required this.deger});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.black.withOpacity(0.56),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.redAccent.withOpacity(0.75), width: 1.5),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Icons.favorite_rounded, color: Colors.redAccent, size: 18),
          const SizedBox(width: 6),
          Text(
            deger,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 15,
              fontWeight: FontWeight.w900,
            ),
          ),
        ],
      ),
    );
  }
}

class _UcgenHizGostergesi extends StatelessWidget {
  final int kademe;

  const _UcgenHizGostergesi({required this.kademe});

  @override
  Widget build(BuildContext context) {
    final adet = kademe.clamp(1, 4);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: List.generate(
        adet,
        (_) => const Icon(
          Icons.play_arrow_rounded,
          color: Colors.amberAccent,
          size: 15,
        ),
      ),
    );
  }
}

class _KucukKontrolButonu extends StatelessWidget {
  final IconData ikon;
  final VoidCallback? onTap;

  const _KucukKontrolButonu({
    required this.ikon,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.black.withOpacity(onTap == null ? 0.25 : 0.55),
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          padding: const EdgeInsets.all(7),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: Colors.white24),
          ),
          child: Icon(
            ikon,
            color: onTap == null ? Colors.white38 : Colors.amberAccent,
            size: 19,
          ),
        ),
      ),
    );
  }
}

class _BilgiRozeti extends StatelessWidget {
  final String baslik;
  final String deger;
  final IconData ikon;
  final Color vurguRengi;

  const _BilgiRozeti({
    required this.baslik,
    required this.deger,
    required this.ikon,
    required this.vurguRengi,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.black.withOpacity(0.56),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: vurguRengi.withOpacity(0.75), width: 1.5),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(ikon, color: vurguRengi, size: 16),
          const SizedBox(width: 5),
          Flexible(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  baslik,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Colors.white70,
                    fontSize: 9.5,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Text(
                  deger,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 14,
                    fontWeight: FontWeight.w900,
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

class _OzetKutusu extends StatelessWidget {
  final String etiket;
  final String deger;

  const _OzetKutusu({required this.etiket, required this.deger});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 10),
      decoration: BoxDecoration(
        color: Colors.black38,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        children: [
          Text(etiket,
              style: const TextStyle(color: Colors.white70, fontSize: 12)),
          Text(
            deger,
            style: const TextStyle(
              color: Colors.amberAccent,
              fontSize: 22,
              fontWeight: FontWeight.w900,
            ),
          ),
        ],
      ),
    );
  }
}

class OrmanOyunuPainter extends CustomPainter {
  final int agacSayisi;
  final double Function(int) agacMerkezXFn;
  final int? aktifMaymunAgac;
  final double oyuncuX;
  final List<DuserNesne> nesneler;

  OrmanOyunuPainter({
    required this.agacSayisi,
    required this.agacMerkezXFn,
    required this.aktifMaymunAgac,
    required this.oyuncuX,
    required this.nesneler,
  });

  @override
  void paint(Canvas canvas, Size size) {
    _ormanArkaPlaniniCiz(canvas, size);

    for (int i = 0; i < agacSayisi; i++) {
      final cx = agacMerkezXFn(i) * size.width;
      _muzAgaciVeMaymunCiz(canvas, size, cx, i == aktifMaymunAgac);
    }

    _sepetliKarakteriCiz(canvas, size, oyuncuX * size.width);

    for (final nesne in nesneler) {
      switch (nesne.tur) {
        case NesneTuru.muz:
          _muzuCiz(canvas, size, nesne);
          break;
        case NesneTuru.coconut:
          _coconutCiz(canvas, size, nesne);
          break;
        case NesneTuru.ananas:
          _ananasCiz(canvas, size, nesne);
          break;
        case NesneTuru.para100:
        case NesneTuru.para200:
          _madeniParaCiz(canvas, size, nesne);
          break;
      }
    }
  }

  void _ormanArkaPlaniniCiz(Canvas canvas, Size size) {
    final bgPaint = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          Color(0xFF1B4332),
          Color(0xFF2D6A4F),
          Color(0xFF52B788),
        ],
      ).createShader(Offset.zero & size);
    canvas.drawRect(Offset.zero & size, bgPaint);

    final ustYaprakKoyu = Paint()..color = const Color(0xFF1E4634);
    final ustYaprakAcik = Paint()..color = const Color(0xFF2D6A4F);
    for (double x = -15; x <= size.width + 20; x += 42) {
      canvas.drawCircle(Offset(x, 12), 28, ustYaprakKoyu);
      canvas.drawCircle(Offset(x + 18, 22), 24, ustYaprakAcik);
      canvas.drawCircle(Offset(x + 8, 42), 20, ustYaprakKoyu);
    }

    final uzakAgacPaint = Paint()
      ..color = const Color(0xFF1E4634).withOpacity(0.65);
    final uzakYaprakPaint = Paint()
      ..color = const Color(0xFF285943).withOpacity(0.7);
    for (double x = size.width * 0.08;
        x < size.width;
        x += size.width * 0.24) {
      canvas.drawRect(
        Rect.fromLTWH(x - 10, size.height * 0.22, 20, size.height * 0.7),
        uzakAgacPaint,
      );
      canvas.drawCircle(
          Offset(x, size.height * 0.28), 48, uzakYaprakPaint);
      canvas.drawCircle(
          Offset(x - 28, size.height * 0.32), 38, uzakYaprakPaint);
      canvas.drawCircle(
          Offset(x + 28, size.height * 0.32), 38, uzakYaprakPaint);
    }

    final zeminTop = size.height * 0.90;
    final zeminPaint = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [Color(0xFF40916C), Color(0xFF1B4332)],
      ).createShader(Rect.fromLTWH(0, zeminTop, size.width, size.height - zeminTop));
    canvas.drawRect(
      Rect.fromLTWH(0, zeminTop, size.width, size.height - zeminTop),
      zeminPaint,
    );
  }

  void _muzAgaciVeMaymunCiz(
      Canvas canvas, Size size, double cx, bool maymunCikti) {
    final tepeY = size.height * 0.23;
    final govdeAltY = size.height * 0.90;

    const int katmanSayisi = 6;
    final double govdeYukseklik = govdeAltY - tepeY;
    final double katmanYukseklik = govdeYukseklik / katmanSayisi;

    for (int k = 0; k < katmanSayisi; k++) {
      final y1 = tepeY + k * katmanYukseklik;
      final y2 = y1 + katmanYukseklik * 1.12;
      final oran = k / katmanSayisi;
      final yarimGenislik = 11.5 + oran * 5.0;

      final govdeRenk = k.isEven
          ? const Color(0xFF6B8E23)
          : const Color(0xFF556B2F);
      final katmanRect = RRect.fromRectAndRadius(
        Rect.fromLTRB(cx - yarimGenislik, y1, cx + yarimGenislik, y2),
        const Radius.circular(6),
      );

      canvas.drawRRect(katmanRect, Paint()..color = govdeRenk);
      canvas.drawRRect(
        katmanRect,
        Paint()
          ..color = const Color(0xFF2F4518)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.4,
      );
    }

    void muzYapraciCiz(double aci, double uzunluk, Color renk) {
      canvas.save();
      canvas.translate(cx, tepeY);
      canvas.rotate(aci);

      final yaprakPath = Path()
        ..moveTo(0, 0)
        ..quadraticBezierTo(uzunluk * 0.45, -16, uzunluk, 6)
        ..quadraticBezierTo(uzunluk * 0.48, 11, 0, 2)
        ..close();

      canvas.drawPath(yaprakPath, Paint()..color = renk);
      canvas.drawLine(
        const Offset(0, 1),
        Offset(uzunluk * 0.95, 5),
        Paint()
          ..color = const Color(0xFFA7C957)
          ..strokeWidth = 1.6,
      );
      canvas.restore();
    }

    muzYapraciCiz(-0.65, 44, const Color(0xFF2D6A4F));
    muzYapraciCiz(-pi + 0.65, 44, const Color(0xFF2D6A4F));
    muzYapraciCiz(-0.28, 50, const Color(0xFF40916C));
    muzYapraciCiz(-pi + 0.28, 50, const Color(0xFF40916C));

    if (maymunCikti) {
      final maymunY = tepeY + 38;
      final kurkKoyu = Paint()..color = const Color(0xFF3E2723);
      final kurkOrta = Paint()..color = const Color(0xFF5D4037);
      final kurkAcik = Paint()..color = const Color(0xFF795548);
      final tenRengi = Paint()..color = const Color(0xFFD9A679);
      final tenGolge = Paint()..color = const Color(0xFFBA8456);

      canvas.drawOval(
        Rect.fromCenter(center: Offset(cx, maymunY + 17), width: 40, height: 19),
        kurkOrta,
      );
      canvas.drawOval(
        Rect.fromCenter(center: Offset(cx, maymunY + 18), width: 19, height: 13),
        tenGolge,
      );

      for (final yon in [-1.0, 1.0]) {
        final kulakMerkez = Offset(cx + yon * 22, maymunY - 1);
        canvas.drawCircle(kulakMerkez, 10.0, kurkKoyu);
        canvas.drawCircle(kulakMerkez, 6.6, tenRengi);
      }

      for (final yon in [-1.0, 1.0]) {
        canvas.drawOval(
          Rect.fromCenter(
              center: Offset(cx + yon * 16, maymunY + 3), width: 12, height: 16),
          kurkAcik,
        );
      }

      canvas.drawOval(
        Rect.fromCenter(center: Offset(cx, maymunY - 1), width: 38, height: 35),
        kurkOrta,
      );
      canvas.drawOval(
        Rect.fromCenter(center: Offset(cx, maymunY - 16), width: 16, height: 8),
        kurkKoyu,
      );

      canvas.drawOval(
        Rect.fromCenter(
            center: Offset(cx - 6.0, maymunY - 2.5), width: 12, height: 11),
        tenRengi,
      );
      canvas.drawOval(
        Rect.fromCenter(
            center: Offset(cx + 6.0, maymunY - 2.5), width: 12, height: 11),
        tenRengi,
      );
      canvas.drawOval(
        Rect.fromCenter(
            center: Offset(cx, maymunY + 5.5), width: 21, height: 14),
        tenRengi,
      );

      final gozPaint = Paint()..color = const Color(0xFF140D09);
      final parlaklikPaint = Paint()..color = Colors.white;
      for (final yon in [-1.0, 1.0]) {
        final gx = cx + yon * 6.0;
        final gy = maymunY - 2.5;
        canvas.drawCircle(Offset(gx, gy), 3.2, gozPaint);
        canvas.drawCircle(Offset(gx + 1.0, gy - 1.0), 1.0, parlaklikPaint);
      }

      canvas.drawCircle(Offset(cx - 2.6, maymunY + 4.0), 1.4, tenGolge);
      canvas.drawCircle(Offset(cx + 2.6, maymunY + 4.0), 1.4, tenGolge);

      canvas.drawArc(
        Rect.fromCenter(center: Offset(cx, maymunY + 7.5), width: 11, height: 6.5),
        0.18,
        pi - 0.36,
        false,
        Paint()
          ..color = const Color(0xFF3E2723)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.7,
      );
    }

    muzYapraciCiz(0.42, 46, const Color(0xFF52B788));
    muzYapraciCiz(pi - 0.42, 46, const Color(0xFF52B788));
    muzYapraciCiz(0.15, 38, const Color(0xFF74C69D));
    muzYapraciCiz(pi - 0.15, 38, const Color(0xFF74C69D));
  }

  void _muzuCiz(Canvas canvas, Size size, DuserNesne nesne) {
    canvas.save();
    canvas.translate(nesne.x * size.width, nesne.y * size.height);
    canvas.rotate(nesne.aci);
    canvas.scale(1.38);

    final haloPath = Path()
      ..moveTo(-14, -6)
      ..quadraticBezierTo(0, 16, 15, -5)
      ..quadraticBezierTo(2, 6, -14, -6)
      ..close();
    canvas.drawPath(
      haloPath,
      Paint()
        ..color = Colors.black.withOpacity(0.35)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3.8,
    );

    canvas.drawPath(haloPath, Paint()..color = const Color(0xFFFFE135));
    canvas.drawPath(
      haloPath,
      Paint()
        ..color = const Color(0xFF5C3A21)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.8,
    );
    canvas.drawCircle(
        const Offset(-14, -6), 2.8, Paint()..color = const Color(0xFF4A2E1B));

    canvas.restore();
  }

  void _coconutCiz(Canvas canvas, Size size, DuserNesne nesne) {
    canvas.save();
    canvas.translate(nesne.x * size.width, nesne.y * size.height);
    canvas.rotate(nesne.aci);
    canvas.scale(1.35);

    final kabukRect = Rect.fromCenter(center: Offset.zero, width: 26, height: 30);
    canvas.drawOval(
      kabukRect,
      Paint()..color = const Color(0xFF4E2A14),
    );

    final lifPaint = Paint()
      ..color = const Color(0xFF7B4826).withOpacity(0.75)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2;
    canvas.drawArc(
      Rect.fromCenter(center: const Offset(-3, 0), width: 20, height: 26),
      -1.2,
      2.4,
      false,
      lifPaint,
    );
    canvas.drawArc(
      Rect.fromCenter(center: const Offset(3, 0), width: 20, height: 26),
      1.9,
      2.4,
      false,
      lifPaint,
    );

    final gozPaint = Paint()..color = const Color(0xFF2B1508);
    canvas.drawCircle(const Offset(-4, -7), 1.8, gozPaint);
    canvas.drawCircle(const Offset(4, -7), 1.8, gozPaint);
    canvas.drawCircle(const Offset(0, -3.5), 1.9, gozPaint);

    canvas.drawOval(
      kabukRect,
      Paint()
        ..color = const Color(0xFF2A1407)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.8,
    );

    canvas.restore();
  }

  void _ananasCiz(Canvas canvas, Size size, DuserNesne nesne) {
    canvas.save();
    canvas.translate(nesne.x * size.width, nesne.y * size.height);
    canvas.rotate(nesne.aci);
    canvas.scale(1.32);

    final yaprakKoyu = Paint()..color = const Color(0xFF2E7D32);
    final yaprakAcik = Paint()..color = const Color(0xFF66BB6A);

    for (final angle in [-0.45, 0.0, 0.45]) {
      canvas.save();
      canvas.translate(0, -11);
      canvas.rotate(angle);
      final crownPath = Path()
        ..moveTo(-4, 0)
        ..lineTo(0, -13)
        ..lineTo(4, 0)
        ..close();
      canvas.drawPath(
          crownPath, angle == 0.0 ? yaprakAcik : yaprakKoyu);
      canvas.restore();
    }

    final govdeRect =
        Rect.fromCenter(center: const Offset(0, 3), width: 24, height: 28);
    canvas.drawOval(
      govdeRect,
      Paint()..color = const Color(0xFFF39C12),
    );

    canvas.save();
    canvas.clipPath(Path()..addOval(govdeRect));
    final desenPaint = Paint()
      ..color = const Color(0xFF9C5700)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.3;
    for (double d = -26; d <= 26; d += 8.5) {
      canvas.drawLine(
        Offset(d - 14, -14),
        Offset(d + 14, 20),
        desenPaint,
      );
      canvas.drawLine(
        Offset(d + 14, -14),
        Offset(d - 14, 20),
        desenPaint,
      );
    }
    canvas.restore();

    canvas.drawOval(
      govdeRect,
      Paint()
        ..color = const Color(0xFF6E3B00)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.8,
    );

    canvas.restore();
  }

  void _madeniParaCiz(Canvas canvas, Size size, DuserNesne nesne) {
    canvas.save();
    canvas.translate(nesne.x * size.width, nesne.y * size.height);

    canvas.drawCircle(
      Offset.zero,
      19,
      Paint()..color = Colors.black.withOpacity(0.35),
    );
    canvas.drawCircle(
      Offset.zero,
      17,
      Paint()..color = const Color(0xFFFFD54F),
    );
    canvas.drawCircle(
      Offset.zero,
      14,
      Paint()
        ..color = const Color(0xFFFF8F00)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.8,
    );

    final label = nesne.tur == NesneTuru.para200 ? '+200' : '+100';
    final tp = TextPainter(
      text: TextSpan(
        text: label,
        style: const TextStyle(
          color: Color(0xFF4E2600),
          fontSize: 9.5,
          fontWeight: FontWeight.w900,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();

    tp.paint(
      canvas,
      Offset(-tp.width / 2, -tp.height / 2),
    );

    canvas.restore();
  }

  void _sepetliKarakteriCiz(Canvas canvas, Size size, double cx) {
    final zeminY = size.height * 0.91;
    const double olcek = 1.38;

    canvas.save();
    canvas.translate(cx, zeminY);
    canvas.scale(olcek);

    final pantolonPaint = Paint()..color = const Color(0xFF264653);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(-11, -20, 8.5, 20),
        const Radius.circular(3),
      ),
      pantolonPaint,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(2.5, -20, 8.5, 20),
        const Radius.circular(3),
      ),
      pantolonPaint,
    );

    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(-16, -49, 32, 31),
        const Radius.circular(10),
      ),
      Paint()..color = const Color(0xFF1D3557),
    );

    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(-22, -45, 7, 18),
        const Radius.circular(3.5),
      ),
      Paint()..color = const Color(0xFFF1C27D),
    );

    final kolPath = Path()
      ..moveTo(12, -44)
      ..quadraticBezierTo(18, -62, 10, -76);
    canvas.drawPath(
      kolPath,
      Paint()
        ..color = const Color(0xFFF1C27D)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 6.5
        ..strokeCap = StrokeCap.round,
    );
    canvas.drawCircle(
      const Offset(10, -76),
      4.2,
      Paint()..color = const Color(0xFFF1C27D),
    );

    canvas.drawCircle(
        const Offset(0, -61), 15, Paint()..color = const Color(0xFFF1C27D));
    canvas.drawCircle(
        const Offset(-4.5, -62), 2.0, Paint()..color = Colors.black);
    canvas.drawCircle(
        const Offset(4.5, -62), 2.0, Paint()..color = Colors.black);
    canvas.drawArc(
      const Rect.fromLTWH(-3.8, -58, 7.6, 4.5),
      0.2,
      pi - 0.4,
      false,
      Paint()
        ..color = const Color(0xFF6D4C41)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.4,
    );

    final sepetMerkez = const Offset(0, -86);
    final sepetRect =
        Rect.fromCenter(center: sepetMerkez, width: 64, height: 28);

    canvas.drawOval(
      sepetRect,
      Paint()..color = const Color(0xFFD49A6A),
    );

    canvas.save();
    canvas.clipPath(Path()..addOval(sepetRect));

    final yatayOrgu = Paint()
      ..color = const Color(0xFF7F4F24).withOpacity(0.75)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;
    for (double y = sepetRect.top + 4; y < sepetRect.bottom; y += 5.0) {
      canvas.drawLine(
        Offset(sepetRect.left, y),
        Offset(sepetRect.right, y),
        yatayOrgu,
      );
    }

    final caprazOrgu = Paint()
      ..color = const Color(0xFF5C3A21).withOpacity(0.65)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.3;
    for (double x = sepetRect.left - 20; x < sepetRect.right + 20; x += 8.0) {
      canvas.drawLine(
        Offset(x, sepetRect.top),
        Offset(x + 16, sepetRect.bottom),
        caprazOrgu,
      );
      canvas.drawLine(
        Offset(x + 16, sepetRect.top),
        Offset(x, sepetRect.bottom),
        caprazOrgu,
      );
    }

    canvas.restore();

    canvas.drawOval(
      sepetRect,
      Paint()
        ..color = const Color(0xFF5C3A21)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.2,
    );
    canvas.drawOval(
      Rect.fromCenter(center: const Offset(0, -90), width: 54, height: 11),
      Paint()
        ..color = const Color(0xFF4A2E1B).withOpacity(0.7)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5,
    );

    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant OrmanOyunuPainter oldDelegate) => true;
}
