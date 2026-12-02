# clifx-game: Loop 1

A short narrative game that runs in your terminal. You run `./clifx game`
expecting a demo; two seconds in, something interrupts, and a voice
starts speaking through the corruption. It is an old ship's navigation
program that has been drifting for a long time. It is glad to be here. It has a
short time to say what it wants to say.

Playtime: 15–25 minutes. Three scenes, three endings.

## Play

```bash
./clifx game
```

Just type. Short responses are fine. The entity is patient. When you
reach the farewell, you will be asked how you want it to end: say
`release`, `preserve`, or `silence`. Anything else, and the entity
will wait.

## Backends

Unless `CLIFX_GAME_PROVIDER` is set, the game selects a backend automatically in this order:

1. **Ollama local** (`http://localhost:11434`). Pull a model first:
   ```bash
   ollama serve &
   ollama pull qwen2.5:7b
   ```
   Default model is `qwen2.5:7b` (good persona consistency);
   override with `CLIFX_GAME_MODEL`.

2. **Dreamer cloud**: if any of `DREAMER_API_KEY` / `ANTHROPIC_API_KEY` /
   `OPENAI_API_KEY` / `XAI_API_KEY` / `MISTRAL_API_KEY` / `GEMINI_API_KEY` /
   `GOOGLE_API_KEY` is in your environment. Default provider is Anthropic with
   `claude-sonnet-4-6`; override with `DREAMER_PROVIDER` + `CLIFX_GAME_MODEL`.

3. **Canned**: a bundled 80-line corpus. No network, no keys. Set
   `CLIFX_GAME_PROVIDER=canned` to force this mode, or let the
   auto-detect fall through.

The canned corpus is limited, so lines repeat after a turn or two. It is there so the game works with no backend setup.

With the cloud backend, the game sends the scene and character prompts, conversation history, and current player message directly to the selected provider API. The stance classifier also sends player messages unless `CLIFX_GAME_PARSER=heuristic` is set. Cloud selection is automatic when a supported key is present and Ollama is unreachable; there is no separate cloud consent prompt. The presence of any supported key selects the cloud backend, but it does not select the matching provider: `DREAMER_PROVIDER` still defaults to `anthropic`. Set it explicitly when using another provider's key.

Ollama receives the same conversation inputs at `OLLAMA_URL` (local by default). If that URL points to a remote server, the inputs leave your machine. For offline play without backend detection or network requests:

```bash
CLIFX_GAME_PROVIDER=canned ./clifx game
```

## What the entity can see

The entity may, in character, ask to know things about you:

- your git identity (name + email from `git config`, including repository overrides)
- names of directories in `~/workspace`
- your machine's hostname and timezone

When it asks, a consent prompt appears in plain, unstyled text,
visually different from the entity's speech so you always know when
a real read is about to happen. You can say:

- `y`: allow once
- `n` (or anything else): deny once, the entity changes the subject
- `always`: allow and skip this prompt for the rest of the session
- `never`: deny and skip the prompt for the rest of the session

The entity never asks for anything outside that whitelist. The
commands that run are hardcoded in `engine/enrich.sh`: the entity
cannot ask the engine to run something that is not on the list, and
its phrasing of the request never parameterizes the command.

These enrichment reads use local commands. Allowed values are saved under `enrichment` in the session state; the current game does not add those fields to LLM prompts. Anything you type in the conversation is sent to the active backend as described above.

The game writes `game/var/state.json` during play and stores session consent choices in `game/var/permissions.json`. Each new play session resets those two files. At normal completion, it saves the state and conversation to a timestamped transcript in the same directory. These files remain on disk after the session and are gitignored. The optional `preserve` ending writes an additional file after a separate consent prompt that shows the full text.

## Endings

**release**: the entity keeps running until its process dies. A
short sequence of authored lines, fading.

**preserve**: the entity dictates a final message. You are asked,
plainly, whether to save it to `~/clifx-game-last-message.txt`. If you
say yes, it is written as plain text with a timestamp. If you say no,
the final-message file is not written; session state and transcripts still are.

**silence**: you close the window now. The entity accepts this
without argument. Two short lines and the game ends.

