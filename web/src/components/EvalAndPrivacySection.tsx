import { DECISION_THRESHOLDS, GUARDRAILS } from "../data/echoData";
import { ShieldIcon } from "./Icons";

export function EvalAndPrivacySection() {
  return (
    <section id="privacy" data-slide="" className="section">
      <div
        className="slide-glow slide-glow--aqua"
        data-parallax-bg="56"
        style={{ bottom: "14%", right: "-10%" }}
        aria-hidden="true"
      />
      <div className="container slide-content">
        <div className="section-header">
          <p className="section-kicker" data-slide-head="">Privacy &amp; Safety</p>
          <h2 className="section-title" data-slide-head="">Private by default. Fail-open always.</h2>
        </div>

        <div className="guardrail-grid">
          {GUARDRAILS.map((item) => (
            <article key={item.title} className="card guardrail-item" data-slide-item="">
              <ShieldIcon size={17} />
              <div>
                <h3 className="guardrail-title">{item.title}</h3>
                <p className="guardrail-desc">{item.desc}</p>
              </div>
            </article>
          ))}
        </div>

        <div className="card eval-strip" data-slide-item="">
          <span>
            Eval suite: <strong>42 tab cases</strong> · <strong>30 excuse cases</strong>
          </span>
          {DECISION_THRESHOLDS.map((t) => (
            <span key={t.key} className="mono" style={{ fontSize: 12.5 }}>
              {t.key}: <strong>{t.value.toFixed(2)}</strong>
            </span>
          ))}
        </div>
      </div>
    </section>
  );
}
