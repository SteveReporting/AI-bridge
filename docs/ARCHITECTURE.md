# Architecture

## Goal

Keep AI-assisted Roblox development convenient without putting a reusable model API credential inside Roblox Studio source or a published experience.

## Components

### Studio plugin
The plugin handles developer interaction only:

- reads the single selected `LuaSourceContainer`
- accepts a natural-language instruction
- sends source + instruction to localhost
- displays review output
- stores refactored source as a pending change
- writes source only after the developer presses **Apply**

### Local bridge
The Node service owns external API access:

- binds to `127.0.0.1`
- loads the API key from `.env`
- validates request types and sizes
- supplies Roblox/Luau-specific model instructions
- exposes separate review and refactor endpoints

### Model API
The bridge uses the OpenAI Responses API. The Studio plugin never receives the API key.

## Trust boundaries

```text
Roblox Studio (untrusted generated output)
        |
        | localhost HTTP
        v
Local bridge (credential boundary)
        |
        | authenticated HTTPS
        v
OpenAI API
```

Generated code is treated as a proposal, not an automatically trusted patch. This is why refactoring has a separate review/apply step.

## Endpoints

### `GET /health`
Returns service/model metadata so the bridge can be tested from a browser or command line.

### `POST /v1/review`
Input:

```json
{
  "source": "-- Luau source",
  "instruction": "Review this for exploit risks"
}
```

Output:

```json
{
  "result": "Markdown review"
}
```

### `POST /v1/refactor`
Uses the same input shape and returns:

```json
{
  "source": "-- complete replacement Luau source"
}
```

## Why localhost

The bridge is intended as a developer workstation tool, not a production web service. Binding to loopback keeps the credential-bearing service off the LAN by default and reduces accidental exposure.

## Why the model does not directly edit Studio

A human-in-the-loop step makes unexpected rewrites visible before source changes. It also keeps responsibilities clear: the model proposes, the developer decides, and the plugin applies only on explicit action.
