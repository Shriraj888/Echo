import type { SyncStatus } from "../lib/types";

export const SYNC_STATUS_META: Record<
  SyncStatus,
  { label: string; badgeClass: string; dotColor: string }
> = {
  local: {
    label: "Local only",
    badgeClass: "sync-pill sync-pill-local",
    dotColor: "var(--ink-40)",
  },
  syncing: {
    label: "Syncing…",
    badgeClass: "sync-pill sync-pill-syncing",
    dotColor: "var(--accent)",
  },
  synced: {
    label: "Synced",
    badgeClass: "sync-pill sync-pill-synced",
    dotColor: "var(--mocha)",
  },
  offline: {
    label: "Offline — local",
    badgeClass: "sync-pill sync-pill-warn",
    dotColor: "var(--coral)",
  },
  authPaused: {
    label: "Auth paused",
    badgeClass: "sync-pill sync-pill-warn",
    dotColor: "var(--coral)",
  },
};

export function SyncStatusPill({ status }: { status: SyncStatus }) {
  const meta = SYNC_STATUS_META[status];
  return (
    <span className={meta.badgeClass} role="status" aria-live="polite">
      <span
        className={`sync-pill-dot${status === "syncing" ? " live-dot-pulse" : ""}`}
        style={{ background: meta.dotColor }}
        aria-hidden="true"
      />
      <span>{meta.label}</span>
    </span>
  );
}
