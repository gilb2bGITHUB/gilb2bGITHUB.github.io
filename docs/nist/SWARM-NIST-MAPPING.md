# Swarm Subsystem — NIST CSF 2.0 Control Mapping

Additive document. Maps swarm event-correlation tags to NIST Cybersecurity
Framework 2.0 controls used at runtime by the swarm edge functions.

| Tag | Function | NIST CSF 2.0 |
|---|---|---|
| `replicator.spawn` | swarm-replicator | ID.AM-02 (Asset inventory) |
| `replicator.cap` | swarm-replicator | DE.CM-01 (Continuous monitoring) |
| `dispatcher.gigo_block` | swarm-dispatcher | PR.DS-06 (Integrity checking) |
| `telemetry.throttle` | swarm-telemetry-tick | DE.AE-02 (Event analysis) |
| `spend_gate.blocked` | (any) | GV.RM-04 (Risk tolerance) |

All swarm event rows are append-only; the table enforces this with a trigger.
