# DeerFlow All-in-One Docker Image

Single container with all services (nginx + frontend + gateway + langgraph), managed by supervisord.

## Quick Start

```bash
# Build
make allinone-build

# Run (mount your config)
make allinone-run

# Access
open http://localhost:2026

# Logs
make allinone-logs

# Stop
make allinone-stop
```

## Manual Docker Commands

### Build

```bash
docker build -f docker/allinone/Dockerfile -t deer-flow:latest .
```

### Run

```bash
docker run -d -p 2026:2026 \
  -v $(pwd)/config.yaml:/app/backend/config.yaml:ro \
  -v $(pwd)/.env:/app/.env:ro \
  --name deer-flow deer-flow:latest
```

### With Environment Variables

```bash
docker run -d -p 2026:2026 \
  -e TAVILY_API_KEY=tvly-xxx \
  -e JINA_API_KEY=jina-xxx \
  -v $(pwd)/config.yaml:/app/backend/config.yaml:ro \
  --name deer-flow deer-flow:latest
```

### With Persistent Data

```bash
docker run -d -p 2026:2026 \
  -v $(pwd)/config.yaml:/app/backend/config.yaml:ro \
  -v $(pwd)/.env:/app/.env:ro \
  -v deer-flow-data:/app/backend/.deer-flow \
  --name deer-flow deer-flow:latest
```

## Architecture

```
┌──────────────────────────────────────────────┐
│              All-in-One Container             │
│                                              │
│  ┌─────────┐    ┌──────────────────────────┐ │
│  │  nginx   │    │     supervisord          │ │
│  │  :2026   │    │  (process manager)       │ │
│  └─┬──┬──┬──┘    └──────────────────────────┘ │
│    │  │  │                                    │
│    │  │  └─────> frontend  (Next.js :3000)   │
│    │  └───────> gateway   (FastAPI :8001)    │
│    └─────────> langgraph  (LangGraph :2024)  │
│                                              │
│  Exposed port: 2026                          │
└──────────────────────────────────────────────┘
```

All services communicate via `127.0.0.1`. Nginx on port 2026 is the only exposed endpoint.

## Configuration

### config.yaml (Required)

Mount your `config.yaml` to configure models, tools, sandbox, etc.

```bash
-v $(pwd)/config.yaml:/app/backend/config.yaml:ro
```

If not mounted, the image uses `config.example.yaml` (no models configured).

### .env (Optional)

Mount `.env` for API keys (TAVILY_API_KEY, JINA_API_KEY, etc.):

```bash
-v $(pwd)/.env:/app/.env:ro
```

Or pass as environment variables:

```bash
-e TAVILY_API_KEY=xxx -e OPENAI_API_KEY=xxx
```

### extensions_config.json (Optional)

Mount to configure MCP servers and skills:

```bash
-v $(pwd)/extensions_config.json:/app/backend/extensions_config.json:ro
```

### Custom Skills (Optional)

```bash
-v $(pwd)/skills:/app/skills:ro
```

## Logs

### Container Logs (supervisord)

```bash
docker logs -f deer-flow
```

### Per-Service Logs

```bash
# Inside the container
docker exec deer-flow cat /var/log/deerflow/gateway-stdout.log
docker exec deer-flow cat /var/log/deerflow/langgraph-stdout.log
docker exec deer-flow cat /var/log/deerflow/frontend-stdout.log
docker exec deer-flow cat /var/log/deerflow/nginx-stdout.log
```

## Health Check

```bash
curl http://localhost:2026/health
# {"status":"healthy","service":"deer-flow-gateway"}
```

## Ports

| Service    | Internal Port | Description           |
|------------|---------------|-----------------------|
| nginx      | 2026          | Reverse proxy (exposed) |
| frontend   | 3000          | Next.js UI            |
| gateway    | 8001          | FastAPI Gateway API   |
| langgraph  | 2024          | LangGraph Server      |

## Customization

### Change Exposed Port

```bash
docker run -d -p 8080:2026 --name deer-flow deer-flow:latest
# Access at http://localhost:8080
```

### Custom Image Name/Tag

```bash
make allinone-build IMAGE_NAME=my-deer-flow IMAGE_TAG=v1.0
make allinone-run IMAGE_NAME=my-deer-flow IMAGE_TAG=v1.0
```

## Sandbox Mode

The image defaults to `LocalSandboxProvider` — agent commands run inside the container itself.

To use Docker-based AIO sandbox (Docker-outside-of-Docker):

```bash
docker run -d -p 2026:2026 \
  -v $(pwd)/config.yaml:/app/backend/config.yaml:ro \
  -v /var/run/docker.sock:/var/run/docker.sock \
  --name deer-flow deer-flow:latest
```

And set in `config.yaml`:

```yaml
sandbox:
  use: deerflow.community.aio_sandbox:AioSandboxProvider
```
