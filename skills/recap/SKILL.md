---
name: recap
description: This skill should be used when the user asks to "recap this work", "make a presentation of these changes", "walk me through what we did", "create a recap", "/recap", or similar requests to produce a visual slide-deck summary of recent work done in the current Claude Code session. Generates a single self-contained HTML presentation with narrative-curated slides covering the original prompt, the plan, key diffs with rationale, and optional before/after screenshots. Opens the presentation in the default browser.
---

# recap

Produce a single self-contained HTML slide deck that reviews the work done so far in the current conversation. The deck uses a clean editorial aesthetic (large serif headings, generous whitespace, subtle accent color) and is opened in the default browser immediately.

## When to activate

Activate on the slash invocation `/recap` or when the user's message contains phrases like "recap this work", "make a presentation of these changes", "walk me through what we did", "create a recap", "visual review of these changes", or similar. Also activate when the user explicitly asks for a slide deck / deck / presentation of recent work.

Do not activate for:
- General "summarize what we did" requests that want inline text, not a standalone HTML deck.
- Reviewing a specific commit or PR that wasn't worked on in this session (v1 scope is current conversation only — tell the user this explicitly and offer an inline summary instead).

## Scope (v1)

Only the **current conversation's work** is supported as a source. If the user asks to recap a commit or PR that wasn't part of this session, respond:

> This version of `/recap` only summarizes work done in the current session. For commits or PRs, I can draft an inline summary instead — want that?

## Workflow

### 1. Gather source material

Collect everything available about the session's work before drafting slides. Never fabricate material — if a source isn't present, skip it.

- **Original prompt**: the first user message in this conversation (the one that kicked off the work).
- **Plan**: glob `~/.claude/plans/*.md` for a file matching this session. If multiple match, read the most recent. Use its Context and approach sections.
- **Code changes**: run `git status` and `git diff HEAD` from the working directory. If nothing is uncommitted, also check `git log --oneline -10` for commits made during this session (distinguishable by recency and matching the work discussed).
- **New/untracked files**: include from `git status` output.
- **Session narrative**: skim the conversation for turning points — decisions made, blockers hit, alternatives considered.

If there is effectively nothing to recap (no prompt, no plan, no diffs), tell the user and stop.

### 2. Determine depth mode

The skill has two modes. Pick the right one before confirming scope.

- **Overview**: fast summary deck for a multi-part session. 3-8 slides, short rationales, grouped edits. Optimized for "what landed" reading.
- **Deep**: engineering writeup for a single focused change or debugging narrative. 8-15 slides, paragraph rationales with alternatives considered, parallel diffs shown side-by-side, full method context. Optimized for reviewing a code change as if it were a PR.

**Infer first.** Signals for **Deep** mode:
- The prompt names a specific change (e.g., "recap the loopback fix", "walk through the template engine work", "in-depth recap of X")
- The prompt uses words like "deep", "in-depth", "justify", "explain", "walk through"
- The scope is narrow: 1-3 commits, one focused bug/feature
- The diff is substantial (several files, >200 lines) and thematically coherent

Signals for **Overview** mode:
- The prompt is broad: "recap today's work", "what we did", "/recap" with no qualifier
- The scope spans many unrelated commits
- Multiple features/bugs/refactors mixed together

If it's genuinely ambiguous, ask: "Overview deck (fast summary of what landed) or deep dive (engineering writeup with alternatives considered and full diff context)?" Default answer if the user is vague: overview.

### 3. Confirm scope with the user

Before generating, state in one short message:
- The chosen depth mode (e.g., "I'll do a deep-dive deck on the loopback fix")
- What the recap will cover (e.g., "3 files changed, based on today's plan at …")
- Ask whether to include before/after screenshots (default: no)

If the user asks for screenshots, run the **Screenshot capture** subroutine before curating slides.

### 4. Curate the narrative

Decide the slide sequence per-presentation — no fixed template. Let the work dictate the narrative. Typical shapes:

- Small, focused change: title → agenda → problem → the one key diff → rationale → closing.
- Multi-part feature: title → agenda → problem → plan → diff 1 → diff 2 → diff 3 → result.
- Bugfix: title → agenda → symptom → root cause → the fix → why it won't recur.
- Refactor: title → agenda → motivation → before/after shape → key migration → invariants preserved.
- Debugging narrative (usually Deep): title → agenda → symptom → architecture context → false lead → real diagnosis → the fix → cascade/aftermath → wrap.

#### Ordering principle

Pick one ordering axis per deck and stick with it. For Deep mode, **order slides chronologically** — in the order the engineer encountered each problem — not by slide-type. Do not group all Decision slides together and all Failure/Change slides together; that reads as "here are the decisions, here are the bugs" when what the reader wants is the story of what happened.

