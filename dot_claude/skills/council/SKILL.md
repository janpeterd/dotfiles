---
name: council
description: Trigger this if the user says 'council'.
---

# Council

Adapted from t3dotgg/tstack `skills/council`, for the models this machine has.

Before an audit, address outstanding PR comments, fix known issues, and run
relevant checks. Give council the updated implementation; do not defer known
fixes until reviews return. If the user wants to discard the implementation
and explore new ideas, skip fixes to code being replaced.

## Members

Unless the user names others, the council is four delegates from four providers:

| Delegate | How |
| --- | --- |
| Claude Opus | Agent tool, `model: opus`, read-only brief |
| GPT 5.6 Terra (high) | `codex exec`, read-only sandbox |
| GLM 5.3 Flash | `opencode run`, `plan` agent, free tier |
| DeepSeek V4.1 Flash | `opencode run`, `plan` agent, free tier |

The last three run through `~/.claude/skills/council/council.sh`. Override them
with `COUNCIL_MEMBERS="codex:<model> opencode:opencode/<model>"` (list models
with `opencode models`). `COUNCIL_FILES="a.png b.png"` attaches screenshots or
files to every external member; give the Opus agent the same paths to Read. If a member fails or times out, report it instead of
substituting.

## Running a round

1. Write one self-contained brief to a file in the scratchpad: the request,
   the base and head (or the files), what to read, that the work is
   read-only, and for code review "end with `Score: N/10`".
2. In one message: start `council.sh <brief> <out-dir>` with
   `run_in_background: true`, and spawn the Opus agent with the same brief.
3. When both finish, read `<out-dir>/*.md` (`status` has exit codes; `*.log`
   has the full transcript of a failed member).

Collect their responses and summarize the useful findings, disagreements, and
recommended next steps. Weigh the free models' findings on their evidence;
they are weaker reviewers.

For a code review, ask each delegate for a score out of 10.
Count each full review pass as one round.
A fresh review after fixes starts a new round.

If the work ends in a pull request, put the results in the PR description.
Put this section before the model and harness line at the end:

```markdown
## Council review

Rounds: 2

| Delegate | Round 1 | Round 2 |
| --- | --- | --- |
| Claude Opus | 7/10 | 9/10 |
| GPT 5.6 Terra | 8/10 | 10/10 |
| GLM 5.3 Flash | 7/10 | 9/10 |
| DeepSeek V4.1 Flash | 7/10 | 8/10 |
```

If a delegate gives no score, write `no score`. Do not invent one.
If the PR is open, edit the description. Do not post a comment for this.
If there is no PR, put the same results in the final reply only.

If you agree with their recommendations, make the changes and request a fresh
review after. Continue this process until all delegates are satisfied with the
outcome.

Do not let repeated reviews result in scope creep. It is your job to fight to
keep scope limited.
