# Terminal chat for the assistant. Run it with:
#   AI_ACCESS_TOKEN=<your token> jac run cli.jac
# The web API lives in main.jac and is started with:
#   AI_ACCESS_TOKEN=<your token> jac start main.jac -n

import os;
import from main { Ask }

with entry {
    token: str = os.environ.get("AI_ACCESS_TOKEN", "");
    print("Type a message, or 'quit' to stop.");
    while True {
        question: str = input("you> ");
        if question == "quit" {
            break;
        }
        result = root spawn Ask(question=question, token=token);
        print("ai> " + result.reports[0]);
    }
}
