# My AI (Jac)

A small personal assistant written in [Jac](https://www.jac-lang.org/), built on
Jac's own features rather than on Claude:

| Feature | Used for |
| --- | --- |
| Object-Spatial graph (`node`, `root`, `++>`) | Storing the conversation as a graph |
| Walker (`walker Ask`) | Travelling the graph to collect recent context |
| `by llm()` (byLLM) | Generating the reply with a local model |

Nothing in this project calls Claude or Anthropic, and no API key is needed.
The model runs on your own machine through Ollama.

## Status

| Check | Result |
| --- | --- |
| `jac check main.jac` (jaclang 0.16.7, byllm 0.6.19) | Passes, no warnings |
| Run with a stand-in model (byLLM `MockLLM`, canned replies) | Works: turns are stored, the walker gathers context in order, and memory survives a restart |
| Run with a real model (Ollama, `llama3.2` 3B, CPU only) | Works. Answers direct questions ("capital of France" gives "Paris") and keeps memory across restarts. Recalling earlier questions is weak with a 3B model |

## Setup

```sh
pip install jaclang byllm
ollama pull llama3.2          # or any local model; change model_name in main.jac to match
ollama serve                  # if Ollama is not already running
```

## Run

```sh
cd jac-ai
jac run main.jac
```

Type a message and press Enter. Type `quit` to stop.

## Memory

Conversation turns are saved in a `.jac/` folder inside `jac-ai/`. The assistant
remembers them the next time you run it. To make it forget everything, delete
that folder. It is listed in `.gitignore`, so it is never committed.

## Known limits

- **Context is capped** at the last 12 turns. Older turns are still stored, but
  the model does not see them in the prompt.
- **No tools.** It only talks. It cannot browse, run code or read files.
- **Quality depends on the model.** A small local model answers simply. Swap
  `model_name` for a bigger one if your hardware allows it.
- **Single user.** Everything goes into one shared memory.
