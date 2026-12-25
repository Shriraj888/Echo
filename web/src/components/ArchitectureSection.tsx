import { useState } from "react";
import { API_ROUTES, FSM_STATES, SARVAM_PRODUCTS } from "../data/echoData";
import { ChevronDownIcon } from "./Icons";

export function ArchitectureSection() {
  const [activeStateId, setActiveStateId] = useState<string>("SUSPECT");
  const activeState = FSM_STATES.find((s) => s.id === activeStateId) ?? FSM_STATES[0]!;

  return (
    <section id="architecture" data-slide="" className="section">
      <div
        className="slide-glow slide-glow--sky"
        data-parallax-bg="72"
        style={{ top: "10%", left: "-8%" }}
        aria-hidden="true"
      />
      <div className="container slide-content">
        <div className="section-header">
          <p className="section-kicker" data-slide-head="">Under the Hood</p>
          <h2 className="section-title" data-slide-head="">Five Sarvam AI models. One loop.</h2>
        </div>

        <div className="sarvam-grid">
          {SARVAM_PRODUCTS.map((product) => (
            <article key={product.name} className="card sarvam-card" data-slide-item="">
              <h3 className="sarvam-card-title">{product.name}</h3>
              <p className="sarvam-card-desc">{product.role}</p>
            </article>
          ))}
        </div>

        <p className="arch-line mono" data-slide-item="">
          Active tab → Content script → MV3 service worker → Express (127.0.0.1:8787) → Sarvam AI
        </p>

        <div className="disclosure-stack" data-slide-item="">
          <details className="card api-disclosure">
            <summary>
              <span>Session state machine</span>
              <ChevronDownIcon size={16} />
            </summary>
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
              <span style={{ fontSize: 12.5, color: "var(--ink-60)" }}>
                Next: {activeState.next.join(" · ")}
              </span>
            </div>
          </details>

          <details className="card api-disclosure">
            <summary>
              <span>Backend API routes (8 endpoints)</span>
              <ChevronDownIcon size={16} />
            </summary>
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
          </details>
        </div>
      </div>
    </section>
  );
}
