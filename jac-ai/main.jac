# My AI: a small personal assistant built from Jac's own features.
#
#   - Object-Spatial graph: each message is a `Turn` node linked from the root,
#     so the conversation is a graph that a walker can travel.
#   - Walker: `Ask` travels the graph to gather recent context, then answers.
#   - `by llm()`: the reply is written by a local open-weights model through
#     byLLM. No Claude or Anthropic code or API key is used anywhere here.
#
# STATUS: UNVERIFIED. This file has not been compiled or run yet. See README.md.

import from jaclang.byllm.lib { Model }

# Local model served by Ollama (https://ollama.com). Pull it first:
#   ollama pull llama3.2
glob llm = Model(model_name="ollama/llama3.2");

node Turn {
    has role: str;
    has text: str;
}

def reply(history: str, question: str) -> str by llm();

walker Ask {
    has question: str;

    can start with Root entry {
        # Only the most recent turns go into the prompt, to keep it bounded.
        turns = [-->];
        history = "";
        for turn in turns[-12:] {
            history += turn.role + ": " + turn.text + "\n";
        }

        answer = reply(history, self.question);

        here ++> Turn(role="user", text=self.question);
        here ++> Turn(role="assistant", text=answer);
        report answer;
    }
}

with entry {
    print("Type a message, or 'quit' to stop.");
    while True {
        question = input("you> ");
        if question == "quit" {
            break;
        }
        result = root spawn Ask(question=question);
        print("ai> " + result.reports[0]);
    }
}
