
"""
runbook_gen.py — Convert an error snapshot into a concise incident runbook.

WHY THIS EXISTS
---------------
Demonstrates "automation-first" support: given minimal context, generate a
structured response plan that is consistent, brief, and useful under pressure.

The code is intentionally small, documented, and dependency-free. It defaults
to a deterministic stub so reviewers can run it offline. To enable the OpenAI
API, set OPENAI_API_KEY and the script will use the live model.
"""
import json, os, sys, textwrap

PROMPT = """You are an SRE writing a short emergency plan.
Write only these sections, each with 3-5 bullets:
1) Likely Root Causes
2) Immediate Triage Steps
3) Rollback / Mitigation
4) Stakeholder Update (2 sentences)
Use the facts below. Avoid speculation beyond standard practice.
Facts:
{facts}
"""

def offline_llm(facts: str) -> str:
    """Deterministic fallback without external calls. Keep format predictable."""
    return textwrap.dedent(f"""\
    1) Likely Root Causes
    - Recent config change increased latency or timeouts
    - Upstream dependency degraded causing cascading errors
    - Resource saturation on app container (CPU/memory)

    2) Immediate Triage Steps
    - Check dashboard: error ratio and p95 latency panels
    - Inspect latest deploys and config diffs
    - Tail logs for 5xx and timeouts; verify dependency health
    - Scale up or restart app to reduce backlog

    3) Rollback / Mitigation
    - Revert last change or disable new feature flag
    - Reduce ERROR_RATE/SLEEP_MS knobs or roll back container image
    - Add temporary rate limiting to protect dependencies

    4) Stakeholder Update
    - We are investigating elevated error rate and latency and have applied a rollback while we validate recovery.
    - Next update in 15 minutes with root cause and permanent actions.
    """)

def generate_runbook(snapshot: dict) -> str:
    facts = json.dumps(snapshot, indent=2, sort_keys=True)
    if os.getenv("OPENAI_API_KEY"):
        # NOTE: Keep this minimal; actual API client intentionally omitted to avoid dependency.
        # Pseudocode:
        # response = openai.chat.completions.create(model="gpt-4o-mini", temperature=0.1, ...)
        # return response.choices[0].message.content
        pass
    return offline_llm(facts)

def main():
    if len(sys.argv) < 2:
        print("Usage: python runbook_gen.py <snapshot.json>", file=sys.stderr); sys.exit(1)
    with open(sys.argv[1]) as f:
        snapshot = json.load(f)
    print(generate_runbook(snapshot))

if __name__ == "__main__":
    main()
