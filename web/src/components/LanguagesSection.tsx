import { useState } from "react";
import { LANGUAGE_DETAILS, TELEPROMPTER_PASSAGES, type LanguageCode } from "../data/echoData";

export function LanguagesSection() {
  const [selectedLang, setSelectedLang] = useState<LanguageCode>("hinglish");
  const detail = LANGUAGE_DETAILS.find((l) => l.code === selectedLang) ?? LANGUAGE_DETAILS[2]!;

  return (
    <section id="languages" data-slide="" className="section">
      <div
        className="slide-glow slide-glow--aqua"
        data-parallax-bg="-62"
        style={{ top: "18%", right: "-8%" }}
        aria-hidden="true"
      />
      <div className="container slide-content">
        <div className="section-header">
          <p className="section-kicker" data-slide-head="">Indian Languages</p>
          <h2 className="section-title" data-slide-head="">11 Indian languages + Hinglish.</h2>
          <p className="section-sub" data-slide-head="">
            Powered by Sarvam AI across speech, synthesis, and replies so you can defend yourself in the language you think in.
          </p>
        </div>

        <div data-parallax-fg="-16">
          <div className="card-deep lang-sample-card" data-slide-item="">
          <div className="text-tab-row" role="group" aria-label="Select spoken language">
            {LANGUAGE_DETAILS.map((lang) => (
              <button
                key={lang.code}
                type="button"
                className="text-tab"
                aria-pressed={selectedLang === lang.code}
                onClick={() => setSelectedLang(lang.code)}
              >
                {lang.label}
              </button>
            ))}
          </div>

          <p className={`lang-quote${selectedLang !== "en-IN" ? " indic" : ""}`}>
            “{TELEPROMPTER_PASSAGES[selectedLang]}”
          </p>

          <p style={{ margin: 0, fontSize: 13.5, color: "var(--ink-60)" }}>{detail.note}</p>
        </div>
        </div>
      </div>
    </section>
  );
}
