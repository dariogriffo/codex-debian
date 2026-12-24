<div align="center">

# Codex CLI

**OpenAI's coding agent that runs in your terminal.**

![GitHub Release](https://img.shields.io/github/v/release/openai/codex?display_name=tag&color=%23a6a)
![GitHub License](https://img.shields.io/github/license/openai/codex)

</div>

## About

Codex is OpenAI's coding agent for the command line. Point it at a repository
and describe a task: it reads the code, edits files and runs commands, asking
for approval according to the policy you choose. Commands run inside a
bubblewrap sandbox that limits file and network access.

**The command is `codex`.** Run `codex` in a project directory to start the
interactive session, `codex exec "<task>"` for a non-interactive run and
`codex --help` for the full command reference. Sign in with your ChatGPT
account on first launch, or use an OpenAI API key.

This package installs upstream's release package under `/usr/lib/codex`
(the static `codex` binary plus its bundled code-mode host, exec server,
ripgrep and voice runtime) and links `/usr/bin/codex` to it. Updates come
through apt: codex has no self-update command for this install, though it may
still mention a newer upstream release at startup.

**[Read the documentation](https://developers.openai.com/codex)**
