import { SARVAM_MODELS } from "../data/echoData";

export function PartnerRow() {
  return (
    <section className="container partner-section reveal-on-scroll" aria-labelledby="models-heading">
      <h2 id="models-heading" className="section-label">
        Built on five Sarvam AI models
      </h2>
      <div className="partner-row">
        {SARVAM_MODELS.map((item) => (
          <span key={item.name} className="partner-wordmark">
            {item.name}
          </span>
        ))}
      </div>
    </section>
  );
}
