import { useEffect, useMemo, useState, type CSSProperties } from "react";
import { BULBUL_VOICES, LANGUAGE_DETAILS, TELEPROMPTER_PASSAGES, type LanguageCode } from "../data/echoData";
import { PauseIcon, PlayIcon, RefreshIcon } from "./Icons";

export function VoiceStudioSection() {
  const [mode, setMode] = useState<"clone" | "bulbul">("clone");
  const [passageLang, setPassageLang] = useState<LanguageCode>("en-IN");
  const [wordIdx, setWordIdx] = useState(0);
  const [playing, setPlaying] = useState(false);
  const [selectedVoiceId, setSelectedVoiceId] = useState("shubh");

  const words = useMemo(() => TELEPROMPTER_PASSAGES[passageLang].split(/\s+/), [passageLang]);
  const selectedVoice = BULBUL_VOICES.find((v) => v.id === selectedVoiceId) ?? BULBUL_VOICES[0]!;

  useEffect(() => {
    setWordIdx(0);
    setPlaying(false);
  }, [passageLang, mode]);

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
    }, 220);
    return () => window.clearInterval(id);
  }, [playing, mode, words.length]);

  const progressPct = words.length > 0 ? Math.round(((wordIdx + 1) / words.length) * 100) : 0;

  return (
    <section id="voices" data-slide="" className="section">
      <div
        className="slide-glow slide-glow--sky"
        data-parallax-bg="60"
        style={{ top: "16%", left: "-10%" }}
        aria-hidden="true"
      />
      <div className="container slide-content">
        <div className="section-header">
          <p className="section-kicker" data-slide-head="">Voice Studio</p>
          <h2 className="section-title" data-slide-head="">Your voice, or eight defaults.</h2>
          <p className="section-sub" data-slide-head="">
            Clone yourself from one consented reading — or skip the mic and choose a Bulbul v3 voice.
          </p>
        </div>

        <div className="sim-mode-switch" data-slide-item="">
          <div
            className="segmented"
            role="tablist"
            aria-label="Voice mode"
            style={{ "--seg-count": 2, "--seg-index": mode === "clone" ? 0 : 1 } as CSSProperties}
          >
            <span className="segmented-thumb" aria-hidden="true" />
            <button
              type="button"
              role="tab"
              aria-selected={mode === "clone"}
              className="pill-tab"
              onClick={() => setMode("clone")}
            >
              Voice Cloning
            </button>
            <button
              type="button"
              role="tab"
              aria-selected={mode === "bulbul"}
              className="pill-tab"
              onClick={() => setMode("bulbul")}
            >
              Bulbul v3 (8)
            </button>
          </div>
        </div>

        {mode === "clone" ? (
          <div className="card-deep voice-studio-card" data-slide-item="">
            <div className="voice-controls-row">
              <div className="text-tab-row" role="group" aria-label="Teleprompter language">
                {LANGUAGE_DETAILS.map((lang) => (
                  <button
                    key={lang.code}
                    type="button"
                    className="text-tab"
                    aria-pressed={passageLang === lang.code}
                    onClick={() => setPassageLang(lang.code)}
                  >
                    {lang.label}
                  </button>
                ))}
              </div>

              <div style={{ display: "flex", gap: 8 }}>
                <button
                  type="button"
                  className="btn btn-primary btn-pill btn-sm"
                  onClick={() => {
                    if (wordIdx >= words.length - 1) setWordIdx(0);
                    setPlaying((p) => !p);
                  }}
                >
                  {playing ? (
                    <>
                      <PauseIcon size={12} /> Pause
                    </>
                  ) : (
                    <>
                      <PlayIcon size={12} /> Preview
                    </>
                  )}
                </button>
                <button
                  type="button"
                  className="btn btn-ghost-wash btn-pill btn-sm"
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

            <div className={`teleprompter-box${passageLang !== "en-IN" ? " indic" : ""}`} aria-live="off">
              {words.map((word, idx) => {
                let cls = "word-token word-unread";
                if (playing || wordIdx > 0) {
                  if (idx < wordIdx) cls = "word-token word-read";
                  else if (idx === wordIdx) cls = "word-token word-current";
                } else {
                  cls = "word-token";
                }
                return (
                  <span key={`${passageLang}-${idx}`} className={cls}>
                    {word}
                  </span>
                );
              })}
            </div>

            <div className="progress-track">
              <div className="progress-fill" style={{ width: `${progressPct}%` }} />
            </div>

            <p className="voice-spec-line">
              Mono 16-bit 24 kHz WAV · Consent required · One-click deletion
            </p>
          </div>
        ) : (
          <div className="card-deep voice-studio-card" data-slide-item="">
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

            <p className="serif" style={{ margin: 0, textAlign: "center", fontSize: 18, color: "var(--ink)" }}>
              “{selectedVoice.sampleLine}”
            </p>
            <p className="voice-spec-line">
              Live audio previews run via the local Echo backend.
            </p>
          </div>
        )}
      </div>
    </section>
  );
}
