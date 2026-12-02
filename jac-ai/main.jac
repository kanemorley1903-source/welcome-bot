# My AI: a small personal assistant built from Jac's own features.
#
#   - Object-Spatial graph: each message is a `Turn` node linked from the root,
#     so the conversation is a graph that a walker can travel. It is saved to
#     disk, so memory survives restarts.
#   - Walker: `Ask` travels the graph to collect the recent turns, then asks.
#   - `by llm()` with `conversation=`: byLLM sends the recent turns as real
#     chat messages, so the model sees the conversation in its own format.
#   - The model is a local open-weights model served by Ollama. No Claude or
#     Anthropic code or API key is used anywhere here.
#
# Checked with `jac check` against jaclang 0.16.7 and byllm 0.6.19.
# Run end to end with llama3.1:8b through Ollama. See README.md.

import os;
import from byllm.lib { Model }

# Local model served by Ollama (https://ollama.com). Pull it first:
#   ollama pull llama3.1:8b
glob llm: Model = Model(model_name="ollama/llama3.1:8b");

# Every walker below is public, so each call must carry this secret.
# Start the API with AI_ACCESS_TOKEN set (at least 16 characters).
# If it is not set, every call is refused.
glob ACCESS_TOKEN: str = os.environ.get("AI_ACCESS_TOKEN", "");

# Reported instead of an answer when the token is missing or wrong.
glob DENIED: str = "ACCESS_DENIED";

def token_ok(given: str) -> bool {
    return len(ACCESS_TOKEN) >= 16 and given == ACCESS_TOKEN;
}

node Turn {
    has seq: int;
    has role: str;
    has text: str;
}

def by_seq(t: Turn) -> int {
    return t.seq;
}

# The chat history byLLM sends with each call. The walker rebuilds it from
# the graph before every question. byLLM appends the new exchange to it.
glob history: list[dict] = [];

def chat(message: str) -> str by llm(
    conversation=history,
    system_prompt="You are a helpful personal assistant. Answer the latest message directly and briefly.",
    temperature=0.3
);

walker:pub History {
    has token: str = "";
    has reports: list[list[dict]] = [];

    can start with Root entry {
        if not token_ok(self.token) {
            report [{"role": "error", "text": DENIED}];
            disengage;
        }
        turns: list[Turn] = sorted([here -->[?:Turn]], key=by_seq);
        recent: list[dict] = [];
        for turn in turns[-40:] {
            recent.append({"role": turn.role, "text": turn.text});
        }
        report recent;
    }
}

walker:pub Ask {
    has question: str;
    has token: str = "";
    has reports: list[str] = [];

    can start with Root entry {
        if not token_ok(self.token) {
            report DENIED;
            disengage;
        }

        # Graph neighbours have no guaranteed order, so sort by sequence number.
        turns: list[Turn] = sorted([here -->[?:Turn]], key=by_seq);

        # Rebuild the chat history from the last 12 stored turns.
        history.clear();
        for turn in turns[-12:] {
            history.append({"role": turn.role, "content": turn.text});
        }

        answer: str = chat(self.question);

        n: int = len(turns);
        here ++> Turn(seq=n, role="user", text=self.question);
        here ++> Turn(seq=n + 1, role="assistant", text=answer);
        report answer;
    }
}

