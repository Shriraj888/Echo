import { QUICKSTART_STEPS } from "../data/echoData";
import { CheckIcon, CopyIcon } from "./Icons";

const copyTimers = new WeakMap<HTMLButtonElement, number>();
let lastCopyMessage = "";

export function QuickStartSection() {
  const handleCopy = async (
    event: React.MouseEvent<HTMLButtonElement>,
    text: string
  ) => {
    const button = event.currentTarget;
    const tip = button.nextElementSibling as HTMLElement | null;
    let ok = true;

    try {
      await navigator.clipboard.writeText(text);
    } catch {
      ok = false;
    }

    const prevTimer = copyTimers.get(button);
    if (prevTimer) window.clearTimeout(prevTimer);

    button.removeAttribute("data-copied");
    button.removeAttribute("data-failed");

    let message = ok ? "Copied" : "Copy failed";
    if (message === lastCopyMessage) message += "\u00A0";
    lastCopyMessage = message;

    if (tip) tip.textContent = "";
    void button.offsetWidth;
    button.setAttribute(ok ? "data-copied" : "data-failed", "");

    requestAnimationFrame(() => {
      if (tip) tip.textContent = message;
    });

    const timer = window.setTimeout(() => {
      button.removeAttribute("data-copied");
      button.removeAttribute("data-failed");
      if (tip) tip.textContent = "";
    }, 2000);
    copyTimers.set(button, timer);
  };

  return (
    <section id="setup" className="container reveal-on-scroll" aria-labelledby="setup-heading">
      <div className="section-header-center">
        <h2 id="setup-heading" className="display-lg">
          Run locally in minutes.
        </h2>
        <p className="lead-copy">
          Requires Node 20+, Google Chrome, and a Sarvam AI API key.
        </p>
      </div>

      <div className="quickstart-grid">
        {QUICKSTART_STEPS.map((item) => (
          <article key={item.step} className="bento-card qs-card">
            <span className="qs-step-num">0{item.step}</span>
            <h3 style={{ margin: 0, fontSize: 18, fontWeight: 600, color: "var(--ink)" }}>
              {item.title}
            </h3>
            <div className="qs-code-wrap">
              <pre>{item.code}</pre>
              <span className="copy-wrap">
                <button
                  type="button"
                  className="copy-btn"
                  aria-label={`Copy step ${item.step} commands`}
                  onClick={(e) => void handleCopy(e, item.code)}
                >
                  <CopyIcon size={14} className="copy-icon-default" />
                  <CheckIcon size={14} className="copy-icon-done" />
                </button>
                <span className="copy-tip" role="status" />
              </span>
            </div>
          </article>
        ))}
      </div>
    </section>
  );
}
