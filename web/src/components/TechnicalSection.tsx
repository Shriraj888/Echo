import { useLayoutEffect, useRef, useState } from "react";
import gsap from "gsap";
import { ScrollTrigger } from "gsap/ScrollTrigger";
import {
  API_ROUTES,
  DECISION_THRESHOLDS,
  ENV_VARS,
  EVAL_HIGHLIGHTS,
  FSM_META,
  FSM_STATES,
  GUARDRAILS,
  PIPELINE_NODES,
} from "../data/echoData";
import { ShieldIcon } from "./Icons";

gsap.registerPlugin(ScrollTrigger);

export function TechnicalSection() {
  const [activeStateId, setActiveStateId] = useState<string>("SUSPECT");
  const sectionRef = useRef<HTMLElement | null>(null);
  const activeState = FSM_STATES.find((s) => s.id === activeStateId) ?? FSM_STATES[0]!;

  useLayoutEffect(() => {
    const section = sectionRef.current;
    if (!section) return;

    const mm = gsap.matchMedia();

    mm.add(
      {
        motion: "(prefers-reduced-motion: no-preference)",
        wide: "(min-width: 1200px)",
      },
      (context) => {
        const { motion, wide } = context.conditions ?? {};
        if (!motion) return;

        const ctx = gsap.context(() => {
          const intro = gsap.timeline({
            defaults: { ease: "power3.out" },
            scrollTrigger: {
              trigger: section,
              start: "top 82%",
              once: true,
            },
          });

          intro
            .from(".tech-line", {
              yPercent: 112,
              opacity: 0,
              duration: 0.88,
              stagger: 0.1,
            })
            .from(
              ".tech-lead",
              {
                y: 20,
                opacity: 0,
                duration: 0.7,
              },
              "-=0.48"
            )
            .from(
              ".pipeline-node",
              {
                y: 24,
                opacity: 0,
                duration: 0.65,
                stagger: 0.06,
              },
              "-=0.4"
            )
            .from(
              ".guardrail-tile",
              {
                y: 26,
                opacity: 0,
                duration: 0.68,
                stagger: 0.07,
              },
              "-=0.4"
            )
            .from(
              ".tech-details",
              {
                y: 20,
                opacity: 0,
                duration: 0.62,
                stagger: 0.06,
              },
              "-=0.45"
            );

          const parallax = gsap.timeline({
            defaults: { ease: "none", duration: 1 },
            scrollTrigger: {
              trigger: section,
              start: "top bottom",
              end: "bottom top",
              scrub: 0.5,
              invalidateOnRefresh: true,
            },
          });

          parallax
            .fromTo(".tech-header-parallax", { y: wide ? 46 : 24 }, { y: wide ? -44 : -22 }, 0)
            .fromTo(
              ".pipeline-strip-parallax",
              { y: wide ? 52 : 24, x: wide ? -16 : 0 },
              { y: wide ? -38 : -18, x: wide ? 16 : 0 },
              0
            )
            .fromTo(
              ".guardrail-row-parallax",
              { y: wide ? 64 : 28, x: wide ? 16 : 0 },
              { y: wide ? -42 : -20, x: wide ? -16 : 0 },
              0
            )
            .fromTo(".tech-accordion-parallax", { y: wide ? 44 : 20 }, { y: wide ? -22 : -10 }, 0);
        }, section);

        return () => ctx.revert();
      }
    );

    return () => mm.revert();
  }, []);

  return (
    <section ref={sectionRef} id="tech" className="container" aria-labelledby="tech-heading">
      <div className="tech-header-parallax">
        <div className="section-header-center">
          <h2 id="tech-heading" className="display-lg">
            <span className="echo-line-mask">
              <span className="tech-line echo-line">Simple outside.</span>
            </span>
            <span className="echo-line-mask">
              <span className="tech-line echo-line">Serious underneath.</span>
            </span>
          </h2>
          <p className="lead-copy tech-lead">
            Android, Windows, and Chrome clients talking to an Express 5 + Sarvam AI backend. Expand only the specs you want to inspect.
          </p>
        </div>
      </div>

      <div className="pipeline-strip-parallax">
        <div className="pipeline-strip" aria-label="Echo architecture pipeline">
          {PIPELINE_NODES.map((node) => (
            <div key={node.label} className="pipeline-node">
              <span className="pipeline-label">{node.label}</span>
              <span className="pipeline-sub">{node.sub}</span>
            </div>
          ))}
        </div>
      </div>

      <div className="guardrail-row-parallax">
        <div className="guardrail-row">
          {GUARDRAILS.map((item) => (
            <article key={item.title} className="guardrail-tile">
              <ShieldIcon size={17} />
              <h3 className="guardrail-tile-title">{item.title}</h3>
              <p className="guardrail-tile-desc">{item.desc}</p>
            </article>
          ))}
        </div>
      </div>

      <div className="tech-accordion-parallax">
        <div className="tech-accordion" aria-label="Technical specifications">
          <details className="tech-details">
            <summary>
              <span>Live eval results &amp; decision thresholds</span>
              <span className="summary-meta">{EVAL_HIGHLIGHTS.tabs.score} Chrome tabs · {EVAL_HIGHLIGHTS.date}</span>
            </summary>
            <div className="tech-details-body">
              <div className="eval-metrics-row">
                <div className="eval-metric-box">
                  <span className="caption-meta">{EVAL_HIGHLIGHTS.tabs.label}</span>
                  <span className="display-card tone-aqua tabular">{EVAL_HIGHLIGHTS.tabs.score}</span>
                  <span className="caption-meta">{EVAL_HIGHLIGHTS.tabs.detail}</span>
                </div>
                <div className="eval-metric-box">
                  <span className="caption-meta">{EVAL_HIGHLIGHTS.excuses.label}</span>
                  <span className="display-card tone-sky tabular">{EVAL_HIGHLIGHTS.excuses.score}</span>
                  <span className="caption-meta">{EVAL_HIGHLIGHTS.excuses.detail}</span>
                </div>
              </div>
              <p className="body-copy" style={{ fontSize: 14, marginBottom: 14 }}>
                {EVAL_HIGHLIGHTS.note}
              </p>
              <div className="eval-thresholds">
                {DECISION_THRESHOLDS.map((t) => (
                  <span key={t.key} className="mono">
                    {t.key}: <strong style={{ color: "var(--ink)" }}>{t.value.toFixed(2)}</strong>
                  </span>
                ))}
              </div>
            </div>
          </details>

          <details className="tech-details">
            <summary>
              <span>Session state machine</span>
              <span className="summary-meta">{FSM_META.chromeSummary}</span>
            </summary>
            <div className="tech-details-body">
              <p className="caption-meta" style={{ margin: "0 0 12px" }}>
                {FSM_META.nativeNote}
              </p>
              <div className="fsm-nodes" role="group" aria-label="Session state machine nodes">
                {FSM_STATES.map((st) => (
                  <button
                    key={st.id}
                    type="button"
                    className="text-tab mono"
                    style={{ fontSize: 12.5 }}
                    aria-pressed={activeStateId === st.id}
                    onClick={() => setActiveStateId(st.id)}
                  >
                    {st.id}
                  </button>
                ))}
              </div>
              <div className="fsm-detail" aria-live="polite">
                <div>
                  <strong className="mono" style={{ color: "var(--accent)", fontSize: 13 }}>
                    {activeState.id}
                  </strong>
                  <p style={{ margin: "4px 0 0", fontSize: 14, color: "var(--ink-90)" }}>
                    {activeState.desc}
                  </p>
                </div>
                <span className="caption-meta">Next: {activeState.next.join(" · ")}</span>
              </div>
            </div>
          </details>

          <details className="tech-details">
            <summary>
              <span>Backend API routes</span>
              <span className="summary-meta">8 endpoints</span>
            </summary>
            <div className="tech-details-body">
              <div className="table-scroll">
                <table className="data-table">
                  <thead>
                    <tr>
                      <th scope="col">Method</th>
                      <th scope="col">Path</th>
                      <th scope="col">Purpose</th>
                    </tr>
                  </thead>
                  <tbody>
                    {API_ROUTES.map((route) => (
                      <tr key={`${route.method}-${route.path}`}>
                        <td className="mono" style={{ color: "var(--accent)", fontWeight: 600 }}>
                          {route.method}
                        </td>
                        <td>
                          <code>{route.path}</code>
                        </td>
                        <td style={{ color: "var(--ink-60)" }}>{route.purpose}</td>
                      </tr>
                    ))}
                  </tbody>
                </table>
              </div>
            </div>
          </details>

          <details className="tech-details">
            <summary>
              <span>Environment variables</span>
              <span className="summary-meta">server/.env</span>
            </summary>
            <div className="tech-details-body">
              <div className="table-scroll">
                <table className="data-table">
                  <thead>
                    <tr>
                      <th scope="col">Variable</th>
                      <th scope="col">Default</th>
                      <th scope="col">Description</th>
                    </tr>
                  </thead>
                  <tbody>
                    {ENV_VARS.map((env) => (
                      <tr key={env.name}>
                        <td><code>{env.name}</code></td>
                        <td><code>{env.defaultVal}</code></td>
                        <td style={{ color: "var(--ink-60)" }}>{env.desc}</td>
                      </tr>
                    ))}
                  </tbody>
                </table>
              </div>
            </div>
          </details>
        </div>
      </div>
    </section>
  );
}
