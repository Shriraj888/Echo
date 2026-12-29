import { StrictMode } from "react";
import { createRoot } from "react-dom/client";
import "../../styles/theme.css";
import { ErrorBoundary } from "../../components/ErrorBoundary";
import { AuthApp } from "./AuthApp";

createRoot(document.getElementById("root")!).render(
  <StrictMode>
    <ErrorBoundary label="account">
      <AuthApp />
    </ErrorBoundary>
  </StrictMode>
);
