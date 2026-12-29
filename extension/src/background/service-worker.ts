import {
  ApiError,
  classifyTabApi,
  loginApi,
  logoutApi,
  pullSyncStateApi,
  signupApi,
  updateSyncSettingsApi,
} from "../lib/api";
import { CONFIG } from "../lib/config";
import {
  ensureDeviceId,
  getAllStorage,
  getUiStorage,
  saveCache,
  saveProfile,
  saveSuspect,
  setStorage,
} from "../lib/storage";
import {
  hasConfiguredVoice,
  mergeSyncedSettingsIntoProfile,
  toSyncVoiceProfile,
  type Profile,
  type RuntimeMessage,
  type SuspectState,
  type SyncAuthState,
  type TabContext,
  type TabDomSnippet,
} from "../lib/types";
import {
  canTransitionCallPhase,
  clearOrphanedCall,
  executeRejectClose,
  finishAcceptCall,
  handleAnswerTimeout,
  handleCallAnswered,
  handleCallDeclined,
  handleCallJudgeResult,
  handleCallWindowClosed,
  handleRingTimeout,
  initiateCall,
  markRejectReplyFinished,
} from "./calls";
import {
  canPlaceCall,
  extractHost,
  isAllowlistedHost,
  isHostGraced,
  isInspectableTab,
  isSessionActive,
  isSessionPaused,
  makeCacheKey,
} from "./drift";
import {
  dismissCelebration,
  endSession,
  resumeFromBreak,
  startSession,
  takeBreak,
  withDriftStart,
  withFlushedDrift,
} from "./session";

const SAFE_DATA_IMAGE_RE = /^data:image\/(png|jpe?g|webp|gif|x-icon|vnd\.microsoft\.icon|bmp|avif);/i;

