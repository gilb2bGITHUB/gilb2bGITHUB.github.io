# SoftwareUpdateClientTelemetry.CheckForUpdates — Cross-Language Bindings

**Status:** Additive only — no schema, RLS, or process changes.
**Approved:** Master Admin `<*>` under Feature Preservation Mandate + DRIG/pp.
**Ingest endpoint:** Supabase edge function `wu-telemetry-ingest`
(MS Common Schema 4.0 generic ingest, already deployed).

## Event shape (CS 4.0 envelope)

```json
{
  "ver": "4.0",
  "name": "SoftwareUpdateClientTelemetry.CheckForUpdates",
  "time": "2026-05-20T12:34:56.000Z",
  "iKey": "<optional instrumentation key>",
  "ext": { "device": { "localId": "..." } },
  "data": {
    "callerApplicationName": "WindowsUpdate",
    "serviceGuid": "7971f918-a847-4430-9279-4a52d1efe18d",
    "scanSource": "Microsoft Update",
    "hResult": 0,
    "numApplicableUpdates": 3,
    "scanDurationMs": 1820,
    "interactive": false
  }
}
```

## Bindings

| Runtime          | File                                                          |
|------------------|---------------------------------------------------------------|
| TypeScript (web) | `src/lib/software-update-client-telemetry.ts`                 |
| Node / JS        | `src/lib/software-update-client-telemetry.js`                 |
| Python 3         | `scripts/software_update_client_telemetry.py`                 |
| Edge Function    | `supabase/functions/wu-telemetry-ingest/index.ts` (existing)  |
| IL marker        | `IL_SUCT_CHECK_FOR_UPDATES` exported from the TS binding      |

## Compliance

- No removals, renames, or behavioral changes to existing wu-telemetry pipeline.
- JWT-validated ingest preserved.
- Idempotency on `(device_local_id, correlation_vector, event_time)` preserved.
- RLS on `wu_client_telemetry_events` unchanged (append-only enforced by trigger).
