import { NAV_LINKS } from "../data/echoData";
import { AlibiMark, ArrowRightIcon } from "./Icons";

export function FooterSection() {
  return (
    <footer id="closing" data-slide="" className="site-footer">
      <div className="container slide-content" style={{ marginBlock: "auto" }}>
        <div data-parallax-fg="-16">
          <div className="card-cream-adaptive footer-cta-card" data-slide-item="">
          <p className="footer-kicker" data-slide-head="">Sarvam AI Year-End Hackathon · Resolution 05</p>
          <h2 className="footer-cta-title" data-slide-head="">Ready to answer to yourself?</h2>
          <p className="footer-cta-sub" data-slide-head="">
            Start a local session and let future you keep your tabs honest.
          </p>
          <div className="footer-actions" data-slide-item="">
            <a href="#quick-start" className="btn popup-cta-dark btn-pill">
              Run Echo Locally
              <ArrowRightIcon size={15} />
            </a>
            <a href="#top" className="btn popup-secondary-cream btn-pill">
              Back to Top
            </a>
          </div>
        </div>
        </div>

        <div className="footer-bottom" data-slide-item="">
          <span className="footer-brand">
            <span className="brand-mark" style={{ width: 26, height: 26 }}>
              <AlibiMark size={26} />
            </span>
            Echo
          </span>

          <nav className="footer-links" aria-label="Footer navigation">
            {NAV_LINKS.map((link) => (
              <a key={link.href} href={link.href}>
                {link.label}
              </a>
            ))}
          </nav>

          <div className="footer-meta">
            <span>Dec 25–30, 2026 · Stop Procrastinating</span>
            <span>Internal package codename: alibi</span>
          </div>
        </div>
      </div>
    </footer>
  );
}
