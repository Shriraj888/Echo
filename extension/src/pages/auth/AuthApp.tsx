import { useEffect, useState } from "react";
import {
  AlertIcon,
  CheckIcon,
  EchoMark,
  EyeIcon,
  EyeOffIcon,
  LogOutIcon,
  ShieldIcon,
  SyncIcon,
  UserIcon,
} from "../../components/Icons";
import { ECHO_ORB_COLORS, SignalOrb } from "../../components/SignalOrb";
import { SyncStatusPill } from "../../components/SyncStatusPill";
import { checkHealth, formatAccountLabel } from "../../lib/api";
import { CONFIG } from "../../lib/config";
import type { HealthStatus, RuntimeMessage, StorageShape } from "../../lib/types";

type AuthMode = "login" | "signup";

export type AuthAppProps = {
  embedded?: boolean;
  defaultMode?: AuthMode;
  onAuthenticated?: () => void;
};

type AuthResponse = {
  ok?: boolean;
  needsEmailConfirmation?: boolean;
  message?: string;
  reason?: string;
  status?: number;
  code?: string;
};

const PASSWORD_MIN = 6;
const PASSWORD_MAX = 128;
const DISPLAY_NAME_MAX = 80;

function getInitialMode(fallback: AuthMode = "signup"): AuthMode {
  if (typeof window === "undefined") return fallback;
  const params = new URLSearchParams(window.location.search);
  const queryMode = params.get("mode");
  if (queryMode === "login") return "login";
  if (queryMode === "signup") return "signup";
  return fallback;
}

function getInitials(displayName?: string, email?: string): string {
  const base = displayName?.trim() || email?.trim() || "E";
  const parts = base.split(/[\s._@-]+/).filter(Boolean);
  if (parts.length >= 2) {
    return `${parts[0]!.charAt(0)}${parts[1]!.charAt(0)}`.toUpperCase();
  }
  return base.slice(0, 2).toUpperCase();
}

