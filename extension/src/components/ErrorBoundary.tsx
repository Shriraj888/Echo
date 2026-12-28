import { Component, type ErrorInfo, type ReactNode } from "react";
import { AlertIcon } from "./Icons";

type ErrorBoundaryProps = {
  children: ReactNode;
  label?: string;
};

type ErrorBoundaryState = {
  error: Error | null;
};

/**
 * Top-level safety boundary styled to match Echo's atmospheric glass theme.
 * Prevents unexpected render errors from leaving an extension page blank.
 */
export class ErrorBoundary extends Component<ErrorBoundaryProps, ErrorBoundaryState> {
  state: ErrorBoundaryState = { error: null };

  static getDerivedStateFromError(error: Error): ErrorBoundaryState {
    return { error };
  }

  componentDidCatch(error: Error, info: ErrorInfo): void {
    console.error("[Echo] UI error boundary caught:", error, info.componentStack);
  }

  private handleReload = () => {
    window.location.reload();
  };

  render() {
    if (!this.state.error) {
      return this.props.children;
    }

    const detail = this.state.error.message?.trim();

    return (
      <main
        role="alert"
        style={{
          minHeight: "100vh",
          display: "flex",
          alignItems: "center",
          justifyContent: "center",
          padding: 20,
          background: "var(--canvas, #04080b)",
          color: "var(--ink, #f2f8fc)",
          fontFamily: "var(--font)",
        }}
      >
        <section
          style={{
            width: "100%",
            maxWidth: 340,
            display: "flex",
            flexDirection: "column",
            gap: 12,
            padding: 20,
            borderRadius: "var(--radius-card, 16px)",
            background: "var(--glass-bg, rgba(5, 18, 30, 0.38))",
            border: "1px solid var(--glass-border, rgba(214, 238, 255, 0.16))",
            boxShadow: "var(--glass-highlight), var(--shadow-elevated)",
            backdropFilter: "var(--glass-blur)",
            WebkitBackdropFilter: "var(--glass-blur)",
          }}
        >
          <div style={{ display: "flex", alignItems: "center", gap: 8 }}>
            <AlertIcon size={18} />
            <h1
              className="serif"
              style={{
                margin: 0,
                fontSize: 20,
                lineHeight: 1.2,
                color: "var(--ink, #f2f8fc)",
              }}
            >
              Something went wrong
            </h1>
          </div>

          <p
            style={{
              margin: 0,
              fontSize: 13,
              lineHeight: 1.48,
              color: "var(--ink-60, rgba(226, 241, 250, 0.72))",
            }}
          >
            {this.props.label ? `Echo ran into an unexpected issue in ${this.props.label}.` : "Echo ran into an unexpected issue."}{" "}
            Reload to continue.
          </p>

          {detail && (
            <p
              className="small"
              style={{
                margin: 0,
                padding: "8px 10px",
                borderRadius: "var(--radius-sm, 6px)",
                background: "var(--glass-bg-soft, rgba(214, 238, 255, 0.07))",
                border: "1px solid var(--ink-08, rgba(212, 236, 252, 0.1))",
                color: "var(--ink-60, rgba(226, 241, 250, 0.72))",
                wordBreak: "break-word",
              }}
            >
              {detail.length > 180 ? `${detail.slice(0, 177)}…` : detail}
            </p>
          )}

          <button
            type="button"
            className="btn-primary"
            onClick={this.handleReload}
            style={{ marginTop: 4, width: "100%" }}
          >
            Reload
          </button>
        </section>
      </main>
    );
  }
}

export default ErrorBoundary;
