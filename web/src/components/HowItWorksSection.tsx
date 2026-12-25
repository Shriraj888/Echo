import { HOW_IT_WORKS_STEPS } from "../data/echoData";

export function HowItWorksSection() {
  return (
    <section id="how-it-works" data-slide="" className="section">
      <div
        className="slide-glow slide-glow--sky"
        data-parallax-bg="-56"
        style={{ bottom: "12%", left: "12%" }}
        aria-hidden="true"
      />
      <div className="container slide-content">
        <div className="section-header">
          <p className="section-kicker" data-slide-head="">How It Works</p>
          <h2 className="section-title" data-slide-head="">Four beats to stay on track.</h2>
        </div>

        <div className="steps-grid">
          {HOW_IT_WORKS_STEPS.map((item) => (
            <article key={item.num} className="card step-card" data-slide-item="">
              <span className="step-num">{item.num}</span>
              <h3 className="step-card-title">{item.title}</h3>
              <p className="step-card-desc">{item.desc}</p>
            </article>
          ))}
        </div>
      </div>
    </section>
  );
}
