import { useEffect, useRef, useState } from "react";
import {
  AlertIcon,
  EchoMark,
  CheckIcon,
  CoffeeIcon,
  GlobeIcon,
  KeyboardIcon,
  MicIcon,
  PhoneIcon,
  PhoneOffIcon,
} from "../../components/Icons";
import { ECHO_ORB_COLORS, SignalOrb, type SignalOrbPhase } from "../../components/SignalOrb";
import { judgeExcuseApi } from "../../lib/api";
import { CONFIG } from "../../lib/config";
import { getAllStorage } from "../../lib/storage";
import {
  resolveVoice,
  type ActiveCall,
  type ActiveVoice,
  type Excuse,
  type RuntimeMessage,
  type SpokenLine,
} from "../../lib/types";
import { base64ToBlobUrl } from "../../lib/wav";

const EQ_WEIGHTS = [0.35, 0.62, 0.9, 1, 0.78, 0.56, 0.38];
const RING_RADIUS = 42;
const RING_CIRCUMFERENCE = 2 * Math.PI * RING_RADIUS;

export function CallApp() {
  const [call, setCall] = useState<ActiveCall | null>(null);
  const [breakAvailable, setBreakAvailable] = useState(false);
  const [voice, setVoice] = useState<ActiveVoice | null>(null);
  const [history, setHistory] = useState<Excuse[]>([]);
  const [caption, setCaption] = useState("");
  const [listenSecLeft, setListenSecLeft] = useState<number>(CONFIG.maxRecordSec);
  const [answerSecLeft, setAnswerSecLeft] = useState<number>(Math.ceil(CONFIG.answerTimeoutMs / 1000));
  const [rejectSecLeft, setRejectSecLeft] = useState<number>(CONFIG.rejectCountdownSec);
  const [level, setLevel] = useState(0);
  const [typeMode, setTypeMode] = useState(false);
  const [typedText, setTypedText] = useState("");
  const [micError, setMicError] = useState<string | null>(null);
  const [actionError, setActionError] = useState<string | null>(null);
  const [audioBlocked, setAudioBlocked] = useState(false);
  const [closeHint, setCloseHint] = useState(false);
  const [submitting, setSubmitting] = useState(false);
  const [audioPlaying, setAudioPlaying] = useState(false);
  const [rejectCountdownActive, setRejectCountdownActive] = useState(false);

  const ringAudioRef = useRef<HTMLAudioElement | null>(null);
  const voiceAudioRef = useRef<HTMLAudioElement | null>(null);
  const voiceUrlRef = useRef<string | null>(null);
  const streamRef = useRef<MediaStream | null>(null);
  const recorderRef = useRef<MediaRecorder | null>(null);
  const chunksRef = useRef<Blob[]>([]);
  const listenTimerRef = useRef<number | null>(null);
  const acceptTimeoutRef = useRef<number | null>(null);
  const closeHintTimerRef = useRef<number | null>(null);
  const rafRef = useRef<number | null>(null);
  const audioCtxRef = useRef<AudioContext | null>(null);
  const ringActionBusyRef = useRef(false);
  const rejectStartedCallIdRef = useRef<string | null>(null);
  const acceptStartedCallIdRef = useRef<string | null>(null);
  const lastPlayedKeyRef = useRef("");
  const listeningStartedKeyRef = useRef("");
  const startingListeningRef = useRef(false);
  const listenGenRef = useRef(0);
  const typeModeRef = useRef(false);
  const activeCallIdRef = useRef<string | null>(null);
  const activeCallPhaseRef = useRef<ActiveCall["phase"] | null>(null);

  typeModeRef.current = typeMode;
  activeCallIdRef.current = call?.id ?? null;
  activeCallPhaseRef.current = call?.phase ?? null;

  async function syncFromStorage() {
    const state = await getAllStorage();
    setCall(state.activeCall);
    setBreakAvailable(Boolean(state.session && !state.session.breakUsed));
    setVoice(resolveVoice(state.profile));
    setHistory(state.session?.excuses ?? []);
  }

  useEffect(() => {
    void syncFromStorage();
    const onChange = () => {
      void syncFromStorage();
    };
    chrome.storage.onChanged.addListener(onChange);
    return () => {
      chrome.storage.onChanged.removeListener(onChange);
      clearAcceptTimeout();
      if (closeHintTimerRef.current !== null) {
        window.clearTimeout(closeHintTimerRef.current);
        closeHintTimerRef.current = null;
      }
      stopRinging();
      stopVoiceAudio(false);
      cleanupRecording();
    };
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, []);

  useEffect(() => {
    setActionError(null);
    setAudioBlocked(false);
    setCloseHint(false);
    setCaption("");
    clearAcceptTimeout();
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, [call?.id]);

  useEffect(() => {
    if (!call || call.phase === "RINGING") {
      stopVoiceAudio(true);
      setAudioBlocked(false);
    }
    if (call?.phase !== "ACCEPT") {
      clearAcceptTimeout();
    }
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, [call?.id, call?.phase]);

  useEffect(() => {
    if (call?.phase === "RINGING") {
      if (!ringAudioRef.current) {
        const audio = new Audio(chrome.runtime.getURL("ring.wav"));
        audio.loop = true;
        audio.volume = 0.7;
        ringAudioRef.current = audio;
      }
      void ringAudioRef.current.play().catch(() => {
        // Autoplay blocked — visual pulse handles ringing state.
      });
    } else {
      stopRinging();
    }
  }, [call?.phase]);

  useEffect(() => {
    if (!call || call.phase !== "SPEAKING") return;
    const listenKey = `${call.id}:listen:${call.round}:${call.needsRepeat ? "r" : "p"}`;
    if (call.round === 1 && !call.needsRepeat && call.opening) {
      const key = `${call.id}:opening`;
      if (lastPlayedKeyRef.current !== key) {
        lastPlayedKeyRef.current = key;
        void playLineThenListen(call.id, call.opening, listenKey);
      }
    }
    if ((call.round === 2 || call.needsRepeat) && call.reply) {
      const key = `${call.id}:probe:${call.round}:${call.needsRepeat ? "r" : "p"}`;
      if (lastPlayedKeyRef.current !== key) {
        lastPlayedKeyRef.current = key;
        void playLineThenListen(call.id, call.reply, listenKey);
      }
    }
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, [call?.id, call?.phase, call?.opening, call?.reply, call?.round, call?.needsRepeat]);

  useEffect(() => {
    if (!call || call.phase !== "LISTENING") return;
    const listenKey = `${call.id}:listen:${call.round}:${call.needsRepeat ? "r" : "p"}`;
    if (listeningStartedKeyRef.current === listenKey) return;
    listeningStartedKeyRef.current = listenKey;

    const line = call.round === 2 || call.needsRepeat ? call.reply : call.opening;
    if (line?.text) {
      setCaption((cur) => cur || line.text);
    }

    if (!typeModeRef.current) {
      void startListening();
    }
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, [call?.id, call?.phase, call?.round, call?.needsRepeat, call?.opening, call?.reply]);

  useEffect(() => {
    if (!call || call.phase !== "LISTENING") return;
    if (!call.answerDeadlineAt) {
      setAnswerSecLeft(Math.ceil(CONFIG.answerTimeoutMs / 1000));
      return;
    }
    const deadline = call.answerDeadlineAt;
    const tick = () => {
      setAnswerSecLeft(Math.max(0, Math.ceil((deadline - Date.now()) / 1000)));
    };
    tick();
    const id = window.setInterval(tick, 250);
    return () => window.clearInterval(id);
  }, [call?.id, call?.phase, call?.round, call?.needsRepeat, call?.answerDeadlineAt]);

  useEffect(() => {
    if (!call || call.phase !== "ACCEPT" || acceptStartedCallIdRef.current === call.id) return;
    acceptStartedCallIdRef.current = call.id;
    cleanupRecording();
    let cancelled = false;
    const callId = call.id;

    const scheduleFinish = () => {
      if (cancelled) return;
      clearAcceptTimeout();
      acceptTimeoutRef.current = window.setTimeout(() => {
        acceptTimeoutRef.current = null;
        if (cancelled) return;
        void chrome.runtime
          .sendMessage({
            type: "CALL_FINISH_ACCEPT",
            callId,
          } satisfies RuntimeMessage)
          .catch(() => {});
      }, CONFIG.acceptAutoCloseMs);
    };

    if (call.reply) {
      setCaption(call.reply.text);
      void playAudioOnly(call.reply).finally(scheduleFinish);
    } else {
      scheduleFinish();
    }

    return () => {
      cancelled = true;
      clearAcceptTimeout();
      if (acceptStartedCallIdRef.current === callId) {
        acceptStartedCallIdRef.current = null;
      }
    };
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, [call?.id, call?.phase]);

  useEffect(() => {
    if (!call || call.phase !== "REJECT" || rejectStartedCallIdRef.current === call.id) return;
    rejectStartedCallIdRef.current = call.id;
    cleanupRecording();

    let cancelled = false;
    let intervalId: number | undefined;

    const getCloseAt = () =>
      typeof call.closeAt === "number" && Number.isFinite(call.closeAt)
        ? call.closeAt
        : Date.now() + CONFIG.rejectCountdownSec * 1000;

    const startCountdown = (overrideCloseAt?: number) => {
      if (cancelled) return;
      const closeAt =
        typeof overrideCloseAt === "number" && Number.isFinite(overrideCloseAt)
          ? overrideCloseAt
          : getCloseAt();
      setRejectCountdownActive(true);
      const tick = () => {
        if (cancelled) return false;
        const left = Math.max(0, Math.ceil((closeAt - Date.now()) / 1000));
        setRejectSecLeft(left);
        if (left <= 0) {
          void chrome.runtime.sendMessage({
            type: "CALL_EXECUTE_REJECT",
            callId: call.id,
          } satisfies RuntimeMessage);
          return false;
        }
        return true;
      };
      if (!tick()) return;
      intervalId = window.setInterval(() => {
        if (!tick() && intervalId !== undefined) {
          window.clearInterval(intervalId);
          intervalId = undefined;
        }
      }, 250);
    };

    const finishReplyAndStartCountdown = () => {
      if (cancelled) return;
      void chrome.runtime
        .sendMessage({
          type: "CALL_REPLY_FINISHED",
          callId: call.id,
        } satisfies RuntimeMessage)
        .then((res) => {
          const updatedCloseAt = (res as { closeAt?: number | null } | undefined)?.closeAt;
          startCountdown(
            typeof updatedCloseAt === "number"
              ? updatedCloseAt
              : Date.now() + CONFIG.rejectCountdownSec * 1000
          );
        })
        .catch(() => {
          startCountdown(Date.now() + CONFIG.rejectCountdownSec * 1000);
        });
    };

    if (call.reply?.audioB64 && !call.replyFinishedAt) {
      setCaption(call.reply.text);
      setRejectCountdownActive(false);
      setRejectSecLeft(CONFIG.rejectCountdownSec);
      void playAudioOnly(call.reply).finally(finishReplyAndStartCountdown);
    } else {
      if (call.reply) {
        setCaption(call.reply.text);
      }
      startCountdown();
    }

    return () => {
      cancelled = true;
      if (intervalId !== undefined) window.clearInterval(intervalId);
      if (rejectStartedCallIdRef.current === call.id) {
        rejectStartedCallIdRef.current = null;
      }
    };
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, [call?.id, call?.phase]);

  function clearAcceptTimeout() {
    if (acceptTimeoutRef.current !== null) {
      window.clearTimeout(acceptTimeoutRef.current);
      acceptTimeoutRef.current = null;
    }
  }

  function stopRinging() {
    if (ringAudioRef.current) {
      ringAudioRef.current.pause();
      ringAudioRef.current.currentTime = 0;
    }
  }

  function stopVoiceAudio(updateState = true) {
    if (voiceAudioRef.current) {
      voiceAudioRef.current.pause();
      voiceAudioRef.current = null;
    }
    if (voiceUrlRef.current) {
      URL.revokeObjectURL(voiceUrlRef.current);
      voiceUrlRef.current = null;
    }
    if (updateState) setAudioPlaying(false);
  }

  function cleanupRecording() {
    listenGenRef.current += 1;
    startingListeningRef.current = false;
    if (listenTimerRef.current !== null) {
      window.clearInterval(listenTimerRef.current);
      listenTimerRef.current = null;
    }
    if (rafRef.current !== null) {
      cancelAnimationFrame(rafRef.current);
      rafRef.current = null;
    }
    if (audioCtxRef.current) {
      void audioCtxRef.current.close().catch(() => {});
      audioCtxRef.current = null;
    }
    if (recorderRef.current && recorderRef.current.state !== "inactive") {
      recorderRef.current.onstop = null;
      recorderRef.current.onerror = null;
      try {
        recorderRef.current.stop();
      } catch {
        // Ignore stop errors during teardown.
      }
    }
    recorderRef.current = null;
    if (streamRef.current) {
      for (const track of streamRef.current.getTracks()) track.stop();
      streamRef.current = null;
    }
    setLevel(0);
  }

  function playAudioOnly(line: SpokenLine): Promise<void> {
    stopVoiceAudio();
    setAudioBlocked(false);
    if (!line.audioB64) {
      return Promise.resolve();
    }
    return new Promise((resolve) => {
      let settled = false;
      const done = () => {
        if (settled) return;
        settled = true;
        resolve();
      };

      let url: string;
      let audio: HTMLAudioElement;
      try {
        url = base64ToBlobUrl(line.audioB64, "audio/wav");
        voiceUrlRef.current = url;
        audio = new Audio(url);
      } catch {
        if (voiceUrlRef.current) {
          URL.revokeObjectURL(voiceUrlRef.current);
          voiceUrlRef.current = null;
        }
        setAudioPlaying(false);
        done();
        return;
      }

      voiceAudioRef.current = audio;
      audio.onplay = () => {
        setAudioBlocked(false);
        setAudioPlaying(true);
      };
      audio.onended = () => {
        setAudioPlaying(false);
        done();
      };
      audio.onerror = () => {
        setAudioPlaying(false);
        done();
      };
      try {
        void audio.play().catch(() => {
          setAudioPlaying(false);
          setAudioBlocked(true);
          done();
        });
      } catch {
        setAudioPlaying(false);
        setAudioBlocked(true);
        done();
      }
    });
  }

  async function playLineThenListen(callId: string, line: SpokenLine, listenKey: string) {
    setActionError(null);
    setCaption(line.text);
    await playAudioOnly(line);
    // Bail out if the call ended, changed, or left SPEAKING while audio played.
    if (activeCallIdRef.current !== callId || activeCallPhaseRef.current !== "SPEAKING") {
      return;
    }
    let res: { ok?: boolean; error?: string; reason?: string } | undefined;
    try {
      res = (await chrome.runtime.sendMessage({
        type: "CALL_PHASE",
        callId,
        phase: "LISTENING",
      } satisfies RuntimeMessage)) as { ok?: boolean; error?: string; reason?: string } | undefined;
    } catch {
      if (activeCallIdRef.current === callId && activeCallPhaseRef.current === "SPEAKING") {
        setActionError("Couldn't start listening — please retry or close this window.");
      }
      return;
    }
    if (!res?.ok) {
      if (activeCallIdRef.current === callId && activeCallPhaseRef.current === "SPEAKING") {
        setActionError(res?.reason || res?.error || "Couldn't switch call to listening.");
      }
      return;
    }
    if (
      !typeModeRef.current &&
      activeCallIdRef.current === callId &&
      (activeCallPhaseRef.current === "SPEAKING" || activeCallPhaseRef.current === "LISTENING")
    ) {
      listeningStartedKeyRef.current = listenKey;
      await startListening();
    }
  }

  async function startListening() {
    if (startingListeningRef.current || streamRef.current || recorderRef.current) {
      return;
    }
    const gen = ++listenGenRef.current;
    startingListeningRef.current = true;
    setMicError(null);
    chunksRef.current = [];
    setListenSecLeft(CONFIG.maxRecordSec);

    try {
      const stream = await navigator.mediaDevices.getUserMedia({ audio: true });
      if (gen !== listenGenRef.current || typeModeRef.current) {
        for (const track of stream.getTracks()) track.stop();
        return;
      }
      streamRef.current = stream;

      const ctx = new AudioContext();
      audioCtxRef.current = ctx;
      if (ctx.state === "suspended") {
        void ctx.resume().catch(() => {});
      }
      const src = ctx.createMediaStreamSource(stream);
      const analyser = ctx.createAnalyser();
      analyser.fftSize = 256;
      src.connect(analyser);
      const data = new Uint8Array(analyser.frequencyBinCount);
      const updateLevel = () => {
        analyser.getByteTimeDomainData(data);
        let sum = 0;
        for (let i = 0; i < data.length; i++) {
          const v = ((data[i] ?? 128) - 128) / 128;
          sum += v * v;
        }
        setLevel(Math.min(100, Math.round(Math.sqrt(sum / data.length) * 320)));
        rafRef.current = requestAnimationFrame(updateLevel);
      };
      updateLevel();

      let recorder: MediaRecorder;
      try {
        const mimeType =
          typeof MediaRecorder !== "undefined" &&
          typeof MediaRecorder.isTypeSupported === "function" &&
          MediaRecorder.isTypeSupported("audio/webm;codecs=opus")
            ? "audio/webm;codecs=opus"
            : undefined;
        recorder = new MediaRecorder(stream, mimeType ? { mimeType } : undefined);
        recorderRef.current = recorder;

        recorder.ondataavailable = (ev) => {
          if (ev.data.size > 0) chunksRef.current.push(ev.data);
        };
        recorder.onerror = () => {
          if (gen !== listenGenRef.current) return;
          recorder.onstop = null;
          recorder.onerror = null;
          cleanupRecording();
          setMicError("Recorder error — type your excuse below.");
          setTypeMode(true);
        };
        recorder.onstop = () => {
          const blob = new Blob(chunksRef.current, { type: recorder.mimeType || "audio/webm" });
          cleanupRecording();
          void submitExcuse({ audioBlob: blob });
        };

        recorder.start(200);
      } catch {
        if (gen !== listenGenRef.current) return;
        cleanupRecording();
        setMicError("Couldn't start recording — type your excuse below.");
        setTypeMode(true);
        return;
      }

      const deadline = Date.now() + CONFIG.maxRecordSec * 1000;
      listenTimerRef.current = window.setInterval(() => {
        const left = Math.max(0, Math.ceil((deadline - Date.now()) / 1000));
        setListenSecLeft(left);
        if (left <= 0 && recorderRef.current && recorderRef.current.state !== "inactive") {
          recorderRef.current.stop();
        }
      }, 200);
    } catch {
      if (gen !== listenGenRef.current) return;
      cleanupRecording();
      setMicError("Mic unavailable — type your excuse below.");
      setTypeMode(true);
    } finally {
      if (gen === listenGenRef.current) {
        startingListeningRef.current = false;
      }
    }
  }

  function handleDoneSpeaking() {
    if (recorderRef.current && recorderRef.current.state !== "inactive") {
      recorderRef.current.stop();
    }
  }

  function switchToTyping() {
    cleanupRecording();
    setTypeMode(true);
  }

  async function submitExcuse(payload: { audioBlob?: Blob; typedExcuse?: string }) {
    if (!call || !voice || submitting) return;
    setActionError(null);
    setSubmitting(true);

    try {
      let phaseRes: { ok?: boolean; error?: string; reason?: string } | undefined;
      try {
        phaseRes = (await chrome.runtime.sendMessage({
          type: "CALL_PHASE",
          callId: call.id,
          phase: "JUDGING",
        } satisfies RuntimeMessage)) as { ok?: boolean; error?: string; reason?: string } | undefined;
      } catch {
        setActionError("Couldn't submit your excuse — please try again.");
        return;
      }
      if (!phaseRes?.ok) {
        setActionError(
          phaseRes?.reason || phaseRes?.error || "Call is no longer waiting for an answer."
        );
        return;
      }

      const recentReplies = [
        ...history.map((h) => h.reply),
        call.opening?.text,
        call.probeQuestion,
      ].filter((r): r is string => Boolean(r && r.trim()));

      const result = await judgeExcuseApi({
        audioBlob: payload.audioBlob,
        typedExcuse: payload.typedExcuse,
        task: call.task,
        tab: call.tab,
        history,
        recentReplies,
        round: call.round,
        firstExcuse: call.round === 2 ? call.firstExcuse : undefined,
        probeQuestion: call.round === 2 ? call.probeQuestion : undefined,
        language: call.language,
        voice,
        emptyRetry: Boolean(call.emptyRetried),
      });

      setTypedText("");
      const judgeRes = (await chrome.runtime.sendMessage({
        type: "CALL_JUDGE_RESULT",
        callId: call.id,
        transcript: result.transcript,
        verdict: result.verdict,
        repeated: result.repeated,
        needsRepeat: result.needsRepeat,
        rateLimited: result.rateLimited,
        reply: result.reply,
        analysis: result.analysis,
      } satisfies RuntimeMessage)) as { ok?: boolean; error?: string; reason?: string } | undefined;
      if (judgeRes && judgeRes.ok === false) {
        setActionError(judgeRes.reason || judgeRes.error || "Couldn't record the call verdict.");
      }
    } catch {
      setActionError("Couldn't submit your excuse — please try again.");
    } finally {
      setSubmitting(false);
    }
  }

  async function handleAnswer() {
    if (!call || ringActionBusyRef.current) return;
    ringActionBusyRef.current = true;
    setActionError(null);
    stopRinging();
    try {
      const res = (await chrome.runtime.sendMessage({
        type: "CALL_ANSWERED",
        callId: call.id,
      } satisfies RuntimeMessage)) as { ok?: boolean; reason?: string; error?: string } | undefined;
      if (!res?.ok) {
        setActionError(res?.reason || res?.error || "Couldn't answer the call. Please try again.");
      }
    } catch {
      setActionError("Couldn't answer the call. Please try again.");
    } finally {
      ringActionBusyRef.current = false;
    }
  }

  async function handleDecline() {
    if (!call || ringActionBusyRef.current) return;
    ringActionBusyRef.current = true;
    setActionError(null);
    stopRinging();
    try {
      const res = (await chrome.runtime.sendMessage({
        type: "CALL_DECLINED",
        callId: call.id,
      } satisfies RuntimeMessage)) as { ok?: boolean; reason?: string; error?: string } | undefined;
      if (!res?.ok) {
        setActionError(res?.reason || res?.error || "Couldn't decline the call. Please try again.");
      }
    } catch {
      setActionError("Couldn't decline the call. Please try again.");
    } finally {
      ringActionBusyRef.current = false;
    }
  }

  async function handleBreak() {
    if (!call || ringActionBusyRef.current) return;
    ringActionBusyRef.current = true;
    setActionError(null);
    stopRinging();
    try {
      const res = (await chrome.runtime.sendMessage({
        type: "CALL_BREAK",
        callId: call.id,
      } satisfies RuntimeMessage)) as { ok?: boolean; reason?: string; error?: string } | undefined;
      if (!res?.ok) {
        setActionError(res?.reason || res?.error || "Couldn't start a break right now.");
      }
    } catch {
      setActionError("Couldn't start a break right now.");
    } finally {
      ringActionBusyRef.current = false;
    }
  }

  function handleCloseFallback() {
    window.close();
    if (closeHintTimerRef.current !== null) {
      window.clearTimeout(closeHintTimerRef.current);
    }
    closeHintTimerRef.current = window.setTimeout(() => {
      closeHintTimerRef.current = null;
      setCloseHint(true);
    }, 150);
  }

  if (!call) {
    return (
      <main className="call-shell">
        <div />
        <div className="stack-xs" style={{ alignItems: "center" }}>
          <p className="muted" style={{ margin: 0 }}>No active call.</p>
          {closeHint && (
            <p className="xs dim" style={{ margin: 0 }}>
              You can close this window safely.
            </p>
          )}
        </div>
        <button type="button" onClick={handleCloseFallback}>
          Close
        </button>
      </main>
    );
  }

  let orbState: SignalOrbPhase = "idle";
  let orbLevel: number | undefined;
  let orbColors: { color: string; highlight: string } = ECHO_ORB_COLORS.default;
  let orbIntensity = 1;
  let orbSensitivity = 1;
  let orbLabel = "Call idle";
  let phaseBadgeClass = "badge";
  let phaseBadgeText = "Incoming call";
  let frameAccent: "none" | "marigold" | "mocha" | "coral" = "marigold";

  if (call.phase === "RINGING") {
    orbState = "listening";
    orbLevel = 0.24;
    orbColors = ECHO_ORB_COLORS.listening;
    orbIntensity = 1.04;
    orbLabel = "Incoming call from future you";
    phaseBadgeClass = "badge";
    phaseBadgeText = "Incoming call";
    frameAccent = "marigold";
  } else if (call.phase === "SPEAKING") {
    orbState = "speaking";
    orbColors = ECHO_ORB_COLORS.speaking;
    orbIntensity = 1.05;
    orbLabel = "Future you is speaking";
    phaseBadgeClass = "badge";
    phaseBadgeText = "Future you";
    frameAccent = "marigold";
  } else if (call.phase === "LISTENING") {
    orbState = "listening";
    orbLevel = typeMode ? 0.14 : Math.min(1, level / 100);
    orbColors = ECHO_ORB_COLORS.listening;
    orbIntensity = 1.04;
    orbSensitivity = 1.3;
    orbLabel = typeMode ? "Waiting for your typed excuse" : "Listening to your excuse";
    phaseBadgeClass = "badge";
    phaseBadgeText = typeMode ? "Writing excuse" : "Listening";
    frameAccent = "marigold";
  } else if (call.phase === "JUDGING") {
    orbState = "thinking";
    orbColors = ECHO_ORB_COLORS.thinking;
    orbLabel = "Thinking about your excuse";
    phaseBadgeClass = "badge badge-muted";
    phaseBadgeText = "Thinking";
    frameAccent = "mocha";
  } else if (call.phase === "ACCEPT") {
    orbState = audioPlaying ? "speaking" : "idle";
    orbColors = ECHO_ORB_COLORS.accept;
    orbIntensity = 1.04;
    orbLabel = "Five minutes granted";
    phaseBadgeClass = "badge badge-mocha";
    phaseBadgeText = "5 min granted";
    frameAccent = "mocha";
  } else if (call.phase === "REJECT") {
    orbState = audioPlaying ? "speaking" : "idle";
    orbColors = ECHO_ORB_COLORS.reject;
    orbIntensity = audioPlaying ? 1.02 : 0.94;
    orbLabel = "Closing drifting tab";
    phaseBadgeClass = "badge badge-coral";
    phaseBadgeText = "Closing tab";
    frameAccent = "coral";
  }

  const fallbackCaption =
    call.round === 2 || call.needsRepeat
      ? call.reply?.text || call.opening?.text
      : call.opening?.text;

  const ringOffset =
    RING_CIRCUMFERENCE * (1 - Math.max(0, Math.min(1, rejectSecLeft / CONFIG.rejectCountdownSec)));

  return (
    <main className="call-shell" data-phase={call.phase}>
      <header className="call-header">
        <div className="brand-row" style={{ marginBottom: 2 }}>
          <span className="brand-mark" style={{ width: 34, height: 34 }}>
            <EchoMark size={34} />
          </span>
          <span className="brand-word" style={{ fontSize: 15 }}>Echo</span>
        </div>

        <span className={phaseBadgeClass}>
          {call.phase === "ACCEPT" ? (
            <CheckIcon size={12} />
          ) : call.phase === "REJECT" ? (
            <AlertIcon size={12} />
          ) : (
            <span
              className={`live-dot${call.phase === "RINGING" || call.phase === "LISTENING" ? " live-dot-pulse" : ""}`}
              aria-hidden="true"
            />
          )}
          {phaseBadgeText}
        </span>

        <h1 className="call-title">You (3 Hours From Now)</h1>

        <span className="call-host-chip" title={call.tab.host}>
          <GlobeIcon size={12} />
          {call.tab.host}
        </span>
      </header>

      <section className="call-stage">
        <div
          className="call-orb-wrap"
          data-compact={call.phase !== "RINGING" ? "true" : "false"}
        >
          {call.phase === "RINGING" && (
            <>
              <div className="orb-ring orb-ring-pulse" aria-hidden="true" />
              <div className="orb-ring orb-ring-delayed orb-ring-pulse-delayed" aria-hidden="true" />
            </>
          )}
          <div className="orb-frame-ring" data-accent={frameAccent} aria-hidden="true" />
          <SignalOrb
            state={orbState}
            level={orbLevel}
            size={call.phase === "RINGING" ? 136 : 94}
            color={orbColors.color}
            highlight={orbColors.highlight}
            intensity={orbIntensity}
            sensitivity={orbSensitivity}
            ariaLabel={orbLabel}
          />
        </div>

        {call.phase === "RINGING" && (
          <div className="call-task-card enter-rise" style={{ alignSelf: "center" }}>
            <span className="xs dim">Checking in on</span>
            <strong style={{ fontSize: 14, fontWeight: 600, color: "var(--ink)" }}>
              {call.task}
            </strong>
          </div>
        )}

        {(call.phase === "SPEAKING" || call.phase === "LISTENING") && (
          <div className="stack-xs enter-rise">
            {call.round === 2 && call.transcript && (
              <div className="xs muted" style={{ textAlign: "center", maxWidth: 310 }}>
                Heard: “{call.transcript}”
                {call.analysis?.claim ? ` · ${call.analysis.claim}` : ""}
              </div>
            )}
            <div className="caption-box" aria-live="polite">
              {caption || fallbackCaption || "Connecting…"}
            </div>
            {((call.round === 1 && !call.needsRepeat && call.opening?.fallbackVoice) ||
              ((call.round === 2 || call.needsRepeat) && call.reply?.fallbackVoice)) && (
              <div className="xs dim" style={{ textAlign: "center" }}>
                Cloned voice unavailable — using backup voice.
              </div>
            )}
            {audioBlocked && (
              <div className="xs dim" style={{ textAlign: "center" }}>
                Sound muted by browser — read captions below
              </div>
            )}
          </div>
        )}

        {call.phase === "LISTENING" && (
          <div className="call-panel stack-sm enter-rise">
            {micError && (
              <div className="status-note status-note-coral small">
                <AlertIcon size={14} />
                <span>{micError}</span>
              </div>
            )}

            {!typeMode ? (
              <>
                <div
                  className="eq-bars"
                  aria-label="Microphone level"
                  role="meter"
                  aria-valuemin={0}
                  aria-valuemax={100}
                  aria-valuenow={level}
                >
                  {EQ_WEIGHTS.map((weight, i) => {
                    const norm = Math.min(1, (level / 100) * 1.35 * weight);
                    const scaleY = 0.18 + norm * 0.82;
                    return (
                      <span
                        key={i}
                        className="eq-bar"
                        style={{
                          transform: `scaleY(${scaleY.toFixed(3)})`,
                          opacity: level > 4 ? 0.75 + norm * 0.25 : 0.28,
                          background: level > 12 ? "var(--accent)" : "var(--ink-90)",
                        }}
                      />
                    );
                  })}
                </div>

                <div className="row-between small muted tabular">
                  <span className="row-gap">
                    <MicIcon size={13} /> Speak your reason
                  </span>
                  <span>{listenSecLeft}s left</span>
                </div>

                <div className="row-gap" style={{ justifyContent: "center", marginTop: 4 }}>
                  <button type="button" className="btn-primary" style={{ minWidth: 112 }} onClick={handleDoneSpeaking}>
                    <CheckIcon size={14} />
                    Done
                  </button>
                  <button type="button" className="btn-ghost-wash" onClick={switchToTyping}>
                    <KeyboardIcon size={14} />
                    Type instead
                  </button>
                </div>
              </>
            ) : (
              <form
                className="stack-sm"
                onSubmit={(e) => {
                  e.preventDefault();
                  if (typedText.trim() && !submitting && answerSecLeft > 0) {
                    void submitExcuse({ typedExcuse: typedText.trim() });
                  }
                }}
              >
                <textarea
                  className="textarea"
                  placeholder="Why is this tab open right now?"
                  value={typedText}
                  onChange={(e) => setTypedText(e.target.value)}
                  maxLength={500}
                  autoFocus
                  style={{ minHeight: 64 }}
                />
                <div className="row-between small muted tabular">
                  <span className="row-gap">
                    <KeyboardIcon size={13} /> Type your reason
                  </span>
                  <span>{answerSecLeft}s left</span>
                </div>
                <div className="row-gap" style={{ justifyContent: "center" }}>
                  <button
                    type="submit"
                    className="btn-primary"
                    disabled={!typedText.trim() || submitting || answerSecLeft <= 0}
                  >
                    Submit excuse
                  </button>
                  {!micError && (
                    <button
                      type="button"
                      className="btn-ghost-wash"
                      onClick={() => {
                        setTypeMode(false);
                        void startListening();
                      }}
                    >
                      <MicIcon size={14} />
                      Use mic
                    </button>
                  )}
                </div>
              </form>
            )}
          </div>
        )}

        {call.phase === "JUDGING" && (
          <div className="call-panel stack-sm enter-rise" style={{ alignItems: "center" }} aria-live="polite">
            <div className="thinking-dots" aria-hidden="true">
              <span className="thinking-dot" />
              <span className="thinking-dot" />
              <span className="thinking-dot" />
            </div>
            <p className="muted serif" style={{ fontSize: 16, margin: 0 }}>
              Thinking about that…
            </p>
          </div>
        )}

        {call.phase === "ACCEPT" && (
          <div className="stack-sm enter-rise" aria-live="polite">
            <span className="badge badge-mocha" style={{ alignSelf: "center" }}>
              <CheckIcon size={12} /> 5 minutes granted
            </span>
            {call.transcript && (
              <div className="xs muted" style={{ textAlign: "center", maxWidth: 310 }}>
                Heard: “{call.transcript}”
                {call.analysis?.claim ? ` · ${call.analysis.claim}` : ""}
              </div>
            )}
            {caption && <div className="caption-box">{caption}</div>}
            {call.reply?.fallbackVoice && (
              <div className="xs dim" style={{ textAlign: "center" }}>
                Cloned voice unavailable — using backup voice.
              </div>
            )}
            {audioBlocked && (
              <div className="xs dim" style={{ textAlign: "center" }}>
                Sound muted by browser — read captions below
              </div>
            )}
          </div>
        )}

        {call.phase === "REJECT" && (
          <div className="stack-md enter-rise" aria-live="polite">
            {call.repeated && (
              <span className="badge badge-coral" style={{ alignSelf: "center" }}>
                Repeated excuse
              </span>
            )}
            {call.transcript && (
              <div className="xs muted" style={{ textAlign: "center", maxWidth: 310 }}>
                Heard: “{call.transcript}”
                {call.analysis?.claim ? ` · ${call.analysis.claim}` : ""}
              </div>
            )}
            {caption && <div className="caption-box">{caption}</div>}
            {call.reply?.fallbackVoice && (
              <div className="xs dim" style={{ textAlign: "center" }}>
                Cloned voice unavailable — using backup voice.
              </div>
            )}
            {audioBlocked && (
              <div className="xs dim" style={{ textAlign: "center" }}>
                Sound muted by browser — read captions below
              </div>
            )}
            <div className="call-panel stack-xs" style={{ alignItems: "center" }}>
              {rejectCountdownActive ? (
                <>
                  <div className="countdown-ring-wrap" aria-label={`Closing in ${rejectSecLeft} seconds`}>
                    <svg className="countdown-ring-svg" viewBox="0 0 96 96" aria-hidden="true">
                      <circle className="countdown-ring-track" cx="48" cy="48" r={RING_RADIUS} />
                      <circle
                        className="countdown-ring-fill"
                        cx="48"
                        cy="48"
                        r={RING_RADIUS}
                        strokeDasharray={RING_CIRCUMFERENCE}
                        strokeDashoffset={ringOffset}
                      />
                    </svg>
                    <span className="countdown-num">{rejectSecLeft}</span>
                  </div>
                  <div className="small muted" style={{ maxWidth: 290 }}>
                    Closing{" "}
                    <strong style={{ color: "var(--ink)" }}>
                      {call.tab.title || call.tab.host}
                    </strong>
                  </div>
                </>
              ) : (
                <div className="stack-xs" style={{ alignItems: "center", padding: "8px 0" }}>
                  <div className="thinking-dots" aria-hidden="true">
                    <span className="thinking-dot" />
                    <span className="thinking-dot" />
                    <span className="thinking-dot" />
                  </div>
                  <div className="small muted">
                    Finishing reply before closing{" "}
                    <strong style={{ color: "var(--ink)" }}>
                      {call.tab.title || call.tab.host}
                    </strong>
                  </div>
                </div>
              )}
            </div>
          </div>
        )}
      </section>

      <footer className="call-dock">
        {actionError && (
          <div className="status-note status-note-coral small" role="alert">
            <AlertIcon size={14} />
            <span>{actionError}</span>
          </div>
        )}
        {call.phase === "RINGING" ? (
          <>
            <div className="call-btn-row">
              <button
                type="button"
                className="call-action-btn btn-coral-soft"
                onClick={() => void handleDecline()}
              >
                <PhoneOffIcon size={16} />
                Decline
              </button>
              <button
                type="button"
                className="call-action-btn btn-primary"
                onClick={() => void handleAnswer()}
              >
                <PhoneIcon size={16} />
                Answer
              </button>
            </div>
            {breakAvailable && (
              <button type="button" className="btn-ghost small" onClick={() => void handleBreak()}>
                <CoffeeIcon size={14} />
                I&apos;m on a break (5 min)
              </button>
            )}
          </>
        ) : (
          <p className="xs call-dock-meta tabular" style={{ margin: 0 }}>
            {call.round === 2 ? "Follow-up round · 2 of 2" : `Call ${call.callNumber} · max ${CONFIG.maxCallsPerSession} per session`}
          </p>
        )}
      </footer>
    </main>
  );
}
