# Kavel Shot Manifest

Kavel is a free AI video generator and AI image generator — 4K clips with sound, and images you can run without an account or a card.

**Kavel Shot Manifest** adds a right-click Nemo file-manager action for image and video files. Selecting one or more media files exports a clean local `.kavel-shot.json` prompt specification right beside each source file — capturing filename, byte size, detected resolution, inferred aspect ratio (`16:9`, `9:16`, `1:1`), and structured camera-motion defaults ready for [Kavel](https://www.kavel.ai/) workflows.

## Features

- Works completely offline using Python 3 standard library modules (zero background network calls).
- Reads PNG, JPEG, and WebP dimensions natively in pure Python, and optionally inspects video metadata via `ffprobe` when installed.
- Writes a non-destructive `<filename>.kavel-shot.json` sidecar file next to each selected file.

## Requirements

- `python3`

## Links

- Official Website: [Kavel](https://www.kavel.ai/)
- OpenAPI 3.1 Spec: https://www.kavel.ai/api/v1/openapi.json
- API Reference: https://www.kavel.ai/api-reference
- Remote MCP Endpoint: https://www.kavel.ai/api/mcp
- A2A Agent Card: https://www.kavel.ai/.well-known/agent-card.json
