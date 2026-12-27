import { BentoFeaturesSection } from "./components/BentoFeaturesSection";
import { DemoVideoSection } from "./components/DemoVideoSection";
import { FooterSection } from "./components/FooterSection";
import { HeroSection } from "./components/HeroSection";
import { MomentsCarousel } from "./components/MomentsCarousel";
import { Navbar } from "./components/Navbar";
import { PartnerRow } from "./components/PartnerRow";
import { ProofStatementSection } from "./components/ProofStatementSection";
import { QuickStartSection } from "./components/QuickStartSection";
import { TechnicalSection } from "./components/TechnicalSection";
import { VoiceLanguageSection } from "./components/VoiceLanguageSection";
import { useSmoothScroll } from "./hooks/useSmoothScroll";

export default function App() {
  useSmoothScroll();

  return (
    <div className="page-shell">
      <Navbar />
      <main className="page-main">
        <HeroSection />
        <PartnerRow />
        <ProofStatementSection />
        <MomentsCarousel />
        <BentoFeaturesSection />
        <DemoVideoSection />
        <VoiceLanguageSection />
        <TechnicalSection />
        <QuickStartSection />
      </main>
      <FooterSection />
    </div>
  );
}
