import { useMemo, useState } from "react";
import { INTENT_SCENARIOS, type TabLabel } from "../data/echoData";
import { ActivityRibbon, type ActivityPoint } from "./ActivityRibbon";

function labelToneClass(label: TabLabel): string {
  if (label === "on_task") return "tone-text tone-aqua";
  if (label === "drifting") return "tone-text tone-coral";
  return "tone-text tone-sky";
}

function labelDisplay(label: TabLabel): string {
  return label === "on_task" ? "on task" : label;
}

function colorForLabel(label: TabLabel): string {
  if (label === "drifting") return "#ff7e67";
  if (label === "on_task") return "#5fc4bc";
  return "#7ec4f8";
}

export function IntentShowcaseSection() {
  const [scenarioIdx, setScenarioIdx] = useState(0);
  const [tabIdx, setTabIdx] = useState(3);

  const scenario = INTENT_SCENARIOS[scenarioIdx] ?? INTENT_SCENARIOS[0]!;
  const safeTabIdx = Math.min(tabIdx, scenario.tabs.length - 1);
  const activeTab = scenario.tabs[safeTabIdx] ?? scenario.tabs[0]!;

  const ribbonData = useMemo<ActivityPoint[]>(
    () =>
      scenario.tabs.map((t, i) => ({
        label: `Tab ${i + 1}`,
        value: Math.round(t.pDrift * 100),
      })),
    [scenario]
  );

  const payloadJson = JSON.stringify(
    {
      task: scenario.task,
      tab: {
        host: activeTab.host,
        title: activeTab.title,
        ...(activeTab.channel ? { channel: activeTab.channel } : {}),
      },
    },
    null,
    2
  );

  return (
    <section id="intent-demo" data-slide="" className="section">
      <div
        className="slide-glow slide-glow--aqua"
        data-parallax-bg="70"
        style={{ top: "14%", right: "-10%" }}
        aria-hidden="true"
      />
      <div className="container slide-content">
        <div className="section-header">
          <p className="section-kicker" data-slide-head="">Intent Detection</p>
          <h2 className="section-title" data-slide-head="">Same site. Different verdict.</h2>
          <p className="section-sub" data-slide-head="">
            Switch tasks and click tabs to see what Echo actually sends to Sarvam Prism.
          </p>
        </div>

        <div className="text-tab-row" data-slide-item="" role="group" aria-label="Choose active focus task" style={{ marginBottom: 28 }}>
          {INTENT_SCENARIOS.map((sc, idx) => (
            <button
              key={sc.id}
              type="button"
              className="text-tab"
              aria-pressed={scenarioIdx === idx}
              onClick={() => {
                setScenarioIdx(idx);
                setTabIdx(sc.tabs.length - 1);
              }}
            >
              “{sc.task}”
            </button>
          ))}
        </div>

        <div className="intent-layout">
          <div className="intent-tab-list" data-slide-item="" role="group" aria-label="Inspect simulated browser tabs">
            {scenario.tabs.map((tab, idx) => (
              <button
                key={tab.id}
                type="button"
                className="intent-tab-card"
                data-label={tab.expected}
                aria-pressed={safeTabIdx === idx}
                onClick={() => setTabIdx(idx)}
              >
                <div className="intent-tab-meta">
                  <span className="intent-tab-host">
                    {tab.host}
                    {tab.channel ? ` · ${tab.channel}` : ""}
                  </span>
                  <span className="intent-tab-title">{tab.title}</span>
                </div>
                <span className={labelToneClass(tab.expected)}>{labelDisplay(tab.expected)}</span>
              </button>
            ))}
          </div>

          <div data-parallax-fg="-18">
            <div className="intent-inspector" data-slide-item="">
            <div className="card">
              <ActivityRibbon
                data={ribbonData}
                index={safeTabIdx}
                onIndexChange={(idx) => setTabIdx(idx)}
                color={colorForLabel(activeTab.expected)}
                ariaLabel="Simulated drift percentage across task tabs"
                height={96}
                maxValue={100}
                threshold={65}
                invertDelta
                unit={labelDisplay(activeTab.expected)}
                subtitle={activeTab.host}
                showGrid
                showDelta={safeTabIdx > 0}
                showRange
                headerContent={<span>{activeTab.host}</span>}
              />
              <div className="ribbon-dwell-note">
                <span>
                  {activeTab.pDrift >= 0.65
                    ? "Crosses 65% → starts 20s dwell before calling."
                    : activeTab.expected === "unsure"
                      ? "Ambiguous → stays quiet."
                      : "Matches task → no interruption."}
                </span>
              </div>
            </div>

            <div className="payload-box">
              <div style={{ fontSize: 11.5, color: "var(--ink-40)", marginBottom: 8 }}>
                Payload sent to /api/classify — never full URLs or page text
              </div>
              <pre>{payloadJson}</pre>
            </div>
          </div>
          </div>
        </div>
      </div>
    </section>
  );
}
