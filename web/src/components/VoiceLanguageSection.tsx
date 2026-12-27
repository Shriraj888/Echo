import { useEffect, useMemo, useState, type CSSProperties } from "react";
import {
  BULBUL_VOICES,
  FALLBACK_LINES,
  LANGUAGE_DETAILS,
  TELEPROMPTER_PASSAGES,
  type LanguageCode,
} from "../data/echoData";
import { PauseIcon, PlayIcon, RefreshIcon } from "./Icons";

export function VoiceLanguageSection() {
  const [mode, setMode] = useState<"languages" | "clone" | "bulbul">("languages");
  const [lang, setLang] = useState<LanguageCode>("hinglish");
  const [wordIdx, setWordIdx] = useState(0);
  const [playing, setPlaying] = useState(false);
  const [selectedVoiceId, setSelectedVoiceId] = useState("shubh");

  const words = useMemo(() => TELEPROMPTER_PASSAGES[lang].split(/\s+/), [lang]);
  const selectedVoice = BULBUL_VOICES.find((v) => v.id === selectedVoiceId) ?? BULBUL_VOICES[0]!;

  useEffect(() => {
    setWordIdx(0);
    setPlaying(false);
  }, [lang, mode]);

  useEffect(() => {
    if (!playing || mode !== "clone") return;
    if (window.matchMedia("(prefers-reduced-motion: reduce)").matches) {
      setWordIdx(words.length - 1);
      setPlaying(false);
      return;
    }
    const id = window.setInterval(() => {
      setWordIdx((prev) => {
        if (prev >= words.length - 1) {
          setPlaying(false);
          return prev;
        }
        return prev + 1;
      });
    }, 210);
    return () => window.clearInterval(id);
  }, [playing, mode, words.length]);

  const progressPct = words.length > 0 ? Math.round(((wordIdx + 1) / words.length) * 100) : 0;
  const segIndex = mode === "languages" ? 0 : mode === "clone" ? 1 : 2;

  return (
    <section id="voices" className="container reveal-on-scroll" aria-labelledby="voices-heading">
      <div className="section-header-center">
        <h2 id="voices-heading" className="display-lg">
          Talks like you do.
        </h2>
        <p className="lead-copy">
          10 Indian languages, Indian English, and Hinglish — in your cloned voice or 8 Bulbul v3 defaults.
        </p>
      </div>

      <div className="playground-switch">
        <div
          className="segmented"
          role="tablist"
          aria-label="Voice and language mode"
          style={{ "--seg-count": 3, "--seg-index": segIndex } as CSSProperties}
        >
          <span className="segmented-thumb" aria-hidden="true" />
          <button type="button" role="tab" aria-selected={mode === "languages"} className="seg-tab" onClick={() => setMode("languages")}>
            12 modes
          </button>
          <button type="button" role="tab" aria-selected={mode === "clone"} className="seg-tab" onClick={() => setMode("clone")}>
            Voice cloning
          </button>
          <button type="button" role="tab" aria-selected={mode === "bulbul"} className="seg-tab" onClick={() => setMode("bulbul")}>
            Bulbul v3 (8)
          </button>
        </div>
      </div>

      <div className="bento-card studio-card">
        {mode !== "bulbul" && (
          <div className="lang-row" role="group" aria-label="Select spoken language mode">
            {LANGUAGE_DETAILS.map((item) => (
              <button
                key={item.code}
                type="button"
                className="text-tab"
                aria-pressed={lang === item.code}
                onClick={() => setLang(item.code)}
              >
                {item.label}
              </button>
            ))}
          </div>
        )}

        {mode === "languages" && (
          <div className="teleprompter-box indic" style={{ display: "flex", flexDirection: "column", gap: 10 }}>
            <span className="caption-meta mono">{lang}</span>
            <span>“{FALLBACK_LINES[lang]}”</span>
          </div>
        )}

        {mode === "clone" && (
          <>
            <div className={`teleprompter-box${lang !== "en-IN" ? " indic" : ""}`} aria-live="off">
              {words.map((word, idx) => {
                let cls = "word-token";
                if (playing || wordIdx > 0) {
                  cls = idx < wordIdx ? "word-token word-read" : idx === wordIdx ? "word-token word-current" : "word-token word-unread";
                }
                return (
                  <span key={`${lang}-${idx}`} className={cls}>
                    {word}
                  </span>
                );
              })}
            </div>
            <div className="progress-track">
              <div className="progress-fill" style={{ width: `${progressPct}%` }} />
            </div>
            <div style={{ display: "flex", flexWrap: "wrap", alignItems: "center", justifyContent: "space-between", gap: 12 }}>
              <span className="caption-meta">
                Mono 16-bit 24 kHz WAV · Consent required · One-click deletion
              </span>
              <div style={{ display: "flex", gap: 8 }}>
                <button
                  type="button"
                  className="pill-btn pill-btn--primary pill-btn--sm"
                  onClick={() => {
                    if (wordIdx >= words.length - 1) setWordIdx(0);
                    setPlaying((p) => !p);
                  }}
                >
                  {playing ? <PauseIcon size={12} /> : <PlayIcon size={12} />}
                  {playing ? "Pause" : "Preview"}
                </button>
                <button
                  type="button"
                  className="pill-btn pill-btn--ghost pill-btn--sm"
                  aria-label="Reset teleprompter"
                  onClick={() => {
                    setPlaying(false);
                    setWordIdx(0);
                  }}
                >
                  <RefreshIcon size={13} />
                </button>
              </div>
            </div>
          </>
        )}

        {mode === "bulbul" && (
          <>
            <div className="voice-grid" role="radiogroup" aria-label="Sarvam Bulbul v3 default voices">
              {BULBUL_VOICES.map((voice) => (
                <button
                  key={voice.id}
                  type="button"
                  role="radio"
                  aria-checked={selectedVoiceId === voice.id}
                  className="voice-card"
                  onClick={() => setSelectedVoiceId(voice.id)}
                >
                  <span className="voice-card-name">{voice.name}</span>
                  <span className="voice-card-meta">
                    {voice.gender} · {voice.tone}
                  </span>
                </button>
              ))}
            </div>
            <p style={{ margin: 0, textAlign: "center", fontSize: 17, color: "var(--ink)" }}>
              “{selectedVoice.sampleLine}”
            </p>
          </>
        )}
      </div>
    </section>
  );
}
