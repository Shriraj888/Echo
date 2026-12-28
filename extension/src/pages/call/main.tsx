import { StrictMode } from "react";
import { createRoot } from "react-dom/client";
import "../../styles/theme.css";
import { ErrorBoundary } from "../../components/ErrorBoundary";
import { CallApp } from "./CallApp";

createRoot(document.getElementById("root")!).render(
  <StrictMode>
    <ErrorBoundary label="the call screen">
      <CallApp />
    </ErrorBoundary>
  </StrictMode>
);
