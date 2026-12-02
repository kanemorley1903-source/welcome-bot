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

## Status: not yet verified

This code has **not been compiled or run**. It was written from search snippets,
because the official Jac docs were not reachable from the environment it was
written in. Treat it as a starting point and check these first:

1. `jac check main.jac` compiles the file without running it.
2. `import from jaclang.byllm.lib { Model }`: newer byLLM releases use this path,
   older ones use `byllm.lib`. Use whichever your installed version accepts.
3. `result.reports[0]`: confirm that a walker spawn result exposes `.reports`.
4. `here ++> Turn(...)`: confirm this creates and connects a node in your Jac version.
5. The model string `ollama/llama3.2`: confirm the LiteLLM format your byLLM version expects.

## Setup

```sh
pip install jaclang
jac install byllm            # the by llm() plugin; name per the byLLM docs
ollama pull llama3.2         # any local model works; change model_name to match
```

## Run

```sh
cd jac-ai
jac run main.jac
```

Type a message and press Enter. Type `quit` to stop.

## Known limits

- **Memory lasts only for one run.** The graph lives in process memory, so it
  is gone when the program exits. Saving it is the next thing to add.
- **Context is capped** at the last 12 turns, so long conversations forget older ones.
- **No tools.** It only talks. It cannot browse, run code or read files.
- **Quality depends on the model.** A small local model answers simply. Swap
  `model_name` for a bigger one if your hardware allows it.
