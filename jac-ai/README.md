# My AI (Jac)

A small personal assistant written in [Jac](https://www.jac-lang.org/), built on
Jac's own features rather than on Claude:

| Feature | Used for |
| --- | --- |
| Object-Spatial graph (`node`, `root`, `++>`) | Storing the conversation as a graph, saved to disk |
| Walker (`walker Ask`) | Travelling the graph to collect the recent turns |
| `by llm(conversation=...)` (byLLM) | Sending those turns to a local model as chat messages |

Nothing in this project calls Claude or Anthropic, and no API key is needed.
The model runs on your own machine through Ollama.

## Status

| Check | Result |
| --- | --- |
| `jac check main.jac` (jaclang 0.16.7, byllm 0.6.19) | Passes, no warnings |
| Run with `llama3.1:8b` through Ollama, CPU only | Works. Direct questions are answered correctly ("capital of France" gives "Paris"), earlier turns are recalled, and memory survives a restart |
| Known weak spot | Questions *about* the conversation are often answered as if they were new questions. For example, "What did I just ask you?" |

A reply takes about 5 to 15 seconds on a 4-core CPU with no GPU.

## Setup

```sh
pip install jaclang byllm
ollama pull llama3.1:8b       # about 5 GB; change model_name in main.jac to use another model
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
  the model does not see them.
- **No tools.** It only talks. It cannot browse, run code or read files.
- **Recall of earlier messages is imperfect** with an 8B model. Larger models do better.
- **Single user.** Everything goes into one shared memory.
