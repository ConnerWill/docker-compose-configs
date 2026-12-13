# Local AI Setup

<!--toc:start-->
- [Local AI Setup](#local-ai-setup)
  - [Setup](#setup)
    - [Env File](#env-file)
    - [Starting the Containers](#starting-the-containers)
  - [Pulling Models](#pulling-models)
    - [Option 1: Using pull-models.sh Script](#option-1-using-pull-models-sh-script)
    - [Option 2: Pulling Models Manually](#option-2-pulling-models-manually)
    - [Verifying Models are Loaded](#verifying-models-are-loaded)
  - [Testing on Command Line](#testing-on-command-line)
    - [Run Chat on CLI](#run-chat-on-cli)
    - [List Models and Specs](#list-models-and-specs)
  - [Open WebUI](#open-webui)
  - [OpenCode (Optional Development Tool)](#opencode-optional-development-tool)
  - [Monitoring](#monitoring)
<!--toc:end-->

## Setup

### Env File

First, copy `EXAMPLE.env` to `.env`

```bash
cp EXAMPLE.env .env
```

Then edit `.env` if you want. Check the available environment variables in `docker-compose.yml`.

### Starting the Containers

```bash
docker compose up -d
```

Wait for Open WebUI to be healthy (check at http://<IP>:3000) before pulling models.

## Pulling Models

The ollama container needs models loaded before you can use them. You have two options to pull models:

### Option 1: Using the pull-models.sh Script (Recommended for Multiple Models)

This script automates pulling multiple models at once. It's located in this directory as `pull-models.sh`.

**To pull all default models from the script:**
```bash
./pull-models.sh
```

**What the script does by default:**
- Pulls `qwen3.5:9b` (9 billion parameter model)
- Pulls `gemma4:12b` (Google Gemma model)

**Customizing models to pull:**
Edit the `pull-models.sh` file and modify the `models` array, or create your own list:

```bash
container_name="ollama"
models=(
  qwen3.5:9b
  qwen2.5-coder:7b
  llama3.2:1b
)

for model in "${models[@]}"; do
  docker exec "${container_name}" ollama pull "${model}"
done
```

Save as `.pull-models.sh` if you want it separate from the default script.

### Option 2: Pulling Models Manually (One at a Time)

You can also pull individual models directly using the Ollama CLI command:

```bash
# Pull qwen3.5:9b (recommended balance of speed and quality)
docker exec -it ollama ollama pull qwen3.5:9b

# Pull any other model
docker exec -it ollama ollama pull <model-name>:<version>

# Examples:
docker exec -it ollama ollama pull qwen2.5-coder:7b
docker exec -it ollama ollama pull llama3.2:1b
docker exec -it ollama ollama pull mistral:latest
```

**To check available model tags first:**
```bash
docker exec -it ollama ollama show qwen3.5 --tags
```

### Verifying Models are Loaded

After pulling, verify the models are installed:

```bash
# List all pulled models with their sizes and digest
docker exec ollama ollama list

# Check which models are currently loaded in memory
docker exec ollama ollama ps

# View detailed model information
docker exec ollama ollama show qwen3.5 --format json
```

**Important:** Models you pull stay installed on the container. If the container stops and restarts, your pulled models will still be available. However, if you delete the container/data volume, you'll need to pull models again.

## Testing on Command Line

### Run Chat on CLI

```bash
docker exec -it ollama ollama run qwen2.5-coder:7b
```

Exit with `/bye`

You can use any loaded model by replacing the model name with your preferred model.

### List Models and Specs

Check which models are currently loaded in memory:

```bash
docker exec ollama ollama ps
```

View all models installed on the system:

```bash
docker exec ollama ollama list
```

Or view model information including size and digest:

```bash
docker exec ollama ollama show <model-name>
```

## Open WebUI

After starting the containers and pulling models, Open WebUI will be available at `http://<IP>:3000`.

To access the chat interface:
1. Pull your desired models (see [Pulling Models](#pulling-models))
2. Wait for containers to fully start (check logs with `docker compose logs open-webui -f`)
3. Open http://<IP>:3000 in your browser
4. Select your loaded model from the model dropdown

The Open WebUI automatically connects to the local Ollama service via Docker's internal network.
## OpenCode (Optional Development Tool)

### Installation

OpenCode is a developer AI assistant that can connect to your local Ollama instance:

```bash
curl -fsSL https://opencode.ai/v2/install | bash
```

After installation, add or update your config at `~/.config/opencode/opencode.json`:

```json
{
  "$schema": "https://opencode.ai/config.json",
  "model": "ollama/qwen3.5:9b",
  "share": "disabled",
  "providers": {
    "ollama": {
      "settings": {
        "baseURL": "http://<YOUR_HOST_IP>:11434/v1"
      }
    }
  },
  "shell": "/usr/bin/zsh",
  "update": "disable"
}
```

**Note:** Replace `<YOUR_HOST_IP>` with your actual host IP address, or use the appropriate address for your network setup.

### Network Access Notes

If accessing OpenCode from other devices:
- Port `11434:11434` binds to all interfaces (`0.0.0.0`) by default
- Ollama is accessible at `http://<your-host-ip>:11434` from your LAN
- The `ai_lan` network in docker-compose.yml provides additional LAN connectivity

### Security Considerations

- The ollama container can reach the internet to pull models by default
- `internal: true` on networks only isolates Docker containers internally
- For egress filtering, configure firewall rules at your infrastructure level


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
