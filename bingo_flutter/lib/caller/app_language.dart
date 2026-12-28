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
    this.spell,
    required this.text,
  });

  final String code;
  final String name;
  final String? voiceTag;
  final String? recordingsFolder;

  /// Spells a number out for the voice, when it can't read the digits itself.
  final String Function(int number)? spell;
  final AppText text;
}

const AppText _indonesianText = AppText(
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
);

// No voiceTag on purpose: the recordings call 44 as "empat empat", while a
// phone's voice would say "empat puluh empat".
const AppLanguage indonesian = AppLanguage(
  code: 'id',
  name: 'Bahasa Indonesia',
  recordingsFolder: 'audio/id',
  text: _indonesianText,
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

// Phones have no Hokkien voice, so the Indonesian one reads the spelling.
const AppLanguage hokkian = AppLanguage(
  code: 'nan',
  name: 'Hokkian',
  voiceTag: 'id-ID',
  spell: spellHokkian,
  text: _indonesianText,
);

const List<String> _hokkianDigits = <String>[
  'it', 'ji', 'sa', 'si', 'go', 'lak', 'cit', 'pek', 'kau', //
];

/// Spells 1 to 99 in full, for example 44 as "si chap si" and 11 as "chap it".
/// Ten is "chap" because the Indonesian voice reads "cap" as "kep".
String spellHokkian(int number) {
  final int tens = number ~/ 10;
  final int ones = number % 10;
  return <String>[
    if (tens > 1) _hokkianDigits[tens - 1],
    if (tens > 0) 'chap',
    if (ones > 0) _hokkianDigits[ones - 1],
  ].join(' ');
}

// To add a language (with recordings, a voiceTag, or both), add one
// AppLanguage entry here and list its recordings folder in pubspec.yaml.
const List<AppLanguage> appLanguages = <AppLanguage>[
  indonesian,
  english,
  hokkian,
];

AppLanguage languageFor(String? code) {
  for (final AppLanguage lang in appLanguages) {
    if (lang.code == code) {
      return lang;
    }
  }
  return indonesian;
}
