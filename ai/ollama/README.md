# Local AI Setup

<!--toc:start-->
- [Local AI Setup](#local-ai-setup)
  - [Setup](#setup)
    - [Env File](#env-file)
    - [Starting the Containers](#starting-the-containers)
  - [Installing Models](#installing-models)
    - [Before Installing Models](#before-installing-models)
    - [Installing Specific Models](#installing-specific-models)
  - [Testing on command line](#testing-on-command-line)
    - [Run Chat on CLI](#run-chat-on-cli)
    - [List Models and Specs](#list-models-and-specs)
  - [Open WebUI](#open-webui)
<!--toc:end-->

## Setup

### Env File

First, copy `EXAMPLE.env` to `.env`

```bash
cp EXAMPLE.env .env
```

Then edit `.env` if you want

### Starting the Containers

```bash
docker compose up -d
```

## Installing Models

### Before Installing Models
First, if running internal networking only, you will need to comment `internal: true` and then restart the container.

```bash
docker compose up -d --force-recreate ollama
```

### Installing Specific Models

```bash
docker exec -it ollama ollama pull qwen2.5-coder:7b
```

```bash
docker exec -it ollama ollama pull qwen3.5:9b
```

## Testing on command line

### Run Chat on CLI

```bash
docker exec -it ollama ollama run qwen2.5-coder:7b
```

exit with `/bye`

### List Models and Specs

```bash
docker exec ollama ollama ps
```

## Open WebUI

After starting the containers, Open WebUI will become available at `http://<IP>:3000`


## OpenCode

### OpenCode Install

```bash
curl -fsSL https://opencode.ai/v2/install | bash
```

### OpenCode Config

```
~/.config/opencode/opencode.json
```

```json
{
  "$schema": "https://opencode.ai/config.json",
  "model": "ollama/qwen3.5:9b",
  "share": "disabled",
  "providers": {
    "ollama": {
      "settings": {
        "baseURL": "http://192.168.0.45:11434/v1"
      }
    }
  },
  "shell": "/usr/bin/zsh",
  "update": "disable",
}
```

### Network Access Notes

**Inbound access (from other devices):**
- Port `11434:11434` binds to all network interfaces, allowing OpenCode on other devices to connect
- Ollama is accessible at `http://<your-host-ip>:11434` from your LAN

**Outbound access (from ollama container):**
- The ollama container **CAN reach the internet** by default
- `internal: true` only isolates ollama's network from other Docker containers
- To prevent outbound internet access, you would need additional firewall rules or egress controls
- This is documented as a security consideration - review your organization's requirements


## Monitoring

### Live GPU Monitor
Watch GPU metrics in real-time while running Ollama:

```bash
watch -n 2 nvidia-smi
```

Refreshes every 2 seconds, showing temperature, utilization, and memory usage.

### Detailed CSV Logging
Log detailed GPU stats for later analysis (good for troubleshooting):

```bash
nvidia-smi --query-gpu=index,name,temperature.gpu,utilization.gpu,memory.used,memory.total --format=csv -l 1 > /tmp/gpu_usage.csv
```

Logs every second to a file. Redirect with `> gpu_usage.log` to save your own file.

### Quick Utilization Check
See if GPU is being utilized by Ollama workloads:

```bash
nvidia-smi --query-gpu=utilization.gpu,temperature.gpu,memory.used --format=csv
```