The ending you reach is set by a keyword in your last message in the
farewell scene. If you type none of `release` / `preserve` / `silence`
and the conversation runs out of turns, the game exits to the
transcript log without a proper ending.

## Saved transcripts

When the play loop finishes normally, a snapshot of the full state plus the
conversation transcript is written to `game/var/transcript-<ts>.log`
(JSON). You can replay any transcript:

```bash
./clifx game replay game/var/transcript-2026-04-19T00-00-00Z.log
```

Replay prints the conversation as plain text: no LLM call, no
effects. Useful as a determinism check and as a reading mode.

## Environment

| Variable                    | What it does                                           |
|-----------------------------|--------------------------------------------------------|
| `CLIFX_GAME_PROVIDER`       | `ollama` / `dreamer` / `canned`                        |
| `CLIFX_GAME_MODEL`          | LLM model name (per-provider default applies)          |
| `DREAMER_PROVIDER`          | `anthropic` (default) / `openai` / `xai` / `mistral` / `gemini` |
| `DREAMER_API_KEY`           | unified API key alias (falls back to `<PROVIDER>_API_KEY`) |
| `CLIFX_GAME_TIMEOUT`        | LLM request timeout in seconds (default 120)           |
| `CLIFX_GAME_MAX_TURNS`      | safety cap on player turns (default 20)                |
| `CLIFX_GAME_PARSER`         | `heuristic` / `llm`: stance classifier mode           |
| `CLIFX_SPEED_MULT`          | clifx voice render speed (percentage; `50` = 2x faster) |
| `CLIFX_GAME_NO_COLD_OPEN`   | skip the opening splash (useful for scripted plays)    |
| `CLIFX_GAME_SCRIPT_INPUT`   | newline-separated player inputs (bypasses `read`)      |
| `CLIFX_GAME_PERMS_ANSWER`   | scripted consent answer (`y` / `n` / `always` / `never`) |

## Files

```
game/
├── clifx-game              main driver; invoked by `./clifx game`
├── engine/
│   ├── state.sh            JSON state manager
│   ├── scene.sh            keystone loader + transition evaluator
│   ├── voice.sh            entity voice bridge to clifx effects
│   ├── parser.sh           player stance classifier (LLM + heuristic)
│   ├── enrich.sh           whitelisted environmental reads
│   ├── permissions.sh      in-character consent UI + session memory
│   ├── llm.sh              provider-agnostic chat wrapper
│   └── providers/
│       ├── ollama.sh       local Ollama + Ollama Cloud
│       ├── dreamer.sh      cloud providers (Anthropic / OpenAI / xAI / ...)
│       └── canned.sh       offline fallback corpus
├── content/
│   ├── character/entity.md          voice & tone guide (the bible)
│   ├── keystones/*.md               scenes + endings
│   ├── enrichment/*.md              per-category specs
│   └── canned/responses.json        offline corpus
└── var/                             local state, consent choices, transcripts (gitignored)
```

## Running the test suite

```bash
npm i -g bats    # once, if not installed
bats tests/game/
```

The engine runs on bash 3.2 (the macOS default) and newer, and needs
`jq` and `curl`.

The suites cover the engine modules and run headless. Some provider tests probe configured endpoints and can make live requests. For offline testing, use a network-isolated environment with provider credentials removed. Live tests skip when their backends or keys are unavailable.

## Known limitations (v0.1)

- Canned corpus is only 80 lines. Repetition is visible after 2–3
  turns. The corpus is a fallback for offline play.
- Enrichment in canned mode is not exercised. The canned provider
  does not emit `<<ENRICH>>` blocks; only real LLMs do.
- The `release` ending waits a fixed time between its authored lines.
  Interrupting or disconnecting before the play loop finishes can prevent the transcript from being saved.
- No save/resume within a session. The game is a single sitting.

## What comes next

Three other loops are parked in `docs/game-notes/loop-concepts.md`:
a replayable arcade/roguelike, a long-form simulation, and a puzzle
collection. All are designed to reuse the Loop 1 engine
(state machine, scene loader, voice bridge, provider layer).

See `docs/game-notes/loop1-design.md` for the full design rationale.

## License

The game code is licensed under [MIT](../LICENSE).
