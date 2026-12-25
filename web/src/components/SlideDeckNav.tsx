import type { SlideMeta } from "../hooks/useSlideDeck";

export function SlideDeckNav({
  slides,
  activeIndex,
  onSelect,
}: {
  slides: readonly SlideMeta[];
  activeIndex: number;
  onSelect: (index: number) => void;
}) {
  return (
    <aside className="slide-deck-nav" aria-label="Slide navigation">
      <div className="slide-deck-counter tabular" aria-hidden="true">
        {String(activeIndex + 1).padStart(2, "0")} / {String(slides.length).padStart(2, "0")}
      </div>
      <div className="slide-deck-dots" role="tablist" aria-orientation="vertical" aria-label="Jump to slide">
        {slides.map((slide, idx) => (
          <button
            key={slide.id}
            type="button"
            role="tab"
            aria-selected={activeIndex === idx}
            aria-label={`Slide ${idx + 1}: ${slide.label}`}
            title={slide.label}
            className="slide-dot-btn"
            onClick={() => onSelect(idx)}
          >
            <span className="slide-dot" aria-hidden="true" />
          </button>
        ))}
      </div>
    </aside>
  );
}
