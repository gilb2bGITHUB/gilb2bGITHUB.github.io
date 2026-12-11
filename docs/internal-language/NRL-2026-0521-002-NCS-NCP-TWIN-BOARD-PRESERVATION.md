# NRL-2026-0521-002 — NCS/NCP 2+1 + NPS Twin Board Preservation

## Creator correction

The NCS/NCP 2+1 cluster and NPS Twin Board must not disappear from the System Flow Chart, SSAE Map, desktop LKG, Safe Shell, app error fallback, or any graph-generator output.

## Protected signals

- NCS / NCP 2+1 CLUSTER ACTIVE
- NCS / NCP 2+1 SPATIAL FABRIC ACTIVE
- NCS2 #1 · Myriad X
- NCS2 #2 · Myriad X
- NCS1 · Myriad 2
- NPS Twin Board
- Intel NPS 1
- Intel NPS 2

## Mandatory behavior

All future edits touching Flow Chart, SSAE Map, desktop restart, LKG, Safe Shell, app error fallback, NCS/NCP, NPS, SRAM Pool, VDLA, CV Vision, or related graph data must preserve these signals additively unless the Master Admin explicitly approves removal.

## RLS / database note

No database write is required for this correction. Existing RLS remains unchanged and no new unauthenticated storage surface is introduced.