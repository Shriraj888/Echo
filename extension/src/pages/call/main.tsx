import { StrictMode } from "react";
import { createRoot } from "react-dom/client";
import "../../styles/theme.css";
import { CallApp } from "./CallApp";

createRoot(document.getElementById("root")!).render(
  <StrictMode>
    <CallApp />
  </StrictMode>
);
