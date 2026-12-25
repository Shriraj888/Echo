import { useState } from "react";
import { ENV_VARS, QUICKSTART_STEPS } from "../data/echoData";
import { CheckIcon, ChevronDownIcon, CopyIcon } from "./Icons";

export function QuickStartSection() {
  const [copiedStep, setCopiedStep] = useState<number | null>(null);

  const handleCopy = async (step: number, text: string) => {
    try {
      await navigator.clipboard.writeText(text);
      setCopiedStep(step);
      window.setTimeout(() => setCopiedStep((cur) => (cur === step ? null : cur)), 1800);
    } catch {
      // Clipboard may be blocked in non-HTTPS contexts.
    }
  };

  return (
    <section id="quick-start" data-slide="" className="section">
      <div
        className="slide-glow slide-glow--sky"
        data-parallax-bg="-50"
        style={{ top: "14%", left: "16%" }}
        aria-hidden="true"
      />
      <div className="container slide-content">
        <div className="section-header">
          <p className="section-kicker" data-slide-head="">Quick Start</p>
          <h2 className="section-title" data-slide-head="">Run locally in minutes.</h2>
          <p className="section-sub" data-slide-head="">Node 20+, Chrome Developer Mode, and a Sarvam AI API key.</p>
        </div>

        <div className="quickstart-grid">
          {QUICKSTART_STEPS.map((item) => {
            const isCopied = copiedStep === item.step;
            return (
              <article key={item.step} className="card qs-card" data-slide-item="">
                <span className="step-num">0{item.step}</span>
                <h3 style={{ margin: 0, fontSize: 16.5, fontWeight: 700, color: "var(--ink)" }}>
                  {item.title}
                </h3>
                <div className="qs-code-wrap">
                  <pre>{item.code}</pre>
                  <button
                    type="button"
                    className="qs-copy-btn"
                    aria-label={isCopied ? `Copied step ${item.step}` : `Copy step ${item.step} commands`}
                    onClick={() => void handleCopy(item.step, item.code)}
                  >
                    {isCopied ? <CheckIcon size={13} /> : <CopyIcon size={13} />}
                  </button>
                </div>
              </article>
            );
          })}
        </div>

        <details className="card api-disclosure" data-slide-item="">
          <summary>
            <span>Environment variables (server/.env)</span>
            <ChevronDownIcon size={16} />
          </summary>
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
                    <td>
                      <code>{env.name}</code>
                    </td>
                    <td style={{ color: "var(--ink-60)" }}>
                      <code>{env.defaultVal}</code>
                    </td>
                    <td style={{ color: "var(--ink-60)" }}>{env.desc}</td>
                  </tr>
                ))}
              </tbody>
            </table>
          </div>
        </details>
      </div>
    </section>
  );
}
