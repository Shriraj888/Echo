import { StrictMode } from "react";
import { createRoot } from "react-dom/client";
import "../../styles/theme.css";
import { ErrorBoundary } from "../../components/ErrorBoundary";
import { SetupApp } from "./SetupApp";

createRoot(document.getElementById("root")!).render(
  <StrictMode>
    <ErrorBoundary label="setup">
      <SetupApp />
    </ErrorBoundary>
  </StrictMode>
);
