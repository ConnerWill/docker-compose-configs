# Local AI Setup

Docker Compose stack running [Ollama](https://ollama.com) (NVIDIA GPU) and [Open WebUI](https://github.com/open-webui/open-webui).

<!--toc:start-->
- [Local AI Setup](#local-ai-setup)
  - [Setup](#setup)
    - [Installing the NVIDIA Container Toolkit](#installing-the-nvidia-container-toolkit)
    - [Env File](#env-file)
    - [Starting the Containers](#starting-the-containers)
  - [Pulling Models](#pulling-models)
    - [Option 1: Using the pull-models.sh Script](#option-1-using-the-pull-modelssh-script)
    - [Option 2: Pulling Models Manually](#option-2-pulling-models-manually)
    - [Verifying Models are Loaded](#verifying-models-are-loaded)
  - [Testing on Command Line](#testing-on-command-line)
    - [Run Chat on CLI](#run-chat-on-cli)
    - [List Models and Specs](#list-models-and-specs)
  - [Open WebUI](#open-webui)
  - [Network Access and Security](#network-access-and-security)
    - [Network Access Notes](#network-access-notes)
    - [Security Considerations](#security-considerations)
  - [OpenCode (Optional Development Tool)](#opencode-optional-development-tool)
    - [Installation](#installation)
    - [NeoVim OpenCode Plugin](#neovim-opencode-plugin)
      - [Keymaps](#keymaps)
      - [Typical workflow](#typical-workflow)
  - [Monitoring](#monitoring)
    - [Live GPU Monitor](#live-gpu-monitor)
    - [Detailed CSV Logging](#detailed-csv-logging)
    - [Quick Utilization Check](#quick-utilization-check)
<!--toc:end-->

## Setup

Requirements: Docker with Compose v2, an NVIDIA GPU, and the NVIDIA Container Toolkit (the compose file reserves all GPUs for the `ollama` container).

### Installing the NVIDIA Container Toolkit

The toolkit lets Docker pass the GPU into the `ollama` container. Install the NVIDIA driver first and confirm `nvidia-smi` works on the host.

Install the toolkit for your distribution (see the [official guide](https://docs.nvidia.com/datacenter/cloud-native/container-toolkit/latest/install-guide.html) for other distros):

Arch Linux:

```bash
sudo pacman -S nvidia-container-toolkit
```

Debian / Ubuntu:

```bash
curl -fsSL https://nvidia.github.io/libnvidia-container/gpgkey \
  | sudo gpg --dearmor -o /usr/share/keyrings/nvidia-container-toolkit-keyring.gpg
curl -s -L https://nvidia.github.io/libnvidia-container/stable/deb/nvidia-container-toolkit.list \
  | sed 's#deb https://#deb [signed-by=/usr/share/keyrings/nvidia-container-toolkit-keyring.gpg] https://#g' \
  | sudo tee /etc/apt/sources.list.d/nvidia-container-toolkit.list
sudo apt-get update
sudo apt-get install -y nvidia-container-toolkit
```

RHEL / Fedora:

```bash
curl -s -L https://nvidia.github.io/libnvidia-container/stable/rpm/nvidia-container-toolkit.repo \
  | sudo tee /etc/yum.repos.d/nvidia-container-toolkit.repo
sudo dnf install -y nvidia-container-toolkit
```

Register the NVIDIA runtime with Docker and restart the daemon:

```bash
sudo nvidia-ctk runtime configure --runtime=docker
sudo systemctl restart docker
```

Verify that containers can see the GPU:

```bash
docker run --rm --gpus all ubuntu nvidia-smi
```

This should print the same GPU table as running `nvidia-smi` on the host.

### Env File

Copy `EXAMPLE.env` to `.env`:

```bash
cp EXAMPLE.env .env
```

Docker Compose reads `.env` automatically. Variables the compose file uses:

| Variable | Default | Purpose |
|----------|---------|---------|
| `OLLAMA_IMAGE` / `OLLAMA_IMAGE_VERSION` | `ollama/ollama` / `latest` | Ollama image and tag |
| `OLLAMA_DATA` | `./data` | Host path for models (`/root/.ollama`) |
| `OLLAMA_CONTEXT_LENGTH` | `16384` | Context window (4096, 8192, 16384, 32768) |
| `OPENWEBUI_IMAGE` / `OPENWEBUI_IMAGE_VERSION` | `ghcr.io/open-webui/open-webui` / `main` | Open WebUI image and tag |
| `OPENWEBUI_DATA` | `./open-webui` | Host path for Open WebUI data |
| `OPENWEBUI_PORT` | `3000` | Host port for Open WebUI |
| `DNS1` / `DNS2` | `1.1.1.1` / `8.8.8.8` | DNS servers for both containers |

`EXAMPLE.env` also lists `OLLAMA_NUM_GPU`, `OLLAMA_NETWORK_INTERNAL`, and `OLLAMA_BASE_URL`. `docker-compose.yml` does not currently read any of these, so changing them has no effect.

Optional Ollama tuning options (`OLLAMA_FLASH_ATTENTION`, `OLLAMA_KV_CACHE_TYPE`, `OLLAMA_NUM_PARALLEL`, `OLLAMA_MAX_LOADED_MODELS`) are commented out in the `environment:` block of `docker-compose.yml`. Uncomment them there to use them.

### Starting the Containers

```bash
docker compose up -d
```

Open WebUI is served at `http://<IP>:3000` (or your `OPENWEBUI_PORT`). Check progress with `docker compose logs -f open-webui`.

## Pulling Models

The `ollama` container needs models pulled before you can use them. Pulled models are stored in `OLLAMA_DATA` (`./data` by default), so they survive container restarts and recreation. They are lost only if you delete that directory.

### Option 1: Using the pull-models.sh Script

`scripts/pull-models.sh` pulls several models into the running `ollama` container. It skips models that are already installed, retries failed pulls, and prints a summary.

```bash
# Pull the default models
./scripts/pull-models.sh

# Pull specific models
./scripts/pull-models.sh qwen2.5-coder:7b llama3.2:1b

# Pull models listed in a file (one per line, '#' comments allowed)
./scripts/pull-models.sh --file models.txt

# Re-pull even if already installed
./scripts/pull-models.sh --force qwen3.5:9b

# List installed models
./scripts/pull-models.sh --list
```

Models are chosen in this order:

1. Models given as arguments
2. Models in the file given with `--file`
3. The default list: `qwen3.5:9b` and `gemma4:12b`

Options:

| Option | Description |
|--------|-------------|
| `-c`, `--container NAME` | Container name (default: `ollama`, or `$OLLAMA_CONTAINER`) |
| `-f`, `--file FILE` | Read models from FILE |
| `-r`, `--retries N` | Retries per model after a failed pull (default: `2`) |
| `--force` | Pull even if the model is already installed |
| `-l`, `--list` | List installed models and exit |
| `-h`, `--help` | Show help |

To change the defaults, edit the `default_models` array in the script. The script exits non-zero if any model fails to pull. Set `NO_COLOR=1` to disable colored output.

### Option 2: Pulling Models Manually

Pull one model at a time with the Ollama CLI:

```bash
docker exec -it ollama ollama pull qwen3.5:9b

# Other examples
docker exec -it ollama ollama pull qwen2.5-coder:7b
docker exec -it ollama ollama pull llama3.2:1b
docker exec -it ollama ollama pull mistral:latest
```

Browse available models and tags at <https://ollama.com/library>.

### Verifying Models are Loaded

```bash
# List installed models with their sizes
docker exec ollama ollama list

# Show which models are currently loaded in memory
docker exec ollama ollama ps

# Show details for a model
docker exec ollama ollama show qwen3.5:9b
```

## Testing on Command Line

### Run Chat on CLI

```bash
docker exec -it ollama ollama run qwen2.5-coder:7b
```

Exit with `/bye`. Replace the model name with any installed model.

### List Models and Specs

```bash
# Models currently loaded in memory
docker exec ollama ollama ps

# All installed models
docker exec ollama ollama list

# Details for one model
docker exec ollama ollama show <model-name>
```

## Open WebUI

After starting the containers and pulling models, Open WebUI is available at `http://<IP>:3000`.

1. Pull your desired models (see [Pulling Models](#pulling-models)).
2. Wait for the containers to start (`docker compose logs open-webui -f`).
3. Open `http://<IP>:3000` in your browser.
4. Select a model from the dropdown.

Open WebUI reaches Ollama at `http://ollama:11434` over the `ai_internal` Docker network.

## Network Access and Security

### Network Access Notes

- Port `11434:11434` binds to all host interfaces (`0.0.0.0`), so Ollama is reachable at `http://<your-host-ip>:11434` from your LAN.
- `ai_lan` is a separate Docker bridge network that only `open-webui` joins. It does not bridge to your physical LAN.

### Security Considerations

- Ollama has no authentication. Anyone who can reach port 11434 can use it. Restrict access with a host firewall, or bind the port to localhost (`"127.0.0.1:11434:11434"`) if you do not need LAN access.
- `internal: true` on `ai_internal` is commented out in `docker-compose.yml`. Both containers can reach the internet, which Ollama needs to pull models.
- Even when enabled, `internal: true` would block all outbound traffic from that network, including model pulls. Use host firewall rules for finer egress control.

## OpenCode (Optional Development Tool)

[OpenCode](https://opencode.ai) is a terminal AI coding assistant that can use your local Ollama instance.

### Installation

```bash
curl -fsSL https://opencode.ai/install | bash
```

Then create or update `~/.config/opencode/opencode.json`. Ollama is registered as an OpenAI-compatible provider, and each model you want to use must be listed:

```json
{
  "$schema": "https://opencode.ai/config.json",
  "model": "ollama/qwen3.5:9b",
  "share": "disabled",
  "autoupdate": false,
  "provider": {
    "ollama": {
      "npm": "@ai-sdk/openai-compatible",
      "name": "Ollama",
      "options": {
        "baseURL": "http://<YOUR_HOST_IP>:11434/v1"
      },
      "models": {
        "qwen3.5:9b": { "name": "Qwen 3.5 9B" }
      }
    }
  }
}
```

Replace `<YOUR_HOST_IP>` with the address of the machine running Ollama (`localhost` if it is the same machine).

### NeoVim OpenCode Plugin

[opencode.nvim](https://github.com/nickjvandyke/opencode.nvim) connects Neovim to a running OpenCode session. It sends the current selection, buffer, or diagnostics to OpenCode as context, so OpenCode uses the Ollama provider configured above.

Full config: [`opencode.lua`](https://github.com/ConnerWill/dotfiles/blob/main/.config/nvim/lua/plugins/opencode.lua) (lazy.nvim spec, written for LazyVim).

Requirements:

- `opencode` on your `PATH`. The config returns an empty spec and loads nothing if it is missing.
- [snacks.nvim](https://github.com/folke/snacks.nvim) (included with LazyVim). It provides the input prompt, the picker, and the terminal.
- [which-key.nvim](https://github.com/folke/which-key.nvim) is optional. It labels the `<leader>o` group.

How it behaves:

- OpenCode runs in a vertical split on the right side. The split does not take focus.
- The terminal is revealed automatically when OpenCode starts working (`OpencodeEvent:session.execution.started`).
- `@this`, `@buffer`, `@buffers`, and `@diagnostics` in a prompt are replaced with the current selection or cursor position, the current buffer, all open buffers, and LSP diagnostics.
- This config targets the `main` branch of the plugin (OpenCode v2). For OpenCode v1, pin the plugin with `version = "*"`.

#### Keymaps

Chat and session control (normal mode unless noted):

| Key | Action |
|-----|--------|
| `<leader>oo` | Toggle the OpenCode terminal |
| `<leader>oa` | Ask about `@this` (normal and visual) |
| `<leader>os` | Open the prompt picker (normal and visual) |
| `<leader>ob` | Ask about the current buffer |
| `<leader>oB` | Ask about all open buffers |
| `<leader>on` | Start a new session |
| `<leader>ox` | Stop the current response |

Operator (normal and visual, repeatable with `.`):

| Key | Action |
|-----|--------|
| `go{motion}` | Send the motion range to OpenCode (for example `goip` for a paragraph) |
| `goo` | Send the current line to OpenCode |

Predefined prompts (normal and visual):

| Key | Prompt |
|-----|--------|
| `<leader>oe` | Explain `@this` and its context |
| `<leader>or` | Review `@this` for correctness and readability |
| `<leader>od` | Add comments documenting `@this` |
| `<leader>ot` | Add tests for `@this` |
| `<leader>of` | Fix `@diagnostics` |
| `<leader>oO` | Optimize `@this` for performance and readability |
| `<leader>oi` | Implement `@this` |
| `<leader>oD` | Explain `@diagnostics` |
| `<leader>oR` | Suggest refactoring improvements for `@this` |
| `<leader>oF` | Reformat `@this` to follow standard style conventions |
| `<leader>om` | Write a conventional commit message for the staged changes (does not commit) |

`<leader>oR`, `<leader>oF`, and `<leader>om` are custom prompts defined in the config. They are also added to the `<leader>os` picker. The others use the plugin's built-in prompt names.

#### Typical workflow

1. Run `opencode` once to confirm it connects to Ollama, then open Neovim.
2. Select code in visual mode and press `<leader>oe` to get an explanation, or `<leader>oa` to type your own question.
3. Press `<leader>oo` to show or hide the OpenCode split.
4. Press `<leader>ox` to interrupt a response, or `<leader>on` to start fresh.

With a local model, the context window matters. Selections and whole buffers add to the prompt, so keep `OLLAMA_CONTEXT_LENGTH` large enough (16384 or higher) for `<leader>ob` and `<leader>oB` to work well.

## Monitoring

### Live GPU Monitor

```bash
watch -n 2 nvidia-smi
```

Refreshes every 2 seconds with temperature, utilization, and memory usage.

### Detailed CSV Logging

```bash
nvidia-smi --query-gpu=index,name,temperature.gpu,utilization.gpu,memory.used,memory.total --format=csv -l 1 > /tmp/gpu_usage.csv
```

Logs once per second. Change the redirect target to save the file elsewhere.

### Quick Utilization Check

```bash
nvidia-smi --query-gpu=utilization.gpu,temperature.gpu,memory.used --format=csv
```
