import 'package:material_ui/material_ui.dart';

import '../../../domain/models/language_mode.dart';
import '../theme/echo_windows_theme.dart';
import 'echo_pill_button.dart';

/// Conversational teleprompter scripts adapted from `PASSAGES` in
/// `e:\app-echo\UI reference\extension\src\pages\setup\SetupApp.tsx`.
const Map<LanguageMode, List<String>> kEchoTeleprompterPassages = {
  LanguageMode.enIn: [
    "Hey, it's me calling from three hours ahead. Quick question... did you actually finish what we planned, or did one more video win again? Tell me honestly how this helps our work. Otherwise, take a breath, close it, and let's keep moving!",
    "Whoa, hold on a second. You promised yourself you'd wrap this up before checking anything else, remember? So tell me right now, what are we actually doing here? If it matters, prove it. If not, shut the tab and get back on track.",
    "Alright, be honest with me for ten seconds. Is this page helping you ship today, or are you just stalling because the hard part feels annoying? I already know the answer... close the detour, take one deep breath, and finish strong.",
  ],
  LanguageMode.hiIn: [
    "अरे, मैं तीन घंटे बाद से बोल रहा हूँ। एक सीधा सवाल... क्या वो काम सच में पूरा हुआ, या फिर बस एक वीडियो जीत गया? सच बताओ, यह टैब कैसे मदद कर रहा है? वरना एक गहरी साँस लो, इसे बंद करो, और आगे बढ़ो!",
    "रुको ज़रा, एक सेकंड के लिए सोचो। तुमने खुद से वादा किया था कि पहले काम खत्म करोगे, याद है? तो अब साफ बताओ, यहाँ क्या चल रहा है? अगर ज़रूरी है, तो समझाओ। वरना टैब बंद करो और काम पर वापस आओ।",
    "ठीक है, दस सेकंड के लिए बिल्कुल सच बोलो। क्या यह पेज तुम्हारे काम में मदद कर रहा है, या फिर मुश्किल हिस्से से बचने का बस एक बहाना है? जवाब मुझे पता है... इसे बंद करो और ध्यान से पूरा करो।",
  ],
  LanguageMode.hinglish: [
    "अरे यार, मैं तुम्हारा future self हूँ, three hours आगे से। Quick check... क्या वो task सच में finish हुआ, या फिर एक और video जीत गया? Honestly बताओ, ये tab कैसे help कर रहा है, वरना close करो और focus पे वापस आओ!",
    "रुको एक second, खुद से किया promise याद है? पहले main work खत्म करना था, फिर scrolling करनी थी। तो बताओ, अभी यहाँ actually क्या चल रहा है? Solid reason है तो explain करो, वरना tab बंद करो!",
    "ठीक है, दस second के लिए बिल्कुल honest हो जाओ। क्या ये page तुम्हारा goal पूरा करने में help कर रहा है, या बस hard part से बचने का एक smooth excuse है? Answer मुझे पता है... deep breath लो और finish strong!",
  ],
  LanguageMode.bnIn: [
    "এই, আমি তিন ঘণ্টা পর থেকে বলছি। একটা সোজা প্রশ্ন... যে কাজটা করার কথা ছিল, সেটা কি সত্যিই শেষ হয়েছে, নাকি আরও একটা ভিডিও জিতে গেল? সত্যি বলো, এই ট্যাবটা কীভাবে সাহায্য করছে? নাহলে একটা লম্বা শ্বাস নাও, বন্ধ করো, আর কাজে ফিরে যাও!",
    "দাঁড়াও, এক সেকেন্ড ভাবো। তুমি নিজেই প্রতিজ্ঞা করেছিলে যে আগে কাজটা শেষ করবে, মনে আছে? তাহলে এখন পরিষ্কার করে বলো, এখানে কী চলছে? জরুরি হলে বোঝাও, নাহলে ট্যাবটা বন্ধ করে মন দাও।",
  ],
  LanguageMode.guIn: [
    "અરે, હું ત્રણ કલાક પછીથી બોલું છું. એક સીધો સવાલ... જે કામ કરવાનું નક્કી કર્યું હતું, એ ખરેખર પૂરું થયું, કે પછી ફરી એક વિડિયો જીતી ગયો? સાચું કહે, આ ટેબ કેવી રીતે મદદ કરે છે? નહીં તો ઊંડો શ્વાસ લે, બંધ કર, અને આગળ વધ!",
    "ઊભો રહે, એક સેકન્ડ વિચાર. તેં પોતાને વચન આપ્યું હતું કે પહેલા કામ પૂરું કરીશ, યાદ છે? તો હવે સ્પષ્ટ કહે, અહીં શું ચાલી રહ્યું છે? જરૂરી હોય તો સમજાવ, નહીં તો ટેબ બંધ કરીને કામ પર પાછો ફર.",
  ],
  LanguageMode.knIn: [
    "ಹೇಯ್, ನಾನು ಮೂರು ಗಂಟೆ ಮುಂದಿನಿಂದ ಮಾತಾಡ್ತಿದೀನಿ. ಒಂದು ನೇರ ಪ್ರಶ್ನೆ... ನೀನು ಅಂದುಕೊಂಡ ಕೆಲಸ ನಿಜವಾಗ್ಲೂ ಮುಗಿದಿದೆಯಾ, ಅಥವಾ ಮತ್ತೆ ಒಂದು ವಿಡಿಯೋ ಗೆಲ್ತಾ? ನಿಜ ಹೇಳು, ಈ ಟ್ಯಾಬ್ ಹೇಗೆ ಸಹಾಯ ಮಾಡ್ತಿದೆ? ಇಲ್ಲ ಅಂದ್ರೆ ದೀರ್ಘ ಉಸಿರು ತಗೋ, ಮುಚ್ಚು, ಮತ್ತು ಮುಂದೆ ಸಾಗು!",
    "ಇರು, ಒಂದು ಸೆಕೆಂಡ್ ಯೋಚಿಸು. ಮೊದಲು ಕೆಲಸ ಮುಗಿಸ್ತೀನಿ ಅಂತ ನೀನೇ ಮಾತು ಕೊಟ್ಟಿದ್ದೆ, ನೆನಪಿದೆಯಾ? ಈಗ ಸ್ಪಷ್ಟವಾಗಿ ಹೇಳು, ಇಲ್ಲಿ ಏನು ನಡೀತಿದೆ? ಅಗತ್ಯವಿದ್ದರೆ ವಿವರಿಸು, ಇಲ್ಲದಿದ್ದರೆ ಟ್ಯಾಬ್ ಮುಚ್ಚಿ ಕೆಲಸಕ್ಕೆ ವಾಪಸ್ ಬಾ.",
  ],
  LanguageMode.mlIn: [
    "ഹേയ്, ഞാൻ മൂന്ന് മണിക്കൂർ മുന്നിൽ നിന്ന് സംസാരിക്കുകയാണ്. ഒരു നേരെയുള്ള ചോദ്യം... ചെയ്യാമെന്ന് ഉറപ്പിച്ച ജോലി ശരിക്കും കഴിഞ്ഞോ, അതോ വീണ്ടും ഒരു വീഡിയോ ജയിച്ചോ? സത്യം പറയൂ, ഈ ടാബ് എങ്ങനെയാണ് സഹായിക്കുന്നത്? അല്ലെങ്കിൽ ദീർഘമായി ശ്വാസമെടുത്ത് ഇത് അടച്ച് മുന്നോട്ട് പോകൂ!",
    "നിൽക്കൂ, ഒരു സെಕೆൻഡ് ചിന്തിക്കൂ. ആദ്യം ജോലി തീർക്കാമെന്ന് നീ തന്നെയല്ലേ വാക്ക് തന്നത്, ഓർമ്മയുണ്ടോ? ഇപ്പോൾ വ്യക്തമായി പറയൂ, ഇവിടെ എന്താണ് നടക്കുന്നത്? ആവശ്യമുണ്ടെങ്കിൽ വിശദീകരിക്കൂ, ഇല്ലെങ്കിൽ ടാബ് അടച്ച് ജോലിയിലേക്ക് തിരിച്ചു വരൂ.",
  ],
  LanguageMode.mrIn: [
    "अरे, मी तीन तासांनंतर बोलतोय. एक थेट प्रश्न... ठरवलेलं काम खरंच पूर्ण झालं का, की पुन्हा एक व्हिडिओ जिंकला? खरं सांग, हा टॅब कशी मदत करतोय? नाहीतर एक दीर्घ श्वास घे, बंद कर, आणि पुढे चल!",
    "थांब, एक सेकंद विचार कर. तू स्वतःलाच वचन दिलं होतंस की आधी काम पूर्ण करशील, आठवतंय का? मग आता स्पष्ट सांग, इथे नेमकं काय सुरू आहे? गरजेचं असेल तर समजावून सांग, नाहीतर टॅब बंद करून कामावर परत ये.",
  ],
  LanguageMode.odIn: [
    "ଆରେ, ମୁଁ ତିନି ଘଣ୍ଟା ପରେ କହୁଛି। ଗୋଟେ ସିଧା ପ୍ରଶ୍ନ... ଯେଉଁ କାମ କରିବାକୁ ଠିକ୍ କରିଥିଲ, ସେଇଟା ସତରେ ସରିଲା କି, ନା ଆଉ ଗୋଟେ ଭିଡିଓ ଜିତିଗଲା? ସତ କହ, ଏହି ଟ୍ୟାବ୍ କେମିତି ସାହାଯ୍ୟ କରୁଛି? ନହେଲେ ଗଭୀର ନିଶ୍ୱାସ ନିଅ, ବନ୍ଦ କର, ଆଉ ଆଗକୁ ବଢ଼!",
    "ଟିକେ ରୁହ, ଗୋଟେ ସେକେଣ୍ଡ ଭାବ। ଆଗେ କାମ ସାରିବ ବୋଲି ତୁମେ ନିଜକୁ କଥା ଦେଇଥିଲ, ମନେ ଅଛି? ଏବେ ସଫା ସଫା କହ, ଏଠି କ'ଣ ଚାଲିଛି? ଜରୁରୀ ହେଲେ ବୁଝାଅ, ନହେଲେ ଟ୍ୟାବ୍ ବନ୍ଦ କରି କାମକୁ ଫେରିଆସ।",
  ],
  LanguageMode.paIn: [
    "ਓਏ, ਮੈਂ ਤਿੰਨ ਘੰਟੇ ਅੱਗੇ ਤੋਂ ਬੋਲ ਰਿਹਾ ਹਾਂ। ਇੱਕ ਸਿੱਧਾ ਸਵਾਲ... ਜਿਹੜਾ ਕੰਮ ਕਰਨ ਦਾ ਫੈਸਲਾ ਕੀਤਾ ਸੀ, ਉਹ ਸੱਚੀਂ ਪੂਰਾ ਹੋਇਆ, ਜਾਂ ਫੇਰ ਇੱਕ ਹੋਰ ਵੀਡੀਓ ਜਿੱਤ ਗਈ? ਸੱਚ ਦੱਸ, ਇਹ ਟੈਬ ਕਿਵੇਂ ਮਦਦ ਕਰ ਰਿਹਾ ਹੈ? ਨਹੀਂ ਤਾਂ ਡੂੰਘਾ ਸਾਹ ਲੈ, ਬੰਦ ਕਰ, ਤੇ ਅੱਗੇ ਵਧ!",
    "ਰੁਕ, ਇੱਕ ਸੈਕੰਡ ਸੋਚ। ਤੂੰ ਆਪਣੇ ਆਪ ਨਾਲ ਵਾਅਦਾ ਕੀਤਾ ਸੀ ਕਿ ਪਹਿਲਾਂ ਕੰਮ ਮੁਕਾਏਂਗਾ, ਯਾਦ ਹੈ? ਹੁਣ ਸਾਫ਼ ਦੱਸ, ਇੱਥੇ ਕੀ ਚੱਲ ਰਿਹਾ ਹੈ? ਜ਼ਰੂਰੀ ਹੈ ਤਾਂ ਸਮਝਾ, ਨਹੀਂ ਤਾਂ ਟੈਬ ਬੰਦ ਕਰਕੇ ਕੰਮ 'ਤੇ ਵਾਪਸ ਆ।",
  ],
  LanguageMode.taIn: [
    "ஹேய், நான் மூணு மணி நேரம் கழிச்சு பேசுறேன். ஒரு நேரடியான கேள்வி... நீ திட்டமிட்ட வேலை நிஜமாவே முடிஞ்சுதா, இல்ல மறுபடியும் ஒரு வீடியோ ஜெயிச்சுடுச்சா? உண்மையா சொல்லு, இந்த டேப் எப்படி உதவுது? இல்லனா ஆழமா மூச்சு எடுத்து, இதை மூடிட்டு, முன்னேறிப் போ!",
    "இரு, ஒரு செகண்ட் யோசி. முதல்ல வேலையை முடிக்கிறேன்னு நீயே வாக்கு கொடுத்தியே, ஞாபகம் இருக்கா? இப்ப தெளிவா சொல்லு, இங்க என்ன நடக்குது? அவசியம்னா விளக்கு, இல்லனா டேபை மூடிட்டு வேலைக்கு திரும்பி வா.",
  ],
  LanguageMode.teIn: [
    "హేయ్, నేను మూడు గంటల ముందు నుంచి మాట్లాడుతున్నా. ఒక సూటి ప్రశ్న... నువ్వు అనుకున్న పని నిజంగా అయిపోయిందా, లేక మళ్ళీ ఇంకో వీడియో గెలిచిందా? నిజం చెప్పు, ఈ ట్యాబ్ ఎలా సహాయపడుతోంది? లేదంటే లోతుగా ఊపిరి తీసుకుని, మూసేసి, ముందుకు సాగు!",
    "ఆగు, ఒక సెకండ్ ఆలోచించు. ముందు పని పూర్తి చేస్తానని నీకు నువ్వే మాట ఇచ్చుకున్నావు, గుర్తుందా? ఇప్పుడు స్పష్టంగా చెప్పు, ఇక్కడ ఏం జరుగుతోంది? అవసరమైతే వివరించు, లేదంటే ట్యాబ్ మూసేసి పనిలోకి తిరిగి రా.",
  ],
};

