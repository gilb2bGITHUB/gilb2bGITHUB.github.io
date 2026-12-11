# NRL-2026-0623 — Blank UI Ongoing Incident Note

## Status

The published site repeatedly presented a first-paint shell without the hydrated React interface because a production vendor chunk evaluated React-dependent packages before the React export was initialized.

## Corrective action

The Vite manual chunk guard now keeps `react-reconciler`, `react-use-measure`, `its-fine`, and `suspend-react` with the React chunk alongside prior React-dependent UI packages. This prevents the published vendor chunk from importing/evaluating React hooks during a circular React↔vendor load.

## Accountability note

Do not state the blank UI is resolved unless browser E2E confirms the hydrated interface paints without `useLayoutEffect`, `forwardRef`, or `createContext` page errors across five fresh loads.