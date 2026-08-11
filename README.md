# Roblox Studio AI Bridge

A local developer-tooling bridge that connects **Roblox Studio** to the **OpenAI API** without placing API credentials inside a Roblox experience or Studio plugin.

The project is designed around a review-first workflow: a Studio plugin reads the currently selected Luau script, sends the source and developer prompt to a small localhost Node.js service, and displays the AI response inside Studio. Refactors are only written back to the script when the developer explicitly presses **Apply**.

## What this demonstrates

- Roblox Studio plugin development
- Luau + JavaScript integration
- Local HTTP tooling with `HttpService`
- OpenAI Responses API integration
- API-key isolation and environment-variable configuration
- Review/refactor workflows for developer tools
- Input validation and bounded request sizes
- Human-in-the-loop code modification

## Architecture

```text
Roblox Studio
┌────────────────────────────┐
│ StudioAIBridge.plugin.lua  │
│                            │
│ Selected Luau script       │
│ + developer instruction    │
└─────────────┬──────────────┘
              │ HTTP / localhost only
              ▼
┌────────────────────────────┐
│ Node.js Bridge             │
│ 127.0.0.1:8787             │
│                            │
│ validation / prompt policy │
│ API key stored in .env     │
└─────────────┬──────────────┘
              │
              ▼
┌────────────────────────────┐
│ OpenAI Responses API       │
└─────────────┬──────────────┘
              │
              ▼
      Review or refactor
      shown back in Studio
```

See [`docs/ARCHITECTURE.md`](docs/ARCHITECTURE.md) for the design decisions.

## Repository layout

```text
.
├── bridge/
│   ├── src/server.mjs
│   ├── .env.example
│   └── package.json
├── plugin/
│   └── StudioAIBridge.plugin.lua
├── docs/
│   └── ARCHITECTURE.md
└── .gitignore
```

## Running the local bridge

Requirements: Node.js 20+ and an OpenAI API key.

```bash
cd bridge
npm install
copy .env.example .env
npm start
```

On macOS/Linux use `cp .env.example .env` instead of `copy`.

Then place your key in `bridge/.env`:

```env
OPENAI_API_KEY=your_key_here
OPENAI_MODEL=gpt-5
PORT=8787
```

The server deliberately binds to `127.0.0.1` rather than exposing the bridge to the local network.

## Studio setup

1. Enable **Game Settings → Security → Allow HTTP Requests** for local Studio testing.
2. Install the script in [`plugin/StudioAIBridge.plugin.lua`](plugin/StudioAIBridge.plugin.lua) as a local Studio plugin.
3. Start the Node bridge.
4. Select a `Script`, `LocalScript`, or `ModuleScript` in Explorer.
5. Open **AI Bridge** from the Plugins toolbar.
6. Enter an instruction and choose **Review** or **Refactor**.
7. For refactors, inspect the proposed source before pressing **Apply Refactor**.

## Security model

The OpenAI API key never enters Roblox Studio and is never sent to Roblox servers. The Studio plugin talks only to the local bridge, while the bridge is the only component allowed to talk to the model API.

The bridge also validates request shape, limits source/prompt size, and does not automatically modify files. See [`docs/ARCHITECTURE.md`](docs/ARCHITECTURE.md).

## Example uses

- review RemoteEvent validation
- identify client/server trust problems
- explain unfamiliar Luau systems
- refactor a selected script while preserving behavior
- improve type annotations and readability
- suggest safer server-authoritative patterns

## Portfolio note

This repository is a focused developer-tooling sample. It separates the Roblox-facing UI from the credential-bearing backend, making the architecture easier to review and substantially safer than embedding an API key in a plugin or game script.