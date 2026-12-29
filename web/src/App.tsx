import { useState } from "react";
import { BentoFeaturesSection } from "./components/BentoFeaturesSection";
import { DemoVideoSection } from "./components/DemoVideoSection";
import { FooterSection } from "./components/FooterSection";
import { HeroSection } from "./components/HeroSection";
import { MomentsCarousel } from "./components/MomentsCarousel";
import { Navbar } from "./components/Navbar";
import { PartnerRow } from "./components/PartnerRow";
import { PlatformsSection } from "./components/PlatformsSection";
import { ProofStatementSection } from "./components/ProofStatementSection";
import { TechnicalSection } from "./components/TechnicalSection";
import { VoiceLanguageSection } from "./components/VoiceLanguageSection";
import type { PlatformId } from "./data/echoData";
import { useSmoothScroll } from "./hooks/useSmoothScroll";

export default function App() {
  useSmoothScroll();
  const [activePlatform, setActivePlatform] = useState<PlatformId>("chrome");

  return (
    <div className="page-shell">
      <Navbar />
      <main className="page-main">
        <HeroSection />
        <PartnerRow />
        <PlatformsSection
          activePlatform={activePlatform}
          onPlatformChange={setActivePlatform}
        />
        <ProofStatementSection />
        <MomentsCarousel />
        <BentoFeaturesSection />
        <DemoVideoSection />
        <VoiceLanguageSection />
        <TechnicalSection />
      </main>
      <FooterSection onSelectPlatform={setActivePlatform} />
    </div>
  );
}