export function AuthApp({
  embedded = false,
  defaultMode = "signup",
  onAuthenticated,
}: AuthAppProps = {}) {
  const [state, setState] = useState<Omit<StorageShape, "classifyCache"> | null>(null);
  const [health, setHealth] = useState<HealthStatus | null>(null);
  const [healthChecking, setHealthChecking] = useState(true);

  const [mode, setMode] = useState<AuthMode>(() => getInitialMode(defaultMode));
  const [email, setEmail] = useState("");
  const [password, setPassword] = useState("");
  const [displayName, setDisplayName] = useState("");
  const [showPassword, setShowPassword] = useState(false);

  const [reauthOpen, setReauthOpen] = useState(false);
  const [reauthPassword, setReauthPassword] = useState("");
  const [showReauthPassword, setShowReauthPassword] = useState(false);

  const [busy, setBusy] = useState(false);
  const [error, setError] = useState<string | null>(null);
  const [confirmationNote, setConfirmationNote] = useState<{
    email: string;
    message: string;
  } | null>(null);
  const [successNote, setSuccessNote] = useState<string | null>(null);

  async function refreshState() {
    const resp = (await chrome.runtime.sendMessage({
      type: "GET_STATE",
    } satisfies RuntimeMessage)) as Omit<StorageShape, "classifyCache"> | undefined;
    if (resp) setState(resp);
  }

  async function refreshHealth() {
    setHealthChecking(true);
    try {
      const next = await checkHealth();
      setHealth(next);
    } finally {
      setHealthChecking(false);
    }
  }

  useEffect(() => {
    void refreshState().catch((err) => {
      setError(err instanceof Error ? err.message : "Could not load extension state.");
    });
    void refreshHealth();

    const onChanged = (
      changes: Record<string, chrome.storage.StorageChange>,
      areaName: string
    ) => {
      if (areaName !== "local") return;
      const keys = Object.keys(changes);
      if (keys.length === 0 || keys.every((k) => k === "classifyCache")) return;
      void refreshState().catch(() => {});
    };

    chrome.storage.onChanged.addListener(onChanged);
    return () => {
      chrome.storage.onChanged.removeListener(onChanged);
    };
  }, []);

  function switchMode(nextMode: AuthMode) {
    if (mode === nextMode) return;
    setMode(nextMode);
    setError(null);
    setConfirmationNote(null);
    setSuccessNote(null);
  }

  function openSetup() {
    void chrome.tabs.create({ url: chrome.runtime.getURL("setup.html") });
  }

  function handleContinueLocal() {
    window.close();
  }

  const sessionActive = Boolean(state?.session);
  const auth = state?.auth ?? null;
  const syncStatus = state?.syncStatus ?? "local";
  const syncMeta = state?.syncMeta ?? {
    deviceId: "",
    revision: 0,
    settingsRevision: 0,
    serverHasActiveSession: false,
  };
  const accountsAvailable =
    health === null ? true : health.ok && health.authConfigured && health.syncConfigured;
  const serverOffline = health !== null && !health.ok;
  const serverUnconfigured =
    health !== null && health.ok && (!health.authConfigured || !health.syncConfigured);

  async function handleSubmit(e: React.FormEvent) {
    e.preventDefault();
    setError(null);
    setConfirmationNote(null);
    setSuccessNote(null);

    if (sessionActive) {
      setError("End the active session before signing in or creating an account.");
      return;
    }

    const trimmedEmail = email.trim();
    if (!trimmedEmail || !trimmedEmail.includes("@")) {
      setError("Enter a valid email address.");
      return;
    }

    if (!password) {
      setError("Enter your password.");
      return;
    }

    if (mode === "signup") {
      if (password.length < PASSWORD_MIN) {
        setError(`Password must be at least ${PASSWORD_MIN} characters.`);
        return;
      }
      if (password.length > PASSWORD_MAX) {
        setError(`Password must be at most ${PASSWORD_MAX} characters.`);
        return;
      }
    }

    setBusy(true);
    try {
      const message: RuntimeMessage =
        mode === "signup"
          ? {
              type: "AUTH_SIGNUP",
              email: trimmedEmail,
              password,
              ...(displayName.trim()
                ? { displayName: displayName.trim().slice(0, DISPLAY_NAME_MAX) }
                : {}),
            }
          : {
              type: "AUTH_LOGIN",
              email: trimmedEmail,
              password,
            };

      const res = (await chrome.runtime.sendMessage(message)) as AuthResponse | undefined;
      if (!res) {
        setError("No response from background worker. Please try again.");
        return;
      }

      if (res.ok === false) {
        if (res.code === "ACCOUNTS_UNAVAILABLE" || res.status === 503) {
          setError("Accounts are unavailable on this server right now. Echo still works locally.");
        } else {
          setError(
            res.reason ||
              (mode === "signup" ? "Could not create account." : "Could not sign in.")
          );
        }
        return;
      }

      // Clear password field on success and on 202 email confirmation.
      setPassword("");
      setShowPassword(false);

      if (res.needsEmailConfirmation) {
        setConfirmationNote({
          email: trimmedEmail,
          message:
            res.message ||
            "Check your email to confirm your account, then sign in here.",
        });
        return;
      }

      setDisplayName("");
      setSuccessNote(
        mode === "signup"
          ? "Account created and synced."
          : "Signed in and synced."
      );
      await refreshState();
      onAuthenticated?.();
    } catch (err) {
      setError(
        err instanceof Error
          ? err.message
          : mode === "signup"
            ? "Could not create account."
            : "Could not sign in."
      );
    } finally {
      setBusy(false);
    }
  }

  async function handleReauth(e: React.FormEvent) {
    e.preventDefault();
    if (!auth) return;
    setError(null);
    setSuccessNote(null);

    if (sessionActive) {
      setError("End the active session to sign in again and resume sync.");
      return;
    }
    if (!reauthPassword) {
      setError("Enter your password to resume sync.");
      return;
    }

    setBusy(true);
    try {
      const res = (await chrome.runtime.sendMessage({
        type: "AUTH_LOGIN",
        email: auth.user.email,
        password: reauthPassword,
      } satisfies RuntimeMessage)) as AuthResponse | undefined;
      if (!res || res.ok === false) {
        setError(res?.reason || "Could not sign in again.");
        return;
      }
      setReauthPassword("");
      setShowReauthPassword(false);
      setReauthOpen(false);
      setSuccessNote("Session restored — sync resumed.");
      await refreshState();
    } catch (err) {
      setError(err instanceof Error ? err.message : "Could not sign in again.");
    } finally {
      setBusy(false);
    }
  }

  async function handleSyncNow() {
    setError(null);
    setSuccessNote(null);
    setBusy(true);
    try {
      const res = (await chrome.runtime.sendMessage({
        type: "SYNC_NOW",
      } satisfies RuntimeMessage)) as { ok?: boolean; reason?: string } | undefined;
      if (res?.ok === false && res.reason) {
        setError(res.reason);
      } else if (res?.ok) {
        setSuccessNote("Account state is up to date.");
      }
      await refreshState();
    } catch (err) {
      setError(err instanceof Error ? err.message : "Could not sync right now.");
    } finally {
      setBusy(false);
    }
  }

  async function handleSignOut() {
    setError(null);
    setSuccessNote(null);
    if (sessionActive) {
      setError("End the active session before signing out.");
      return;
    }
    setBusy(true);
    try {
      const res = (await chrome.runtime.sendMessage({
        type: "AUTH_LOGOUT",
      } satisfies RuntimeMessage)) as { ok?: boolean; reason?: string } | undefined;
      if (!res || res.ok === false) {
        setError(res?.reason || "Could not sign out.");
        return;
      }
      setReauthOpen(false);
      setReauthPassword("");
      setPassword("");
      setSuccessNote("Signed out on this browser. Other devices stay signed in.");
      await refreshState();
    } catch (err) {
      setError(err instanceof Error ? err.message : "Could not sign out.");
    } finally {
      setBusy(false);
    }
  }

  if (!state) {
    return (
      <main className={`auth-shell auth-shell-loading${embedded ? " auth-shell-embedded" : ""}`}>
        <span className="brand-mark" style={{ width: 52, height: 52 }}>
          <EchoMark size={52} />
        </span>
      </main>
    );
  }

  const orbColors =
    syncStatus === "synced"
      ? ECHO_ORB_COLORS.accept
      : syncStatus === "offline" || syncStatus === "authPaused"
        ? ECHO_ORB_COLORS.speaking
        : ECHO_ORB_COLORS.default;

  const formDisabled = busy || sessionActive || serverUnconfigured || serverOffline;

  return (
    <main className={`auth-shell enter-rise${embedded ? " auth-shell-embedded" : ""}`}>
      <header className="auth-top">
        <div className="brand-row">
          <span className="brand-mark">
            <EchoMark size={38} />
          </span>
          <span className="brand-word">Echo</span>
        </div>
        <SyncStatusPill status={syncStatus} />
      </header>

      <section className="auth-hero">
        <SignalOrb
          state={busy || syncStatus === "syncing" ? "thinking" : "idle"}
          level={busy || syncStatus === "syncing" ? 0.34 : 0.14}
          size={68}
          color={orbColors.color}
          highlight={orbColors.highlight}
          ariaLabel="Echo account status"
        />
        <h1 className="auth-title">
          {auth
            ? syncStatus === "authPaused"
              ? "Sign in again to sync"
              : "Account connected"
            : mode === "login"
              ? "Welcome back"
              : "Create your Echo account"}
        </h1>
        <p className="auth-subtitle">
          {auth
            ? "Your voice, language, and session recaps sync across Chrome, Windows, and Android."
            : mode === "login"
              ? "Sign in to sync your voice settings and session recaps across devices."
              : "One account keeps Echo in step across your browser and devices."}
        </p>
      </section>

      <section className="card auth-card" aria-label={auth ? "Account settings" : "Authentication"}>
        {healthChecking && !health && (
          <div className="status-note small auth-banner" role="status">
            <span className="spinner-inline" aria-hidden="true" />
            <span>Checking Echo server status… Render free tier may take a moment to wake.</span>
          </div>
        )}

        {serverOffline && (
          <div className="status-note status-note-coral small auth-banner" role="alert">
            <AlertIcon size={14} />
            <div className="auth-banner-body">
              <span>
                Couldn&apos;t reach <code>{CONFIG.apiBaseUrl}</code>. Echo still works in local-only mode.
              </span>
              <button
                type="button"
                className="btn-ghost-wash auth-inline-btn"
                disabled={healthChecking}
                onClick={() => void refreshHealth()}
              >
                {healthChecking ? "Checking…" : "Retry"}
              </button>
            </div>
          </div>
        )}

        {serverUnconfigured && (
          <div className="status-note small auth-banner" role="status">
            <AlertIcon size={14} />
            <span>
              Accounts unavailable on server — <code>backend-echo</code> doesn&apos;t have Supabase Auth
              and Sync configured yet. You can continue using Echo locally.
            </span>
          </div>
        )}

        {auth ? (
          <div className="stack-md">
            <div className="auth-profile-row">
              <span className="auth-avatar" aria-hidden="true">
                {getInitials(auth.user.displayName, auth.user.email)}
              </span>
              <div className="auth-profile-meta">
                <div className="auth-profile-name" title={formatAccountLabel(auth.user)}>
                  {formatAccountLabel(auth.user)}
                </div>
                <div className="auth-profile-sub tabular">
                  <span>{syncMeta.deviceId || "Pending device ID"}</span>
                  <span className="pop2-meta-dot" aria-hidden="true" />
                  <span>Rev {syncMeta.revision}</span>
                  <span className="pop2-meta-dot" aria-hidden="true" />
                  <span>Settings {syncMeta.settingsRevision}</span>
                </div>
              </div>
            </div>

            {syncMeta.lastSyncMessage && (
              <div className="status-note status-note-coral small" role="alert">
                <AlertIcon size={14} />
                <span>{syncMeta.lastSyncMessage}</span>
              </div>
            )}

            {syncStatus === "authPaused" && (
              <div className="auth-reauth-box">
                {sessionActive ? (
                  <p className="small" style={{ margin: 0, color: "var(--vermillion-text)" }}>
                    End the active session to sign in again and resume sync.
                  </p>
                ) : !reauthOpen ? (
                  <div className="auth-reauth-prompt">
                    <span className="small muted">Your session expired on this device.</span>
                    <button
                      type="button"
                      className="btn-primary auth-compact-btn"
                      onClick={() => {
                        setError(null);
                        setReauthOpen(true);
                      }}
                    >
                      Sign in again
                    </button>
                  </div>
                ) : (
                  <form className="stack-sm" onSubmit={(e) => void handleReauth(e)} noValidate>
                    <label className="auth-label" htmlFor="auth-reauth-email">
                      Email
                    </label>
                    <input
                      id="auth-reauth-email"
                      type="email"
                      className="input"
                      value={auth.user.email}
                      readOnly
                      aria-readonly="true"
                    />

                    <label className="auth-label" htmlFor="auth-reauth-password">
                      Password
                    </label>
                    <div className="auth-password-wrap">
                      <input
                        id="auth-reauth-password"
                        type={showReauthPassword ? "text" : "password"}
                        className="input auth-password-input"
                        autoComplete="current-password"
                        placeholder="Enter your password"
                        value={reauthPassword}
                        onChange={(e) => setReauthPassword(e.target.value)}
                        disabled={busy}
                        autoFocus
                      />
                      <button
                        type="button"
                        className="auth-eye-btn"
                        aria-label={showReauthPassword ? "Hide password" : "Show password"}
                        aria-pressed={showReauthPassword}
                        onClick={() => setShowReauthPassword((v) => !v)}
                      >
                        {showReauthPassword ? <EyeOffIcon size={15} /> : <EyeIcon size={15} />}
                      </button>
                    </div>

                    <div className="row-gap" style={{ justifyContent: "flex-end", marginTop: 4 }}>
                      <button
                        type="button"
                        className="btn-ghost-wash"
                        disabled={busy}
                        onClick={() => {
                          setReauthOpen(false);
                          setReauthPassword("");
                        }}
                      >
                        Cancel
                      </button>
                      <button
                        type="submit"
                        className="popup-cta-dark auth-compact-btn"
                        disabled={busy || !reauthPassword}
                      >
                        {busy && <span className="spinner-inline" aria-hidden="true" />}
                        {busy ? "Signing in…" : "Resume sync"}
                      </button>
                    </div>
                  </form>
                )}
              </div>
            )}

            {sessionActive && (
              <div className="notice-box small">
                Active session in progress — signing out and account switching are locked until your session ends.
              </div>
            )}

            {error && (
              <div className="status-note status-note-coral small" role="alert">
                <AlertIcon size={14} />
                <span>{error}</span>
              </div>
            )}

            {successNote && (
              <div className="status-note status-note-safe small" role="status">
                <CheckIcon size={14} />
                <span>{successNote}</span>
              </div>
            )}

            <div className="auth-action-grid">
              <button
                type="button"
                className="popup-secondary-cream"
                disabled={busy || syncStatus === "syncing" || syncStatus === "authPaused"}
                onClick={() => void handleSyncNow()}
              >
                <SyncIcon
                  size={14}
                  className={syncStatus === "syncing" ? "auth-spin" : undefined}
                />
                {syncStatus === "syncing" ? "Syncing…" : "Sync now"}
              </button>

              <button
                type="button"
                className="btn-outlined"
                disabled={busy || sessionActive}
                onClick={() => void handleSignOut()}
              >
                <LogOutIcon size={14} />
                Sign out
              </button>
            </div>

            <p className="auth-privacy-note">
              <ShieldIcon size={13} />
              <span>
                Signing out only disconnects this Chrome browser — Windows and Android stay signed in.
              </span>
            </p>
          </div>
        ) : (
          <div className="stack-md">
            <div className="auth-toggle" role="tablist" aria-label="Account mode">
              <button
                type="button"
                role="tab"
                aria-selected={mode === "login"}
                className="auth-toggle-btn"
                data-active={mode === "login" ? "true" : "false"}
                onClick={() => switchMode("login")}
              >
                Sign in
              </button>
              <button
                type="button"
                role="tab"
                aria-selected={mode === "signup"}
                className="auth-toggle-btn"
                data-active={mode === "signup" ? "true" : "false"}
                onClick={() => switchMode("signup")}
              >
                Create account
              </button>
            </div>

            {sessionActive && (
              <div className="notice-box small" role="status">
                End the active session before signing in or creating an account.
              </div>
            )}

            {confirmationNote && (
              <div className="status-note status-note-safe small auth-banner" role="status">
                <CheckIcon size={14} />
                <div className="auth-banner-body">
                  <span>
                    {confirmationNote.message} <strong>({confirmationNote.email})</strong>
                  </span>
                  <button
                    type="button"
                    className="btn-ghost-wash auth-inline-btn"
                    onClick={() => switchMode("login")}
                  >
                    Sign in
                  </button>
                </div>
              </div>
            )}

            <form className="stack-sm" onSubmit={(e) => void handleSubmit(e)} noValidate>
              {mode === "signup" && (
                <div className="auth-field">
                  <label className="auth-label" htmlFor="auth-display-name">
                    Display name <span className="dim">(optional)</span>
                  </label>
                  <div className="auth-input-wrap">
                    <span className="auth-input-icon" aria-hidden="true">
                      <UserIcon size={14} />
                    </span>
                    <input
                      id="auth-display-name"
                      type="text"
                      className="input auth-input-with-icon"
                      placeholder="How Echo greets you"
                      maxLength={DISPLAY_NAME_MAX}
                      autoComplete="name"
                      value={displayName}
                      onChange={(e) => setDisplayName(e.target.value)}
                      disabled={formDisabled}
                    />
                  </div>
                </div>
              )}

              <div className="auth-field">
                <label className="auth-label" htmlFor="auth-email">
                  Email
                </label>
                <input
                  id="auth-email"
                  type="email"
                  className="input"
                  placeholder="you@example.com"
                  autoComplete="email"
                  inputMode="email"
                  required
                  value={email}
                  onChange={(e) => setEmail(e.target.value)}
                  disabled={formDisabled}
                />
              </div>

              <div className="auth-field">
                <label className="auth-label" htmlFor="auth-password">
                  Password
                  {mode === "signup" && (
                    <span className="dim"> ({PASSWORD_MIN}–{PASSWORD_MAX} chars)</span>
                  )}
                </label>
                <div className="auth-password-wrap">
                  <input
                    id="auth-password"
                    type={showPassword ? "text" : "password"}
                    className="input auth-password-input"
                    placeholder={mode === "signup" ? "Create a password" : "Enter your password"}
                    autoComplete={mode === "signup" ? "new-password" : "current-password"}
                    minLength={mode === "signup" ? PASSWORD_MIN : undefined}
                    maxLength={PASSWORD_MAX}
                    required
                    value={password}
                    onChange={(e) => setPassword(e.target.value)}
                    disabled={formDisabled}
                  />
                  <button
                    type="button"
                    className="auth-eye-btn"
                    aria-label={showPassword ? "Hide password" : "Show password"}
                    aria-pressed={showPassword}
                    disabled={formDisabled}
                    onClick={() => setShowPassword((v) => !v)}
                  >
                    {showPassword ? <EyeOffIcon size={15} /> : <EyeIcon size={15} />}
                  </button>
                </div>
              </div>

              {error && (
                <div className="status-note status-note-coral small" role="alert">
                  <AlertIcon size={14} />
                  <span>{error}</span>
                </div>
              )}

              {successNote && (
                <div className="status-note status-note-safe small" role="status">
                  <CheckIcon size={14} />
                  <span>{successNote}</span>
                </div>
              )}

              <button
                type="submit"
                className="popup-cta-dark auth-submit-btn"
                disabled={formDisabled || !accountsAvailable}
              >
                {busy && <span className="spinner-inline" aria-hidden="true" />}
                {busy
                  ? mode === "signup"
                    ? "Creating account…"
                    : "Signing in…"
                  : mode === "signup"
                    ? "Create account"
                    : "Sign in"}
              </button>
            </form>

            <p className="auth-privacy-note">
              <ShieldIcon size={13} />
              <span>
                Sign up or sign in to access Echo and sync settings across devices. Raw audio is never synced.
              </span>
            </p>
          </div>
        )}
      </section>

      {auth && (
        <footer className="auth-footer">
          <button type="button" className="pop2-footer-btn" onClick={openSetup}>
            Setup voice
          </button>
          <span className="pop2-footer-sep" aria-hidden="true" />
          <button type="button" className="pop2-footer-btn" onClick={handleContinueLocal}>
            Close tab
          </button>
        </footer>
      )}
    </main>
  );
}