List<String> echoPassageWords(LanguageMode language, int passageIndex) {
  final list =
      kEchoTeleprompterPassages[language] ??
      kEchoTeleprompterPassages[LanguageMode.enIn]!;
  final text = list[passageIndex % list.length];
  return text.split(RegExp(r'\s+')).where((w) => w.isNotEmpty).toList();
}

/// Editorial word-follower teleprompter adapted from `.set2-passage-wrap` and
/// `.word-token` in `SetupApp.tsx`.
class EchoWordFollower extends StatelessWidget {
  const EchoWordFollower({
    super.key,
    required this.words,
    required this.wordIndex,
    required this.isRecording,
    required this.hasSample,
    required this.onShuffle,
    this.isSpeaking = false,
    this.micLevel = 0.0,
    this.speechVerificationActive = false,
    this.lastHeardText = '',
  });

  final List<String> words;
  final int wordIndex;
  final bool isRecording;
  final bool hasSample;
  final VoidCallback onShuffle;
  final bool isSpeaking;
  final double micLevel;
  final bool speechVerificationActive;
  final String lastHeardText;

  @override
  Widget build(BuildContext context) {
    final reduce = EchoWindowsMotion.reduceMotion(context);
    final showProgress = isRecording || hasSample;
    final total = words.isEmpty ? 1 : words.length;
    final progress = (wordIndex / total).clamp(0.0, 1.0);
    final pct = (progress * 100).round();

    return Container(
      padding: const EdgeInsets.symmetric(vertical: 22, horizontal: 10),
      decoration: const BoxDecoration(
        border: Border.symmetric(
          horizontal: BorderSide(color: Color(0x24E2F2FF)),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            alignment: WrapAlignment.center,
            spacing: 4,
            runSpacing: 8,
            children: [
              for (var i = 0; i < words.length; i++)
                _WordTokenPill(
                  word: words[i],
                  state: !showProgress
                      ? _WordState.neutral
                      : (i < wordIndex
                            ? _WordState.read
                            : (i == wordIndex && isRecording
                                  ? _WordState.current
                                  : _WordState.unread)),
                  reduceMotion: reduce,
                ),
            ],
          ),
          if (showProgress) ...[
            const SizedBox(height: 16),
            if (isRecording) ...[
              Row(
                children: [
                  Container(
                    width: 6,
                    height: 6,
                    decoration: BoxDecoration(
                      color: isSpeaking
                          ? EchoWindowsColors.accent
                          : EchoWindowsColors.ink40,
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 7),
                  Text(
                    speechVerificationActive
                        ? (isSpeaking
                              ? 'Verifying words as you speak'
                              : 'Listening to verify next word…')
                        : (isSpeaking
                              ? 'Following voice activity'
                              : 'Waiting for your voice…'),
                    style: EchoWindowsTypography.uiLabel(
                      size: 11.5,
                      color: isSpeaking
                          ? EchoWindowsColors.accentText
                          : EchoWindowsColors.stone,
                    ),
                  ),
                  const Spacer(),
                  // Mini live mic input meter so muted/quiet mics are obvious.
                  SizedBox(
                    width: 56,
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(999),
                      child: LinearProgressIndicator(
                        value: micLevel.clamp(0.0, 1.0),
                        minHeight: 4,
                        backgroundColor: const Color(0x24E2F2FF),
                        color: isSpeaking
                            ? EchoWindowsColors.accent
                            : EchoWindowsColors.ink40,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
            ],
            Row(
              children: [
                Expanded(
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(999),
                    child: LinearProgressIndicator(
                      value: progress,
                      minHeight: 3.5,
                      backgroundColor: const Color(0x29E2F2FF),
                      color: EchoWindowsColors.accent,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                SizedBox(
                  width: 38,
                  child: Text(
                    '$pct%',
                    textAlign: TextAlign.right,
                    style: EchoWindowsTypography.uiLabel(
                      size: 11.5,
                      color: EchoWindowsColors.stone,
                    ).copyWith(
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ),
              ],
            ),
          ],
          if (isRecording && lastHeardText.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(
              'Heard: “$lastHeardText”',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: EchoWindowsTypography.uiLabel(
                size: 11.5,
                color: EchoWindowsColors.ink60,
              ),
            ),
          ],
          if (!isRecording) ...[
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: Text(
                    speechVerificationActive
                        ? 'Each word advances only after it is verified from your speech.'
                        : 'English uses live Windows word verification; other languages fall back to voice activity if no Windows speech pack is installed.',
                    style: EchoWindowsTypography.uiLabel(
                      size: 11.5,
                      color: const Color(0x9EE2F2FF),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                EchoPillButton(
                  label: 'Shuffle script',
                  icon: Icons.shuffle_rounded,
                  variant: EchoButtonVariant.ghost,
                  compact: true,
                  onPressed: onShuffle,
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

enum _WordState { neutral, read, current, unread }

class _WordTokenPill extends StatelessWidget {
  const _WordTokenPill({
    required this.word,
    required this.state,
    required this.reduceMotion,
  });

  final String word;
  final _WordState state;
  final bool reduceMotion;

  @override
  Widget build(BuildContext context) {
    final (bg, fg, weight, scale) = switch (state) {
      _WordState.read => (
        Colors.transparent,
        EchoWindowsColors.aquaText,
        FontWeight.w400,
        1.0,
      ),
      _WordState.current => (
        EchoWindowsColors.accent,
        EchoWindowsColors.accentInk,
        FontWeight.w600,
        1.04,
      ),
      _WordState.unread => (
        Colors.transparent,
        const Color(0x9EEBF6FF),
        FontWeight.w400,
        1.0,
      ),
      _WordState.neutral => (
        Colors.transparent,
        EchoWindowsColors.ink95,
        FontWeight.w400,
        1.0,
      ),
    };

    return AnimatedScale(
      scale: reduceMotion ? 1.0 : scale,
      duration: reduceMotion
          ? Duration.zero
          : const Duration(milliseconds: 220),
      curve: EchoWindowsMotion.easeSpring,
      child: AnimatedContainer(
        duration: reduceMotion
            ? Duration.zero
            : const Duration(milliseconds: 140),
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(999),
        ),
        child: Text(
          word,
          style: EchoWindowsTypography.editorialQuote(
            size: 19.5,
            color: fg,
          ).copyWith(fontWeight: weight, height: 1.45),
        ),
      ),
    );
  }
}