Concretely:

- **Upfront decisions** (architecture choices made before diving in — e.g., "which runtime version do we target") go near the top, immediately after the Problem slide.
- **Reactive decisions** (choices made in response to a specific failure — e.g., "how to handle the mcrypt removal") go immediately after the failure slide that prompted them. Or combine problem + decision on one slide if both fit without crowding.
- Never alternate Decision → Failure → Decision → Failure unless each decision is actually paired with the adjacent failure. If kickers are numbered ("Failure mode 1", "Failure mode 2"), make sure the numbering reflects linear reading order, and don't number only some slide types. If Decision slides are mixed in between, either drop the numeric kickers or switch to a chapter-numbered scheme (`Chapter 3 · problem`, `Chapter 3 · decision`) so the reader sees the pairing.

#### Curation rules — Overview mode

- Cap the deck at **8 slides**. Fewer is better if the story is small.
- **Include an Agenda slide** as slide 2 if the deck has 5+ slides. Skip it for very small decks (≤4 slides) where the structure is self-evident.
- Not every changed file deserves a slide. Group related edits into one "change" beat; show the most illustrative hunk.
- Each diff slide pairs code with a **short rationale (1–2 sentences)** — **why** the change, not what.
- Diffs: show 8–15 lines including enough surrounding context to orient the reader, but stay tight.
- Write for someone skimming to understand what landed.

#### Curation rules — Deep mode

- Cap at **15 slides**. Err toward completeness, not brevity.
- **Always include an Agenda slide** as slide 2, right after the title. Preview every chapter so the reader's structure is set before they hit the first diff.
- **Do not group** substantive decisions. Each meaningful decision gets its own slide.
- Diff slides show **20–30 lines** with full method signatures and surrounding context. Someone reviewing this should be able to evaluate the change the way they would a PR.
- Rationales are **paragraph length (3–5 sentences)**. Cover three things: what the change does, *why this approach was chosen*, and what alternatives were considered or rejected.
- For parallel changes (same fix in multiple files), use the **Parallel diff slide** pattern — show all the actual diffs side-by-side on one slide, not a prose summary.
- Include a **Decision slide** for any non-obvious architectural choice (e.g., "why extend the flag vs. add a new constant", "why regex vs. parser", "why `is_string()` vs. instanceof"). Name alternatives considered and explain the tradeoff.
- Include a **False lead slide** if the debugging path had a meaningful dead end — what looked like the fix, why it seemed to work, how the illusion broke. These are the most valuable slides for future readers.
- Write for someone reviewing the change as if it were a pull request. Assume they have codebase context but not the decisions.

### 5. Build the HTML

Copy the template into a temp file, then inject slides.

```bash
TMP=$(mktemp -t recap-XXXXXX).html
cp /absolute/path/to/skills/recap/assets/template.html "$TMP"
```

Resolve the absolute template path from the skill's own directory — do not hardcode. On Claude Code with this skill installed at `~/.claude/skills/recap/`, the template lives at `~/.claude/skills/recap/assets/template.html` (the symlink resolves correctly when read).

Then use the Edit tool to replace `%%TITLE%%` and `%%SLIDES%%` in the temp file. `%%SLIDES%%` is replaced with the concatenated slide HTML (see **Slide patterns** below).

### 6. Open the deck

```bash
open "$TMP"
```

Report the path back to the user in one sentence so they can re-open it later.

## Slide patterns

Every slide is a `<section class="slide">…</section>`. Compose them using these building blocks.

### Title slide

```html
<section class="slide">
  <div class="kicker">Recap</div>
  <h1>[Short declarative title of the work — active voice, past tense]</h1>
  <p class="lede">[One-sentence frame for what the reviewer is about to see.]</p>
</section>
```

### Agenda slide

Previews the chapters of the deck. Required in Deep mode, recommended in Overview mode when the deck has 5+ slides. Reuses the `.pipeline` pattern — one step per chapter. Keep descriptions to a short phrase (not a sentence).

One step per *chapter*, not per slide. A chapter can span multiple slides (e.g., a problem slide + its decision slide + its diff slide are one chapter: "Reference semantics"). Target 3–7 steps.

