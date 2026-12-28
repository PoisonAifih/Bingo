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
    required this.history,
    required this.mostCalled,
    required this.mostCalledEmpty,
    required this.language,
    required this.updateReady,
    required this.updateAvailable,
    required this.updateFailed,
    required this.install,
    required this.download,
    required this.retry,
    required this.later,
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
  final String history;
  final String mostCalled;
  final String mostCalledEmpty;
  final String language;
  final String updateReady;
  final String updateAvailable;
  final String updateFailed;
  final String install;
  final String download;
  final String retry;
  final String later;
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

// No voiceTag on purpose: the recordings call 44 as "empat empat", while a
// phone's voice would say "empat puluh empat".
const AppLanguage indonesian = AppLanguage(
  code: 'id',
  name: 'Bahasa Indonesia',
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
    history: 'Riwayat',
    mostCalled: 'Paling sering keluar',
    mostCalledEmpty: 'Belum ada riwayat',
    language: 'Bahasa',
    updateReady: 'Versi baru sudah siap',
    updateAvailable: 'Ada versi baru',
    updateFailed: 'Pembaruan gagal',
    install: 'Pasang',
    download: 'Unduh',
    retry: 'Coba lagi',
    later: 'Nanti',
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
    history: 'History',
    mostCalled: 'Most called',
    mostCalledEmpty: 'No games yet',
    language: 'Language',
    updateReady: 'New version is ready',
    updateAvailable: 'New version available',
    updateFailed: 'Update failed',
    install: 'Install',
    download: 'Download',
    retry: 'Try again',
    later: 'Later',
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
