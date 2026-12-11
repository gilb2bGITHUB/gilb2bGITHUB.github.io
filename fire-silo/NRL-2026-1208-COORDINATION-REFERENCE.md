# NRL-2026-1208-COORD-REF — Coordination and tuning reference

Version 2026-12-08.1. Measured 8 December 2026, about 20:50 UTC. A later run can differ.
Reference and advice only (weight at most 0.5). It grants no access, starts no call and moves no route.

## What was measured
- 21 backend services: all answered. First answer after resting 0.7–3.6 s, then 60–140 ms.
- 24 checks at once: all answered, about 83–97 per second.
- PC tunnel: online, Ollama 0.40.10, 22 models installed.
- PC models once loaded: llama3.2 about 100 tokens per second, qwen2.5:7b about 50, glm4:9b about 27.
  First load 7–11 s. glm4:9b failed once while models were swapping, then answered.
- Hosted through the PC: Nemotron 3 Ultra and GLM 5.3 answered; a 40-token limit cut their text off.
- NVIDIA hosted models: list answered, 32 listed; none was asked a question.
- Not ready: web search service (saved address not valid); PC resource tunnel and cloud render host (not registered).

## Lessons (instructive references for the System Orchestrator)
1. Awake is not ready: use a service only after its own status says ready for this caller.
2. Check a slow first answer once more; rank on the quick repeat and report the wake-up delay apart.
3. After a real failed use, leave the service out for 2 minutes, doubling to 10, until a real success.
4. Keep the current route unless another is clearly faster (20% and 25 ms).
5. Carry the ranked fallback order with every pick.
6. Run status checks at most four at a time, one run at a time.
7. Expect 7–11 s on a PC model's first load; retry once if a model fails during a swap.
8. Give hosted thinking models a larger reply limit.
9. Listed or registered is not proof of working; say measured only for what was measured.

## Where this reference is kept
- System Orchestrator advisory channel, Core Logic, Internal Language, Deep ML: by reference at start, and totals after each check.
- Ai Swami Jr memory: one summary line and one line per lesson, once per version.
- This device: one overwritten copy.
- Backend memory: the Master Admin's own reference store, one row per version.
- Code: `src/lib/coordination-reference-record.ts`. Page: `/load-balancer`.

## Limits
It does not pool computing power across devices. It changes no sign-in, limit or charge.
It is not model training.
