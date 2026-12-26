/// Supported spoken language codes matching `server/src/schemas.ts`.
///
/// The initial parity release surfaces [parityModes] (`en-IN`, `hi-IN`,
/// `hinglish`).
enum LanguageMode {
  enIn('en-IN', 'English (India)'),
  hiIn('hi-IN', 'Hindi'),
  hinglish('hinglish', 'Hinglish'),
  bnIn('bn-IN', 'Bengali'),
  guIn('gu-IN', 'Gujarati'),
  knIn('kn-IN', 'Kannada'),
  mlIn('ml-IN', 'Malayalam'),
  mrIn('mr-IN', 'Marathi'),
  odIn('od-IN', 'Odia'),
  paIn('pa-IN', 'Punjabi'),
  taIn('ta-IN', 'Tamil'),
  teIn('te-IN', 'Telugu');

  const LanguageMode(this.apiCode, this.displayName);

  final String apiCode;
  final String displayName;

  /// Language code expected by upstream Sarvam APIs (`hinglish` maps to `hi-IN`).
  String get effectiveSarvamCode =>
      this == LanguageMode.hinglish ? 'hi-IN' : apiCode;

  static const List<LanguageMode> parityModes = [enIn, hiIn, hinglish];

  static LanguageMode fromApiCode(String? code) {
    for (final mode in values) {
      if (mode.apiCode == code) return mode;
    }
    return LanguageMode.enIn;
  }
}
