import { useRef } from "react";
import { ArchitectureSection } from "./components/ArchitectureSection";
import { CallSimulatorSection } from "./components/CallSimulatorSection";
import { EvalAndPrivacySection } from "./components/EvalAndPrivacySection";
import { FooterSection } from "./components/FooterSection";
import { HeroSection } from "./components/HeroSection";
import { HowItWorksSection } from "./components/HowItWorksSection";
import { IntentShowcaseSection } from "./components/IntentShowcaseSection";
import { LanguagesSection } from "./components/LanguagesSection";
import { Navbar } from "./components/Navbar";
import { ProblemVsEchoSection } from "./components/ProblemVsEchoSection";
import { QuickStartSection } from "./components/QuickStartSection";
import { SlideDeckNav } from "./components/SlideDeckNav";
import { VoiceStudioSection } from "./components/VoiceStudioSection";
import { useSlideDeck, type SlideMeta } from "./hooks/useSlideDeck";

const SLIDES: readonly SlideMeta[] = [
  { id: "top", label: "Intro" },
  { id: "why-echo", label: "Why Echo" },
  { id: "intent-demo", label: "Intent Detection" },
  { id: "how-it-works", label: "How It Works" },
  { id: "call-sim", label: "Call Simulator" },
  { id: "voices", label: "Voice Studio" },
  { id: "languages", label: "Languages" },
  { id: "architecture", label: "Under the Hood" },
  { id: "privacy", label: "Privacy & Safety" },
  { id: "quick-start", label: "Quick Start" },
  { id: "closing", label: "Get Started" },
];

export default function App() {
  const deckRef = useRef<HTMLDivElement | null>(null);
  const { activeIndex, jumpToSlide } = useSlideDeck(deckRef, SLIDES);

  return (
    <div ref={deckRef} className="page-shell">
      <Navbar />
      <SlideDeckNav slides={SLIDES} activeIndex={activeIndex} onSelect={jumpToSlide} />
      <main>
        <HeroSection />
        <ProblemVsEchoSection />
        <IntentShowcaseSection />
        <HowItWorksSection />
        <CallSimulatorSection />
        <VoiceStudioSection />
        <LanguagesSection />
        <ArchitectureSection />
        <EvalAndPrivacySection />
        <QuickStartSection />
      </main>
      <FooterSection />
    </div>
  );
}
