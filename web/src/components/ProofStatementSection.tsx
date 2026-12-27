import { EVAL_HIGHLIGHTS } from "../data/echoData";

function LaurelGlyph({ flip }: { flip?: boolean }) {
  return (
    <svg
      width="22"
      height="38"
      viewBox="0 0 22 38"
      fill="none"
      aria-hidden="true"
      style={flip ? { transform: "scaleX(-1)" } : undefined}
    >
      <path
        d="M17 34C10 29 6 20 8 8"
        stroke="currentColor"
        strokeWidth="1.4"
        strokeLinecap="round"
        opacity="0.55"
      />
      <ellipse cx="9" cy="28" rx="3.2" ry="1.6" transform="rotate(-35 9 28)" fill="currentColor" opacity="0.48" />
      <ellipse cx="7" cy="22" rx="3.2" ry="1.6" transform="rotate(-20 7 22)" fill="currentColor" opacity="0.48" />
      <ellipse cx="7.2" cy="15.5" rx="3.1" ry="1.5" transform="rotate(-8 7.2 15.5)" fill="currentColor" opacity="0.48" />
      <ellipse cx="9.2" cy="9.5" rx="2.9" ry="1.4" transform="rotate(14 9.2 9.5)" fill="currentColor" opacity="0.48" />
    </svg>
  );
}

export function ProofStatementSection() {
  return (
    <section className="container statement-section reveal-on-scroll" aria-labelledby="statement-heading">
      <div className="laurel-pair" aria-label="Live Sarvam API evaluation highlights">
        <div className="laurel-item">
          <LaurelGlyph />
          <div className="laurel-text">
            <span className="laurel-score">{EVAL_HIGHLIGHTS.tabs.score}</span>
            <span className="laurel-label">Tab classification · 83 ms</span>
          </div>
          <LaurelGlyph flip />
        </div>

        <div className="laurel-item">
          <LaurelGlyph />
          <div className="laurel-text">
            <span className="laurel-score">2/2 · 4/4</span>
            <span className="laurel-label">Repeats &amp; round-2 checks</span>
          </div>
          <LaurelGlyph flip />
        </div>
      </div>

      <h2 id="statement-heading" className="display-lg statement-headline">
        Blockers lock doors.
        <br />
        Echo asks why you&apos;re there.
      </h2>

      <p className="lead-copy" style={{ maxWidth: 620 }}>
        A React tutorial and a gaming montage share the same domain. Echo reads intent, hears your reason, and only closes weak detours.
      </p>
    </section>
  );
}