function sanitizeFavIconUrl(raw?: unknown): string | undefined {
  if (typeof raw !== "string") return undefined;
  const trimmed = raw.trim();
  if (/^https:\/\//i.test(trimmed)) return trimmed;
  if (SAFE_DATA_IMAGE_RE.test(trimmed)) return trimmed;
  return undefined;
}

let debounceTimer: ReturnType<typeof setTimeout> | undefined;
let dwellTimer: ReturnType<typeof setTimeout> | undefined;
let authEpoch = 0;

async function pullSyncState(options: { forceFull?: boolean } = {}): Promise<{
  ok: boolean;
  reason?: string;
}> {
  const epoch = authEpoch;
  const initial = await getAllStorage();
  const auth = initial.auth;
  if (!auth) {
    await setStorage({ syncStatus: "local" });
    return { ok: false, reason: "Not signed in." };
  }
  if (auth.authPaused) {
    await setStorage({ syncStatus: "authPaused" });
    return { ok: false, reason: "Session expired — sign in again." };
  }

  const deviceId = await ensureDeviceId();
  if (epoch !== authEpoch) return { ok: false, reason: "Account changed." };

  await setStorage({ syncStatus: "syncing" });
  try {
    const snapshot = await pullSyncStateApi(
      options.forceFull
        ? {}
        : {
            sinceRev: initial.syncMeta.revision,
            sinceSettingsRev: initial.syncMeta.settingsRevision,
          }
    );
    if (epoch !== authEpoch) return { ok: false, reason: "Account changed." };

    const fresh = await getAllStorage();
    if (!fresh.auth || fresh.auth.user.id !== auth.user.id) {
      return { ok: false, reason: "Account changed." };
    }

    const nextSyncMeta = {
      ...fresh.syncMeta,
      deviceId,
      revision: Math.max(fresh.syncMeta.revision, snapshot.revision),
      settingsRevision: Math.max(fresh.syncMeta.settingsRevision, snapshot.settingsRevision),
      serverHasActiveSession:
        snapshot.unchanged === true
          ? fresh.syncMeta.serverHasActiveSession
          : Boolean(snapshot.activeSession),
    };
    delete nextSyncMeta.lastSyncMessage;

    const patch: Partial<typeof fresh> = {
      syncMeta: nextSyncMeta,
      syncStatus: "synced",
    };

    // Apply allowlisted languageMode and voiceProfile when server provides settings.
    if (snapshot.unchanged !== true && snapshot.settings) {
      const nextProfile = mergeSyncedSettingsIntoProfile(fresh.profile, snapshot.settings);
      if (nextProfile) {
        patch.profile = nextProfile;
      }
    }

    await setStorage(patch);
    return { ok: true };
  } catch (err) {
    if (epoch !== authEpoch) return { ok: false, reason: "Account changed." };
    const fresh = await getAllStorage();
    if (!fresh.auth || fresh.auth.user.id !== auth.user.id) {
      return { ok: false, reason: "Account changed." };
    }
    const isAuthError = err instanceof ApiError && err.status === 401;
    const message =
      err instanceof Error
        ? err.message
        : isAuthError
          ? "Session expired — sign in again."
          : "Offline — changes stay local.";
    const nextAuth: SyncAuthState = isAuthError ? { ...fresh.auth, authPaused: true } : fresh.auth;
    await setStorage({
      auth: nextAuth,
      syncStatus: isAuthError ? "authPaused" : "offline",
      syncMeta: {
        ...fresh.syncMeta,
        deviceId,
        lastSyncMessage: message,
      },
    });
    return { ok: false, reason: message };
  }
}

async function pushVoiceProfileToSync(profile: Profile): Promise<void> {
  const epoch = authEpoch;
  const initial = await getAllStorage();
  const auth = initial.auth;
  if (!auth || auth.authPaused) return;

  try {
    const res = await updateSyncSettingsApi({
      voiceProfile: toSyncVoiceProfile(profile),
    });
    if (epoch !== authEpoch || res.settingsRevision === undefined) return;
    const latest = await getAllStorage();
    if (!latest.auth || latest.auth.user.id !== auth.user.id) return;
    const nextRev = Math.max(latest.syncMeta.settingsRevision, res.settingsRevision);
    if (nextRev !== latest.syncMeta.settingsRevision) {
      await setStorage({
        syncMeta: { ...latest.syncMeta, settingsRevision: nextRev },
      });
    }
  } catch (err) {
    if (epoch !== authEpoch) return;
    const isAuthError = err instanceof ApiError && err.status === 401;
    if (isAuthError) {
      const latest = await getAllStorage();
      if (latest.auth && latest.auth.user.id === auth.user.id) {
        await setStorage({
          auth: { ...latest.auth, authPaused: true },
          syncStatus: "authPaused",
        });
      }
      return;
    }
    console.warn("[echo] Could not push voiceProfile to sync settings", err);
  }
}

function clearPendingTimers(): void {
  if (debounceTimer) {
    clearTimeout(debounceTimer);
    debounceTimer = undefined;
  }
  if (dwellTimer) {
    clearTimeout(dwellTimer);
    dwellTimer = undefined;
  }
}

async function reconcileState(): Promise<void> {
  const state = await getAllStorage();

  // Finalize any REJECT call whose closeAt has passed before orphan-window checks
  // so a crashed/throttled call window cannot leave activeCall stuck in REJECT.
  if (state.activeCall) {
    if (
      state.activeCall.phase === "REJECT" &&
      typeof state.activeCall.closeAt === "number" &&
      Date.now() >= state.activeCall.closeAt
    ) {
      await executeRejectClose(state.activeCall.id);
    } else {
      const winId = state.activeCall.callWindowId;
      if (winId !== undefined) {
        const win = await chrome.windows.get(winId).catch(() => null);
        if (!win) {
          await clearOrphanedCall(state.activeCall.id);
        }
      } else if (Date.now() > state.activeCall.ringDeadlineAt + 60_000) {
        await clearOrphanedCall(state.activeCall.id);
      }
    }
  }

  const fresh = await getAllStorage();
  if (fresh.session) {
    if (
      typeof fresh.session.pauseEndsAt === "number" &&
      Date.now() >= fresh.session.pauseEndsAt
    ) {
      await resumeFromBreak();
    } else if (!isSessionActive(fresh.session)) {
      await endSession({ completed: true });
    }
  }
}

async function clearSuspectState(): Promise<void> {
  if (dwellTimer) {
    clearTimeout(dwellTimer);
    dwellTimer = undefined;
  }
  await chrome.alarms.clear(CONFIG.alarms.dwellRecheck);
  const state = await getAllStorage();
  const patch: Partial<typeof state> = {};
  if (state.suspect) {
    patch.suspect = null;
    if (state.session) {
      patch.session = withFlushedDrift(state.session);
    }
  }
  if (state.appState === "SUSPECT" && state.session) {
    patch.appState = "WATCHING";
  }
  if (Object.keys(patch).length > 0) {
    await setStorage(patch);
  }
}

function sanitizeDomSnippet(raw: unknown): TabDomSnippet | undefined {
  if (!raw || typeof raw !== "object" || Array.isArray(raw)) return undefined;
  const obj = raw as Record<string, unknown>;
  const out: TabDomSnippet = {};
  if (typeof obj.heading === "string" && obj.heading.trim()) {
    out.heading = obj.heading.trim().slice(0, 160);
  }
  if (typeof obj.description === "string" && obj.description.trim()) {
    out.description = obj.description.trim().slice(0, 220);
  }
  if (typeof obj.excerpt === "string" && obj.excerpt.trim()) {
    out.excerpt = obj.excerpt.trim().slice(0, 360);
  }
  if (typeof obj.contentType === "string" && obj.contentType.trim()) {
    out.contentType = obj.contentType.trim().slice(0, 40);
  }
  return Object.keys(out).length > 0 ? out : undefined;
}

function stripDom(tab: TabContext): TabContext {
  if (!("dom" in tab)) return tab;
  const { dom: _dom, ...rest } = tab;
  return rest;
}

async function getTabContext(tab: chrome.tabs.Tab & { id: number; url: string }): Promise<TabContext | null> {
  const host = extractHost(tab.url);
  if (!host) return null;

  try {
    const resp = (await chrome.tabs.sendMessage(tab.id, { type: "ECHO_GET_CONTEXT" })) as
      | TabContext
      | undefined;
    if (resp && typeof resp.host === "string") {
      const dom = sanitizeDomSnippet(resp.dom);
      const context: TabContext = {
        host: resp.host || host,
        title: (resp.title || tab.title || "").slice(0, 300),
      };
      if (typeof resp.channel === "string" && resp.channel.trim()) {
        context.channel = resp.channel.trim().slice(0, 120);
      }
      if (dom) context.dom = dom;
      return context;
    }
  } catch {
    // Content script may not be injected yet (e.g., pre-existing tab). Fall back to tab metadata only.
  }

  return {
    host,
    title: (tab.title || "").slice(0, 300),
  };
}

async function fireDwellIfStillSuspect(): Promise<void> {
  const state = await getAllStorage();
  const suspect = state.suspect;
  if (!suspect || !isSessionActive(state.session) || isSessionPaused(state.session)) return;
  if (state.activeCall) return;
  if (!hasConfiguredVoice(state.profile)) return;
  if (Date.now() - suspect.since < CONFIG.dwellMs - 200) return;

  // Confirm the exact same tab is still active, focused, and not on a sensitive/allowlisted host
  const [activeTab] = await chrome.tabs.query({ active: true, lastFocusedWindow: true });
  if (!activeTab || activeTab.id !== suspect.tabId || !isInspectableTab(activeTab)) {
    await clearSuspectState();
    return;
  }
  const activeWin = await chrome.windows.get(activeTab.windowId).catch(() => null);
  if (!activeWin || !activeWin.focused) {
    await clearSuspectState();
    return;
  }

  if (isHostGraced(state.session, suspect.tab.host)) {
    await clearSuspectState();
    return;
  }

  if (!canPlaceCall(state.session)) {
    await clearSuspectState();
    return;
  }

  await initiateCall(suspect);
}

async function evaluateActiveTab(): Promise<void> {
  const state = await getAllStorage();
  if (!state.session) return;

  // Session expired?
  if (!isSessionActive(state.session)) {
    await endSession({ completed: true });
    return;
  }

  // Currently paused for break or inside an active call?
  if (isSessionPaused(state.session) || state.activeCall) return;

  // Backoff after 429?
  if (Date.now() < state.backoffUntil) return;

  // Voice setup incomplete?
  if (!hasConfiguredVoice(state.profile)) return;

  const [activeTab] = await chrome.tabs.query({ active: true, lastFocusedWindow: true });
  if (!isInspectableTab(activeTab)) {
    await clearSuspectState();
    return;
  }
  const activeWin = await chrome.windows.get(activeTab.windowId).catch(() => null);
  if (!activeWin || !activeWin.focused) {
    await clearSuspectState();
    return;
  }

  const host = extractHost(activeTab.url);
  if (!host || isHostGraced(state.session, host)) {
    await clearSuspectState();
    return;
  }

  const tabContext = await getTabContext(activeTab);
  if (!tabContext || isAllowlistedHost(tabContext.host)) {
    await clearSuspectState();
    return;
  }

  // Check session cache first
  const cacheKey = makeCacheKey(state.session.task, tabContext);
  let label = state.classifyCache[cacheKey]?.label;
  let pDrift = state.classifyCache[cacheKey]?.pDrift ?? 0;
  let isFallback = false;

  if (!label) {
    const res = await classifyTabApi({
      task: state.session.task,
      tab: tabContext,
    });
    if (res.rateLimited) {
      await setStorage({ backoffUntil: Date.now() + CONFIG.backoffOn429Ms });
      return;
    }

    // Re-check session state after async classify so ending, pausing, restarting,
    // or starting a call mid-request never writes stale cache/lastCheck/suspect data.
    const postClassify = await getAllStorage();
    if (
      !postClassify.session ||
      postClassify.session.startedAt !== state.session.startedAt ||
      !isSessionActive(postClassify.session) ||
      isSessionPaused(postClassify.session) ||
      postClassify.activeCall
    ) {
      return;
    }

    label = res.label;
    pDrift = res.pDrift;
    isFallback = Boolean(res.fallback);

    if (!res.fallback) {
      await saveCache({
        ...postClassify.classifyCache,
        [cacheKey]: { label, pDrift, at: Date.now() },
      });
    }
    console.info(
      `[echo] host=${tabContext.host} label=${label} pDrift=${pDrift.toFixed(2)} source=${res.source ?? "prism"}${res.verified ? " verified=true" : ""}${res.fallback ? " (fallback)" : ""}`
    );
  } else {
    console.info(`[echo] host=${tabContext.host} label=${label} pDrift=${pDrift.toFixed(2)} (cached)`);
  }

  const latestAfterClassify = await getAllStorage();
  if (
    !latestAfterClassify.session ||
    latestAfterClassify.session.startedAt !== state.session.startedAt ||
    !isSessionActive(latestAfterClassify.session) ||
    isSessionPaused(latestAfterClassify.session) ||
    latestAfterClassify.activeCall
  ) {
    return;
  }
  const inCooldown =
    latestAfterClassify.session?.lastCallAt !== undefined &&
    Date.now() - latestAfterClassify.session.lastCallAt < CONFIG.cooldownMs;
  const maxReached =
    (latestAfterClassify.session?.callsMade ?? 0) >= CONFIG.maxCallsPerSession;

  let note: string | undefined;
  if (isFallback) {
    note = "AI offline — failing open";
  } else if (label === "drifting") {
    if (maxReached) note = "Max calls reached";
    else if (inCooldown) note = "Cooldown active";
    else note = "Calling in 20s";
  }

  const safeFavIconUrl = sanitizeFavIconUrl(activeTab.favIconUrl);

  const shortTitle = tabContext.title ? tabContext.title.slice(0, 80) : undefined;
  const checkAt = Date.now();
  const prevHistory = latestAfterClassify.lastCheck?.history ?? [];
  const lastPoint = prevHistory[prevHistory.length - 1];
  const isDuplicatePoint =
    lastPoint &&
    lastPoint.host === tabContext.host &&
    Math.abs(lastPoint.p - pDrift) < 0.005 &&
    checkAt - lastPoint.at < 2_000;
  const nextHistory = isFallback || isDuplicatePoint
    ? prevHistory
    : [
        ...prevHistory.slice(-23),
        {
          p: pDrift,
          label,
          host: tabContext.host,
          title: shortTitle,
          favIconUrl: safeFavIconUrl,
          at: checkAt,
        },
      ];

  await setStorage({
    lastCheck: {
      host: tabContext.host,
      title: shortTitle,
      favIconUrl: safeFavIconUrl,
      label,
      pDrift,
      at: checkAt,
      note,
      fallback: isFallback || undefined,
      history: nextHistory,
    },
  });

  if (label !== "drifting") {
    await clearSuspectState();
    return;
  }

  // Already suspecting the exact same tab? Keep the existing dwell clock running.
  const latest = await getAllStorage();
  if (latest.activeCall || !isSessionActive(latest.session) || isSessionPaused(latest.session)) {
    return;
  }
  if (!canPlaceCall(latest.session)) {
    await clearSuspectState();
    return;
  }

  if (latest.suspect && latest.suspect.tabId === activeTab.id && latest.suspect.tab.host === tabContext.host) {
    // Keep the original dwell start time, but refresh title/channel/pDrift if the user
    // navigated to another drifting page on the same host (e.g. YouTube SPA).
    if (
      latest.suspect.tab.title !== tabContext.title ||
      latest.suspect.tab.channel !== tabContext.channel ||
      Math.abs(latest.suspect.pDrift - pDrift) >= 0.01
    ) {
      await saveSuspect({
        ...latest.suspect,
        tab: stripDom(tabContext),
        pDrift,
      });
    }
    if (Date.now() - latest.suspect.since >= CONFIG.dwellMs) {
      await fireDwellIfStillSuspect();
    }
    return;
  }

  const now = Date.now();
  const suspect: SuspectState = {
    tabId: activeTab.id,
    windowId: activeTab.windowId,
    tab: stripDom(tabContext),
    since: now,
    pDrift,
  };
  await setStorage({
    ...(latest.session ? { session: withDriftStart(latest.session, tabContext.host, now) } : {}),
    suspect,
    appState: "SUSPECT",
  });

  // MV3 lifecycle trade-off (ECHO-10): keep the 20 s user-facing dwell via in-memory
  // setTimeout while the worker is alive. Chrome MV3 clamps chrome.alarms delays to a
  // 30 s minimum floor (delayInMinutes: 0.5), so the backup alarm only catches cases
  // where the service worker is suspended mid-dwell (firing up to ~10 s later).
  if (dwellTimer) clearTimeout(dwellTimer);
  dwellTimer = setTimeout(() => {
    void fireDwellIfStillSuspect();
  }, CONFIG.dwellMs);

  // Backup alarm (Chrome MV3 minimum is 30 s) in case the service worker is suspended
  await chrome.alarms.create(CONFIG.alarms.dwellRecheck, { delayInMinutes: 0.5 });
}

function scheduleEvaluation(): void {
  if (debounceTimer) clearTimeout(debounceTimer);
  debounceTimer = setTimeout(() => {
    void evaluateActiveTab();
  }, CONFIG.debounceMs);
}

// --- Chrome event listeners ---

function configureSidePanel(): void {
  chrome.sidePanel?.setPanelBehavior({ openPanelOnActionClick: true }).catch(() => {});
}

configureSidePanel();
chrome.runtime.onInstalled.addListener((details) => {
  configureSidePanel();
  if (details.reason === "install") {
    void (async () => {
      const { auth } = await getAllStorage();
      if (!auth) {
        await chrome.tabs.create({ url: chrome.runtime.getURL("auth.html?mode=signup") });
      }
    })();
  }
});
chrome.runtime.onStartup.addListener(() => {
  configureSidePanel();
  void reconcileState();
});

chrome.tabs.onActivated.addListener(() => {
  scheduleEvaluation();
});

chrome.tabs.onUpdated.addListener((_tabId, changeInfo, tab) => {
  if (!tab.active) return;
  if (changeInfo.title !== undefined || changeInfo.url !== undefined || changeInfo.status === "complete") {
    scheduleEvaluation();
  }
});

chrome.windows.onFocusChanged.addListener((windowId) => {
  if (windowId === chrome.windows.WINDOW_ID_NONE) {
    void clearSuspectState();
    return;
  }
  scheduleEvaluation();
});

chrome.windows.onRemoved.addListener((windowId) => {
  void handleCallWindowClosed(windowId).then(() => scheduleEvaluation());
});

chrome.alarms.onAlarm.addListener((alarm) => {
  if (alarm.name === CONFIG.alarms.sessionEnd) {
    void endSession({ completed: true });
  } else if (alarm.name === CONFIG.alarms.breakEnd) {
    void resumeFromBreak().then(() => scheduleEvaluation());
  } else if (alarm.name === CONFIG.alarms.dwellRecheck) {
    void fireDwellIfStillSuspect();
  } else if (alarm.name === CONFIG.alarms.ringTimeout) {
    void handleRingTimeout();
  } else if (alarm.name === CONFIG.alarms.answerTimeout) {
    void handleAnswerTimeout();
  } else if (alarm.name === CONFIG.alarms.rejectClose) {
    void (async () => {
      const state = await getAllStorage();
      const call = state.activeCall;
      if (!call || call.phase !== "REJECT" || typeof call.closeAt !== "number") return;
      if (Date.now() >= call.closeAt) {
        await executeRejectClose(call.id);
        scheduleEvaluation();
      } else {
        await chrome.alarms.create(CONFIG.alarms.rejectClose, { delayInMinutes: 0.5 });
      }
    })();
  } else if (
    alarm.name === CONFIG.alarms.graceEnd ||
    alarm.name === CONFIG.alarms.cooldownEnd
  ) {
    scheduleEvaluation();
  }
});

chrome.runtime.onMessage.addListener((message: RuntimeMessage, _sender, sendResponse) => {
  void (async () => {
    switch (message.type) {
      case "GET_STATE": {
        await reconcileState();
        sendResponse(await getUiStorage());
        return;
      }
      case "AUTH_SIGNUP": {
        const current = await getAllStorage();
        if (current.session) {
          sendResponse({
            ok: false,
            reason: "End the active session before creating or switching accounts.",
          });
          return;
        }
        try {
          const result = await signupApi({
            email: message.email,
            password: message.password,
            displayName: message.displayName,
          });
          if (result.needsEmailConfirmation) {
            sendResponse({
              ok: true,
              needsEmailConfirmation: true,
              user: result.user,
              message: result.message,
            });
            return;
          }
          authEpoch += 1;
          const deviceId = await ensureDeviceId();
          const nextAuth: SyncAuthState = {
            token: result.token,
            ...(result.refreshToken ? { refreshToken: result.refreshToken } : {}),
            user: result.user,
            authPaused: false,
          };
          await setStorage({
            auth: nextAuth,
            syncStatus: "syncing",
            syncMeta: {
              deviceId,
              revision: 0,
              settingsRevision: 0,
              serverHasActiveSession: false,
            },
          });
          await pullSyncState({ forceFull: true });
          sendResponse({ ok: true, needsEmailConfirmation: false, user: result.user });
        } catch (err) {
          const status = err instanceof ApiError ? err.status : 0;
          const code = err instanceof ApiError ? err.code : undefined;
          const reason = err instanceof Error ? err.message : "Could not create account.";
          sendResponse({ ok: false, status, code, reason });
        }
        return;
      }
      case "AUTH_LOGIN": {
        const current = await getAllStorage();
        if (current.session) {
          sendResponse({
            ok: false,
            reason: "End the active session before signing in or switching accounts.",
          });
          return;
        }
        try {
          const payload = await loginApi({
            email: message.email,
            password: message.password,
          });
          authEpoch += 1;
          const deviceId = await ensureDeviceId();
          const nextAuth: SyncAuthState = {
            token: payload.token,
            ...(payload.refreshToken ? { refreshToken: payload.refreshToken } : {}),
            user: payload.user,
            authPaused: false,
          };
          const sameUser = current.auth?.user.id === payload.user.id;
          await setStorage({
            auth: nextAuth,
            syncStatus: "syncing",
            syncMeta: {
              deviceId,
              revision: sameUser ? current.syncMeta.revision : 0,
              settingsRevision: sameUser ? current.syncMeta.settingsRevision : 0,
              serverHasActiveSession: false,
            },
          });
          await pullSyncState({ forceFull: true });
          sendResponse({ ok: true, user: payload.user });
        } catch (err) {
          const status = err instanceof ApiError ? err.status : 0;
          const code = err instanceof ApiError ? err.code : undefined;
          const reason = err instanceof Error ? err.message : "Could not sign in.";
          sendResponse({ ok: false, status, code, reason });
        }
        return;
      }
      case "AUTH_LOGOUT": {
        const current = await getAllStorage();
        if (current.session) {
          sendResponse({
            ok: false,
            reason: "End the active session before signing out.",
          });
          return;
        }
        const token = current.auth?.token;
        authEpoch += 1;
        const deviceId = await ensureDeviceId();
        await setStorage({
          auth: null,
          syncStatus: "local",
          syncMeta: {
            deviceId,
            revision: 0,
            settingsRevision: 0,
            serverHasActiveSession: false,
          },
        });
        if (token) {
          await logoutApi(token).catch(() => {});
        }
        sendResponse({ ok: true });
        return;
      }
      case "SYNC_NOW": {
        const res = await pullSyncState({ forceFull: true });
        sendResponse(res);
        return;
      }
      case "AUTH_CLEAR_MESSAGES": {
        const current = await getAllStorage();
        if (current.syncMeta.lastSyncMessage) {
          const nextSyncMeta = { ...current.syncMeta };
          delete nextSyncMeta.lastSyncMessage;
          await setStorage({ syncMeta: nextSyncMeta });
        }
        sendResponse({ ok: true });
        return;
      }
      case "START_SESSION": {
        const current = await getAllStorage();
        if (!current.auth) {
          sendResponse({
            ok: false,
            reason: "Please sign up or sign in to use Echo.",
          });
          return;
        }
        clearPendingTimers();
        const session = await startSession({
          task: message.task,
          durationMin: message.durationMin,
          language: message.language,
        });
        scheduleEvaluation();
        sendResponse({ ok: true, session });
        return;
      }
      case "END_SESSION": {
        clearPendingTimers();
        await endSession();
        sendResponse({ ok: true });
        return;
      }
      case "TAKE_BREAK": {
        clearPendingTimers();
        const res = await takeBreak();
        sendResponse(res);
        return;
      }
      case "CALL_ANSWERED": {
        await handleCallAnswered(message.callId);
        sendResponse({ ok: true });
        return;
      }
      case "CALL_DECLINED": {
        await handleCallDeclined(message.callId);
        sendResponse({ ok: true });
        return;
      }
      case "CALL_BREAK": {
        const res = await takeBreak();
        sendResponse(res);
        return;
      }
      case "CALL_PHASE": {
        const state = await getAllStorage();
        const call = state.activeCall;
        if (call && call.id === message.callId) {
          const isAllowedClientForward =
            (call.phase === "SPEAKING" && message.phase === "LISTENING") ||
            ((call.phase === "SPEAKING" || call.phase === "LISTENING") &&
              message.phase === "JUDGING");
          if (
            !isAllowedClientForward ||
            !canTransitionCallPhase(call.phase, message.phase)
          ) {
            console.warn(
              `[echo] Ignoring invalid CALL_PHASE transition ${call.phase} -> ${message.phase} for ${call.id}`
            );
            sendResponse({ ok: false, error: "Invalid phase transition" });
            return;
          }

          if (message.phase === "LISTENING") {
            const answerDeadlineAt = Date.now() + CONFIG.answerTimeoutMs;
            await chrome.alarms.create(CONFIG.alarms.answerTimeout, { when: answerDeadlineAt });
            await setStorage({
              activeCall: { ...call, phase: message.phase, answerDeadlineAt },
            });
          } else {
            await chrome.alarms.clear(CONFIG.alarms.answerTimeout);
            await setStorage({
              activeCall: { ...call, phase: message.phase, answerDeadlineAt: undefined },
            });
          }
        }
        sendResponse({ ok: true });
        return;
      }
      case "CALL_JUDGE_RESULT": {
        await handleCallJudgeResult({
          callId: message.callId,
          transcript: message.transcript,
          verdict: message.verdict,
          repeated: message.repeated,
          needsRepeat: message.needsRepeat,
          rateLimited: message.rateLimited,
          reply: message.reply,
          analysis: message.analysis,
        });
        sendResponse({ ok: true });
        return;
      }
      case "CALL_REPLY_FINISHED": {
        const closeAt = await markRejectReplyFinished(message.callId);
        sendResponse({ ok: true, closeAt });
        return;
      }
      case "CALL_FINISH_ACCEPT": {
        await finishAcceptCall(message.callId);
        scheduleEvaluation();
        sendResponse({ ok: true });
        return;
      }
      case "CALL_EXECUTE_REJECT": {
        await executeRejectClose(message.callId);
        scheduleEvaluation();
        sendResponse({ ok: true });
        return;
      }
      case "DISMISS_CELEBRATION": {
        await dismissCelebration();
        sendResponse({ ok: true });
        return;
      }
      case "VOICE_UPDATED": {
        const current = (await getAllStorage()).profile;
        await pushVoiceProfileToSync(current);
        sendResponse({ ok: true });
        return;
      }
      case "VOICE_DELETED": {
        let nextProfile: Profile = {};
        if (message.onlyClone) {
          const current = (await getAllStorage()).profile;
          const next = { ...current };
          delete next.voiceId;
          delete next.consentAt;
          delete next.pendingDeleteVoiceId;
          nextProfile = next;
          await saveProfile(next);
          if (!hasConfiguredVoice(next)) {
            clearPendingTimers();
            await endSession();
          }
        } else {
          clearPendingTimers();
          await saveProfile({});
          await endSession();
        }
        await pushVoiceProfileToSync(nextProfile);
        sendResponse({ ok: true });
        return;
      }
      case "VOICE_DELETE_FAILED": {
        const current = (await getAllStorage()).profile;
        const next: Profile = {
          ...current,
          voiceId: current.voiceId || message.voiceId,
          pendingDeleteVoiceId: message.voiceId,
        };
        await saveProfile(next);
        sendResponse({ ok: true });
        return;
      }
      default:
        sendResponse({ ok: false, error: "Unknown message" });
    }
  })();
  return true; // keep message channel open for async response
});
