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
