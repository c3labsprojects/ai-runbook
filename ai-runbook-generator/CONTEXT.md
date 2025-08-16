
# CONTEXT for AI code assistants (e.g., Cursor)

- Preserve the prompt structure. It encodes the rubric for good incident guidance.
- Do not add external dependencies; standard library only.
- Keep outputs short and operational: hypotheses, steps, rollback, comms.
- If enabling OpenAI API, call `gpt-4o-mini` (or current equivalent) with **low temperature** for stability.
