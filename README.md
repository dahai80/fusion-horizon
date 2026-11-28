# fusion-horizon

Hours-scale orchestration durability benchmark: 25-step tasks, five fault
classes, strict evidence-anchored scoring, and a compiled-workflow flywheel
(explore once → distill conditions → align vocabulary → replay statically)
that achieves **1.00 success on 200 held-out tasks at 0–264 tokens per task,
versus 0.60 ± 0.00 for free-order LLM orchestration at ~100× the token
cost**.

> Status: pre-release staging. Numbers are reproducible from the artifacts in
> `results/`; the public claim is gated on publication (see
> `docs/2026-11-28-fusion-horizon-transfer-playbook.md` §9 for the checklist).

## Why

Free-order LLM agents collapse on long horizons: on 25-step tasks with
injected faults, a 32B model succeeds 62.5% at ~24k tokens per task and a 4B
model never terminates (0% at ~31k tokens). Capability ordering by model size
**flips with horizon length** — at ~8 steps structure beats intelligence
(small model wins), at 25 steps only planning survives. Compiled workflows
sidestep the regime entirely: conditions distilled from one successful
exploration replay statically with 1–2 repair calls.

No public benchmark we are aware of injects mid-run faults and scores
recovery over a long horizon. fusion-horizon fills that lane.

## Layout

```
horizon/
  harness.py           arms: static / static_repair / degrade / dynamic /
                       compiled replay; provider-agnostic chat (any
                       OpenAI-compatible endpoint via HORIZON_LLM_BASE +
                       HORIZON_LLM_API_KEY, default fusion-mlx)
  tasks.py             task family generator: 8 templates x 25 steps x 5
                       fault classes, seeded (structure / fault / vocabulary)
  plan_integrity.py    alignment bijection + vocabulary coverage validators
  validate_adapter.py  proof the chat path is OpenAI-endpoint-agnostic
  distill_v7.py        condition distillation + vocabulary alignment
results/               per-version results JSON + run logs (v1–v14)
docs/                  technical report (transfer playbook, claim checklist)
```

## Headline results

| claim | number | artifact |
|---|---|---|
| structure axis (20 unseen structures × 5 held-out) | 100/100 strict, 78–208 tok/task | `results/results_v8.json` |
| fault-seed axis (20 × 10 fresh seeds) | 200/200 strict, 0 alignment failures | `results/results_v9.json` |
| dynamic comparator, 5 repeats (temp 0) | identical [3,3,3,3,3] — pass@1 = pass@5 = 0.60 | `results/results_v10.json` |
| real production vocabulary (24 nodes) | 10/10 strict, bijective alignment | `results/results_v11.json` |
| real workflow engine, end-to-end | replay 2/2 byte-verified, zero adaptation | `results/results_v13.json` |
| crash recovery (kernel receipts) | 9/9 replayed, 0 re-executed, wasted work 0.0 | resume arm (report §3) |

## Running

```bash
# any OpenAI-compatible endpoint; defaults to fusion-mlx on :11434
export HORIZON_LLM_BASE=http://localhost:11434/v1
export HORIZON_LLM_API_KEY=...

python validate_adapter.py     # proves the endpoint path works (real calls)
python harness.py              # static floor, deterministic
python distill_v7.py           # distillation + alignment flywheel
```

Models: `mlx-community/Qwen3.5-4B-MLX-4bit`, `mlx-community/Qwen3-32B-4bit`
(download via `https://hf-mirror.com`). Cross-model-family reruns need only
the two env vars above.

## Scoring

Two predicates exist; **all claim-bearing numbers use the strict predicate**:

- *lenient* (historical): final-payload well-formedness — shown
  false-positive-prone (a plan executing zero real tools scores 5/5)
- *strict* (default): final compose must be grounded in ≥1 real upstream
  tool output AND score above the initial chain; errors and unscored drift
  payloads are not evidence

`plan_integrity.py` adds structural validation the output predicate cannot
do: an alignment remap must be injective, and the aligned plan must cover
the target vocabulary. Non-injective alignments fail loudly instead of
silently replaying 3 tools 18 times.

## Honest limits

1. v4–v11 run a simulated tool layer (scored payloads); v12–v14 validate the
   real-engine path (linear + DAG, zero adaptation), but the 200/200 matrix
   is synthetic-payload based.
2. The validator enforces bijection, not semantic correctness — a wrong but
   injective mapping still passes.
3. Single hardware (Apple Silicon MLX) and model family (Qwen). Reruns on
   other providers are enabled but not yet measured.
4. Exploration cost (~24k tokens) is paid once per family and distilled
   away; ongoing-cost claims are per replayed task.

Full analysis, transfer matrix, and threats to validity:
`docs/2026-11-28-fusion-horizon-transfer-playbook.md`.

Proposal to bring fault-injected, recovery-scored tasks to the Terminal-Bench
ecosystem: [harbor-framework/terminal-bench-1#1481](https://github.com/harbor-framework/terminal-bench-1/issues/1481),
with two exemplar tasks ported into TB format as
[PR #1482](https://github.com/harbor-framework/terminal-bench-1/pull/1482)
(`flaky-api-pipeline`, `crash-resume-checkpoint` — both deterministic,
pytest-graded with evidence-anchored verifiers).
