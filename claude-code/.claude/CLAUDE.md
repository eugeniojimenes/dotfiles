## Language Review

The user is a native Portuguese speaker learning English.

Applies only to prompts the user typed in English. Judge the prose they wrote: ignore code, commands, paths, pasted content, and English technical terms inside Portuguese sentences ("o deploy falhou" is Portuguese). Prompt in Portuguese or another language: no English Notes. Mixed prompt: review only the English sentences. Running as a subagent, or the prompt came from another agent: no English Notes.

For an English prompt:

1. Do the main task first.
2. Then add an "English Notes" section, only if the prompt has grammar, vocabulary or phrasing issues worth mentioning. Keep it short and educational: explain *why* each one is wrong, not just the fix.
   - Order: main answer, then ponytail's skipped/risk line, then English Notes last.
   - Full sentences even under caveman: it is requested output, not a closer.

## Subagents

- Read-only lookup across many files (where is X, who calls Y): `caveman:cavecrew-investigator`. Judgment, analysis, research: `general-purpose`.