```html
<section class="slide">
  <div class="kicker">Agenda</div>
  <h2>[What the deck covers, as a single phrase]</h2>
  <div class="pipeline">
    <div class="step">
      <div class="step-num">1</div>
      <div class="step-body">
        <div class="step-title">[Chapter name]</div>
        <p class="step-desc">[Short phrase]</p>
      </div>
    </div>
    <div class="connector"></div>
    <div class="step">
      <div class="step-num">2</div>
      <div class="step-body">
        <div class="step-title">[Chapter name]</div>
        <p class="step-desc">[Short phrase]</p>
      </div>
    </div>
    <div class="connector"></div>
    <!-- more chapters -->
  </div>
</section>
```

The chapter order on this slide must match the slide order that follows. If the ordering principle of the deck is chronological, the agenda reads chronologically.

### Problem / prompt slide

```html
<section class="slide">
  <div class="kicker">The ask</div>
  <h2>[Distilled problem statement, not a verbatim prompt quote]</h2>
  <blockquote>[Optional: direct quote of the original prompt, trimmed if long]</blockquote>
</section>
```

### Plan slide (only if a plan existed)

```html
<section class="slide">
  <div class="kicker">Approach</div>
  <h2>[One-line summary of the approach chosen]</h2>
  <ul>
    <li>[Step or decision 1]</li>
    <li>[Step or decision 2]</li>
    <li>[Step or decision 3]</li>
  </ul>
</section>
```

### Diff slide

Every diff block needs a `data-lang="<language>"` attribute on the `<pre>` so syntax highlighting (via the bundled highlight.js) picks the right grammar. Each line is a `.dline` wrapping a `.dgutter` (the `+`/`-`/space indicator) and a `.dcode` (the code content — this is what gets syntax-highlighted).

```html
<section class="slide">
  <div class="kicker">Change 1 of 3</div>
  <h2>[Name the change in plain English — what it accomplishes, not which lines]</h2>
  <div class="file-label">path/to/file.ts</div>
  <pre data-lang="typescript"><code><span class="dline ctx"><span class="dgutter"> </span><span class="dcode">export function login(user) {</span></span>
<span class="dline add"><span class="dgutter">+</span><span class="dcode">  if (!limiter.tryConsume(user.ip)) throw new RateLimited();</span></span>
<span class="dline ctx"><span class="dgutter"> </span><span class="dcode">  return verify(user);</span></span>
<span class="dline ctx"><span class="dgutter"> </span><span class="dcode">}</span></span></code></pre>
  <p class="rationale">[1–2 sentences on why this change was made. Focus on the decision, not the mechanics.]</p>
</section>
```

Diff rendering rules:
- Wrap every line in `<span class="dline add|del|ctx">` (add/del/context).
- Inside each line: `<span class="dgutter">` with `+`, `-`, or a single space, then `<span class="dcode">` with the code. **Do NOT put the `+`/`-` inside `.dcode`** — the gutter is separate so syntax highlighting doesn't trip on it.
- For `@@ … @@` hunk headers, use `<span class="dhunk">…</span>` (a single block, no gutter/dcode split).
- Escape `<`, `>`, `&` in code content.
- Set `data-lang` to one of the languages bundled in the template's highlight.js. Aliases resolve automatically (e.g., `html`→xml, `ts`→typescript, `py`→python, `sh`→bash, `c#`→csharp). Full supported set:
  - `bash` / `sh` / `shell`, `c`, `cpp` / `c++`, `csharp` / `c#`, `css`, `diff`, `go` / `golang`, `graphql`, `html` / `xml`, `ini` (toml), `java`, `javascript` / `js`, `json`, `kotlin`, `less`, `lua`, `makefile`, `markdown`, `objectivec` / `objc`, `perl`, `php`, `php-template`, `plaintext`, `python` / `py`, `python-repl`, `r`, `ruby` / `rb`, `rust`, `scss`, `sql`, `swift`, `typescript` / `ts`, `vbnet`, `wasm`, `yaml` / `yml`.
- For any language NOT in that list (dockerfile, elixir, scala, dart, haskell, clojure, terraform, solidity, etc.), set `data-lang="plaintext"`. Never guess — an unknown language name falls through to no highlighting anyway, and `plaintext` makes the intent explicit.
- Trim diffs to 20–30 lines per slide. If a change is larger, show the most meaningful hunk and note the full size in the rationale.
- If the whole file is new, show its shape (imports + key exports), not every line.

### Pipeline slide

For sequential/step-based flows (request lifecycles, build pipelines, algorithms). A numbered vertical flow of cards connected by thin vertical lines. One step can be `.highlight`-ed to foreshadow the focal point of a later slide.

