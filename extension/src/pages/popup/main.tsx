import { StrictMode } from "react";
import { createRoot } from "react-dom/client";
import "../../styles/theme.css";
import { ErrorBoundary } from "../../components/ErrorBoundary";
import { PopupApp } from "./PopupApp";

createRoot(document.getElementById("root")!).render(
  <StrictMode>
    <ErrorBoundary label="the popup">
      <PopupApp />
    </ErrorBoundary>
  </StrictMode>
);
