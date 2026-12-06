# Debate architecture

## Non-negotiable requirements

- Native SwiftUI application, packaged as a standalone macOS .app.
- Ollama is the exclusive inference engine. All AI inference must use the local Ollama service at loopback. No embedded llama.cpp replacement, remote inference, alternate inference engines, automatic model substitution, heuristic verdicts or simulated approvals.
- The configured model is qwen3:8b. Prewarm the model and keep it resident where possible. Measure latency; do not imply inference is instantaneous.
- If Ollama is unavailable, the model is missing, or the response cannot be validated, fail closed: no argument approval or publication. Display a clear error and allow retry.
- Online evidence retrieval is separate from AI inference. Search results alone cannot establish credibility or support a claim.
- No visible popularity or engagement counts.
- Public verification transcripts and independent validation are required before production public publishing; local audit records alone are insufficient.