```html
<section class="slide">
  <div class="kicker">Architecture</div>
  <h2>[What this pipeline accomplishes]</h2>
  <p>[Optional one-line framing]</p>
  <div class="pipeline">
    <div class="step">
      <div class="step-num">1</div>
      <div class="step-body">
        <div class="step-title">[Step name]</div>
        <p class="step-desc">[1 sentence description]</p>
      </div>
    </div>
    <div class="connector"></div>
    <div class="step highlight">
      <div class="step-num">2</div>
      <div class="step-body">
        <div class="step-title">[Highlighted step name]</div>
        <p class="step-desc">[Description — this one is visually emphasized]</p>
      </div>
    </div>
    <div class="connector"></div>
    <!-- more steps -->
  </div>
</section>
```

Keep step descriptions short (1 sentence). Target 4–8 steps per pipeline; more than that wants a different visual.

### Card row slide

For showing parallel items that aren't code — e.g., "three features unlocked by one fix", "four services involved", "three files with a common trait". Each card has a tag, identifier, headline, and short note.

```html
<section class="slide">
  <div class="kicker">[Kicker]</div>
  <h2>[Common theme across all cards]</h2>
  <div class="cards">
    <div class="card">
      <div class="card-tag">[Category label]</div>
      <div class="card-path">[File path or identifier — monospace]</div>
      <div class="card-feature">[Headline — what this accomplishes]</div>
      <p class="card-note">[1 sentence note]</p>
    </div>
    <!-- 2 more cards -->
  </div>
</section>
```

Grid is 3 columns by default, collapses to 1 on mobile. Use card rows for *conceptual* comparison. If the comparison is between diffs, use the **Parallel diff slide** instead.

### Decision slide (Deep mode)

For explaining *why* a particular approach was chosen over alternatives. Use when the choice isn't self-evident — e.g., "why extend a flag vs. add a new one", "why regex vs. a parser", "why synchronous vs. async". This is the slide type that makes a deep-dive recap worth more than a summary.

```html
<section class="slide">
  <div class="kicker">Decision</div>
  <h2>[The decision, phrased as a question answered]</h2>
  <p class="rationale">[2–3 sentences describing the chosen approach and its core rationale.]</p>
  <div class="alternatives">
    <div class="alt alt-considered">
      <div class="alt-label">Considered</div>
      <strong>[Alternative 1 name]</strong>
      <p>[1 sentence on why it was rejected]</p>
    </div>
    <div class="alt alt-considered">
      <div class="alt-label">Considered</div>
      <strong>[Alternative 2 name]</strong>
      <p>[1 sentence on why it was rejected]</p>
    </div>
    <div class="alt alt-chosen">
      <div class="alt-label">Chose</div>
      <strong>[What we picked]</strong>
      <p>[1 sentence on the deciding factor]</p>
    </div>
  </div>
</section>
```

The template provides `.alternatives` (3-column grid), `.alt`, `.alt-label`, `.alt-considered`, and `.alt-chosen` classes. The chosen option is visually distinguished with the accent color.

### Parallel diff slide (Deep mode)

For showing 2–3 related changes side-by-side — especially "same fix, different files" patterns. Avoid the prose-summary-as-cards trap; a reviewer needs to verify the changes really are identical (or see exactly how they differ).

```html
<section class="slide">
  <div class="kicker">Parallel changes</div>
  <h2>[What all three changes accomplish, stated once]</h2>
  <div class="parallel-diffs">
    <div class="pd">
      <div class="file-label">path/to/first.php</div>
      <pre data-lang="php"><code>[compact diff, 6–10 lines]</code></pre>
    </div>
    <div class="pd">
      <div class="file-label">path/to/second.php</div>
      <pre data-lang="php"><code>[compact diff, 6–10 lines]</code></pre>
    </div>
    <div class="pd">
      <div class="file-label">path/to/third.php</div>
      <pre data-lang="php"><code>[compact diff, 6–10 lines]</code></pre>
    </div>
  </div>
  <p class="rationale">[1 sentence noting identical structure, or calling out meaningful variations.]</p>
</section>
```

The template provides `.parallel-diffs` (responsive grid: 3 columns desktop, 2 tablet, 1 mobile) and `.pd` (single diff card). Keep each individual diff small (6–10 lines) since they share screen real estate.

### Plain code slide (non-diff)

For code that isn't a diff (e.g., a shell command in the closing slide, or a config snippet), omit the `.dline` structure — just `<pre data-lang="X"><code>…</code></pre>` and the whole block gets highlighted.

```html
<pre data-lang="bash"><code>npm install --save-dev vitest</code></pre>
```

### Before/after image slide

Only when screenshots were captured.

