import { MANIFESTO_BLOCKER, MANIFESTO_ECHO } from "../data/echoData";
import { CheckIcon, CloseIcon } from "./Icons";

export function ProblemVsEchoSection() {
  return (
    <section id="why-echo" data-slide="" className="section">
      <div
        className="slide-glow slide-glow--sky"
        data-parallax-bg="64"
        style={{ top: "18%", left: "-12%" }}
        aria-hidden="true"
      />
      <div className="container slide-content">
        <div className="section-header">
          <p className="section-kicker" data-slide-head="">Why Echo</p>
          <h2 className="section-title" data-slide-head="">
            Blockers lock doors.{" "}
            <span className="serif" style={{ fontWeight: 400, color: "#cfe9ff" }}>
              Echo asks why you&apos;re there.
            </span>
          </h2>
        </div>

        <div className="compare-grid">
          <article className="card compare-card" data-slide-item="">
            <h3 className="compare-card-title" style={{ color: "var(--ink-60)" }}>
              Traditional blockers
            </h3>
            <ul className="compare-list">
              {MANIFESTO_BLOCKER.map((item) => (
                <li key={item} className="compare-item compare-item--muted">
                  <CloseIcon size={14} className="tone-coral" />
                  <span>{item}</span>
                </li>
              ))}
            </ul>
          </article>

          <article className="card compare-card compare-card--echo" data-slide-item="">
            <h3 className="compare-card-title">Echo</h3>
            <ul className="compare-list">
              {MANIFESTO_ECHO.map((item) => (
                <li key={item} className="compare-item">
                  <CheckIcon size={15} className="tone-aqua" />
                  <span>{item}</span>
                </li>
              ))}
            </ul>
          </article>
        </div>
      </div>
    </section>
  );
}
