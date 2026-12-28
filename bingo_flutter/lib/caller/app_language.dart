class AppText {
  const AppText({
    required this.start,
    required this.stop,
    required this.reset,
    required this.timer,
    required this.seconds,
    required this.setTimerFirst,
    required this.ok,
    required this.gameOver,
    required this.voiceMissing,
    required this.mostCalled,
    required this.mostCalledEmpty,
    required this.language,
  });

  final String start;
  final String stop;
  final String reset;
  final String timer;
  final String seconds;
  final String setTimerFirst;
  final String ok;
  final String gameOver;
  final String voiceMissing;
  final String mostCalled;
  final String mostCalledEmpty;
  final String language;
}

class AppLanguage {
  const AppLanguage({
    required this.code,
    required this.name,
    this.voiceTag,
    this.recordingsFolder,
    required this.text,
  });

  final String code;
  final String name;
  final String? voiceTag;
  final String? recordingsFolder;
  final AppText text;
}

const AppLanguage indonesian = AppLanguage(
  code: 'id',
  name: 'Bahasa Indonesia',
  voiceTag: 'id-ID',
  recordingsFolder: 'audio/id',
  text: AppText(
    start: 'Mulai',
    stop: 'Stop',
    reset: 'Ulang',
    timer: 'Timer',
    seconds: 'Detik',
    setTimerFirst: 'Set timer dulu atuh',
    ok: 'Ok',
    gameOver: 'Permainan selesai',
    voiceMissing: 'Suara tidak tersedia',
    mostCalled: 'Paling sering keluar',
    mostCalledEmpty: 'Belum ada riwayat',
    language: 'Bahasa',
  ),
);

const AppLanguage english = AppLanguage(
  code: 'en',
  name: 'English',
  voiceTag: 'en-US',
  text: AppText(
    start: 'Start',
    stop: 'Stop',
    reset: 'Reset',
    timer: 'Timer',
    seconds: 'Seconds',
    setTimerFirst: 'Set the timer first',
    ok: 'OK',
    gameOver: 'Game over',
    voiceMissing: 'Voice unavailable',
    mostCalled: 'Most called',
    mostCalledEmpty: 'No games yet',
    language: 'Language',
  ),
);

// To add a language (e.g. Hokkien with recordings and no voiceTag), add one
// AppLanguage entry here and list its recordings folder in pubspec.yaml.
const List<AppLanguage> appLanguages = <AppLanguage>[
  indonesian,
  english,
];

AppLanguage languageFor(String? code) {
  for (final AppLanguage lang in appLanguages) {
    if (lang.code == code) {
      return lang;
    }
  }
  return indonesian;
}