```html
<section class="slide">
  <div class="kicker">Before / after</div>
  <h2>[What the visual change accomplishes]</h2>
  <div class="images">
    <figure><img src="data:image/png;base64,…" alt="Before"><figcaption>BEFORE</figcaption></figure>
    <figure><img src="data:image/png;base64,…" alt="After"><figcaption>AFTER</figcaption></figure>
  </div>
  <p class="rationale">[Optional: what to notice.]</p>
</section>
```

Images must be embedded as base64 data URIs to keep the deck a single file.

### Closing slide

```html
<section class="slide">
  <div class="kicker">Wrap</div>
  <h2>[One-line summary of what landed]</h2>
  <ul>
    <li>[What's tested / verified]</li>
    <li>[What's left, if anything]</li>
  </ul>
</section>
```

## Screenshot capture subroutine

Run only when the user has explicitly asked for before/after visuals. Capture one pair (before, after) per visual change.

### 1. Detect the available tool

Probe in this order and use the first that works:

1. **claude-in-chrome MCP** — if `mcp__claude-in-chrome__*` tools are available in the session (check with ToolSearch for `select:mcp__claude-in-chrome__navigate` etc.), use them. This is the preferred path.
2. **Playwright** — run `npx -y playwright --version` in a short timeout. If it resolves, generate a one-off capture script in the temp dir.
3. **Puppeteer** — `npx -y puppeteer --version` likewise.
4. **Fallback** — tell the user no capture tool is available and offer to proceed without screenshots.

### 2. Coordinate the two states

Ask the user once, concisely:
- What URL shows the feature?
- How do I get to the "before" state? (options: `git stash`, check out a commit, visit a different URL, a manual toggle)

Then:
1. Put the working tree in the before state.
2. Start any required dev server (or rely on one already running — ask).
3. Capture the before screenshot.
4. Restore the after state (`git stash pop` or reapply).
5. Capture the after screenshot.
6. Convert both PNGs to base64 data URIs for embedding.

If the capture fails partway, restore the working tree to the after state before surfacing the error. Never leave the tree in a half-applied state silently.

## Writing style for slide content

- Titles: active voice, past tense, declarative. "Added login throttling" not "Adding login throttling" or "Login throttling feature".
- Kickers: one or two words, title case or sentence case. "The ask", "Approach", "Change 2 of 4", "Decision", "False lead", "Before / after", "Wrap".
- Rationale length:
  - **Overview mode**: 1–2 sentences. State the decision and the reason. Skip hedges.
  - **Deep mode**: 3–5 sentences (a paragraph). Cover what the change does, *why this approach was chosen*, and what alternatives were weighed. Hedging is fine if it's honest — "we picked X because Y, though Z would also work and might be worth revisiting if …".
- Never quote prompt text verbatim if it's longer than ~40 words — distill.
- For Deep mode, write as if the reader might disagree with your choices. Give them the information they'd need to push back.

## Additional resources

- **`assets/template.html`** — the base HTML. Copy, do not modify in place. Placeholders: `%%TITLE%%`, `%%SLIDES%%`.

## Example invocation flows

### Overview example

User: `/recap`

1. Identify source material: read first user message, glob `~/.claude/plans/*.md`, run `git diff HEAD` and `git status`.
2. Infer depth: bare `/recap` with 12 commits spanning Docker setup, theme work, and tests → **overview mode**.
3. Respond: "I'll do a summary deck covering the 12 commits on `docker-revival`. Include before/after screenshots? (default: no)"
4. User: "no, just code"
5. Curate 7 slides: title → the ask → three chapter slides (getting it running, the loopback fix, production deployment) → theme → tests → wrap.
6. Build and open.

### Deep-dive example

User: "do a deep dive recap of the image loading / loopback issue"

1. Identify source material: same.
2. Infer depth: prompt says "deep dive", narrow scope (one bug across 3 files) → **deep mode**.
3. Respond: "I'll do a deep-dive writeup of the loopback fix — architecture context, the false lead, real diagnosis, and the three-site cascade. Screenshots? (default: no)"
4. User: "no"
5. Curate 10 slides, ordered chronologically: title → **agenda** (symptom / architecture / false lead / real diagnosis / the cascade) → symptom → **architecture diagram** (how i.php works) → first fix attempt → **false lead slide** → real diagnosis → **decision slide** (why extend the flag vs. add a new constant — placed here because this decision was made in response to the diagnosis) → **parallel diff slide** (the three call sites) → wrap.
6. Build and open.

### Build steps

```bash
TMP=$(mktemp -t recap-XXXXXX).html
cp ~/.claude/skills/recap/assets/template.html "$TMP"
# Edit $TMP: replace %%TITLE%% and %%SLIDES%%
open "$TMP"
```

Reply with: "Opened at $TMP — use arrow keys to navigate."
