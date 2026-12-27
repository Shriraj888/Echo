import { BentoFeaturesSection } from "./components/BentoFeaturesSection";
import { FooterSection } from "./components/FooterSection";
import { HeroSection } from "./components/HeroSection";
import { InteractivePlaygroundSection } from "./components/InteractivePlaygroundSection";
import { MomentsCarousel } from "./components/MomentsCarousel";
import { Navbar } from "./components/Navbar";
import { PartnerRow } from "./components/PartnerRow";
import { ProofStatementSection } from "./components/ProofStatementSection";
import { QuickStartSection } from "./components/QuickStartSection";
import { TechnicalSection } from "./components/TechnicalSection";
import { VoiceLanguageSection } from "./components/VoiceLanguageSection";

export default function App() {
  return (
    <div className="page-shell">
      <Navbar />
      <main className="page-main">
        <HeroSection />
        <PartnerRow />
        <ProofStatementSection />
        <MomentsCarousel />
        <BentoFeaturesSection />
        <InteractivePlaygroundSection />
        <VoiceLanguageSection />
        <TechnicalSection />
        <QuickStartSection />
      </main>
      <FooterSection />
    </div>
  );
}
