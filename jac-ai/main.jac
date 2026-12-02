# My AI: a small personal assistant built from Jac's own features.
#
#   - Object-Spatial graph: each message is a `Turn` node linked from the root,
#     so the conversation is a graph that a walker can travel.
#   - Walker: `Ask` travels the graph to gather recent context, then answers.
#   - `by llm()`: the reply is written by a local open-weights model through
#     byLLM. No Claude or Anthropic code or API key is used anywhere here.
#
# Checked with `jac check` against jaclang 0.16.7 and byllm 0.6.19.
# Not yet run end to end against a real model. See README.md.

import from byllm.lib { Model }

# Local model served by Ollama (https://ollama.com). Pull it first:
#   ollama pull llama3.2
glob llm: Model = Model(model_name="ollama/llama3.2");

node Turn {
    has seq: int;
    has role: str;
    has text: str;
}

def by_seq(t: Turn) -> int {
    return t.seq;
}

def reply(history: str, question: str) -> str by llm();
sem reply = "You are a helpful personal assistant. Answer the user's latest question directly and briefly. Use the earlier conversation only when the question refers to it. Reply with your answer alone: do not prefix it with 'assistant:' and do not repeat the conversation.";

walker Ask {
    has question: str;
    has reports: list[str] = [];

    can start with Root entry {
        # Graph neighbours have no guaranteed order, so sort by sequence number.
        turns: list[Turn] = sorted([here -->[?:Turn]], key=by_seq);

        # Only the most recent turns go into the prompt, to keep it bounded.
        history: str = "";
        for turn in turns[-12:] {
            history += turn.role + ": " + turn.text + "\n";
        }

        answer: str = reply(history, self.question);

        n: int = len(turns);
        here ++> Turn(seq=n, role="user", text=self.question);
        here ++> Turn(seq=n + 1, role="assistant", text=answer);
        report answer;
    }
}

with entry {
    print("Type a message, or 'quit' to stop.");
    while True {
        question: str = input("you> ");
        if question == "quit" {
            break;
        }
        result = root spawn Ask(question=question);
        print("ai> " + result.reports[0]);
    }
}
