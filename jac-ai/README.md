# My AI (Jac)

A small personal assistant written in [Jac](https://www.jac-lang.org/), built on
Jac's own features rather than on Claude. It runs on your computer and you reach
it from your phone over a private network (Tailscale).

| Part | What it is |
| --- | --- |
| `main.jac` | The API. Conversation turns are graph nodes, a walker gathers recent turns, and `by llm()` writes the reply |
| `web.py` | The phone page. Serves `web/index.html` and forwards chats to the API. Standard library only |
| `web/index.html` | The chat screen for your phone |
| `cli.jac` | Optional terminal chat |

Nothing here calls Claude or Anthropic, and no API key is needed. The model runs
on your computer through Ollama.

## Status

| Check | Result |
| --- | --- |
| `jac check` on `main.jac` and `cli.jac` (jaclang 0.16.7, byllm 0.6.19) | Passes, no warnings |
| Model `llama3.1:8b` through Ollama, CPU only | Works. Answers simple factual questions, and recalls earlier turns across restarts. About 5 to 15 seconds per reply |
| API token check | Requests without the right token are refused and write nothing to memory |
| Phone-sized browser test (390 px wide, headless Chromium) | Token prompt, history, sending and receiving all work, with no horizontal scroll |
| Real phone over Tailscale | **Not yet tested.** Do this first (see below) |

Known weak spots, all from the 8B model:
- Questions *about* the conversation are often answered as new questions ("What did I just ask you?").
- It gets an occasional simple fact wrong or refuses it. Asked on its own, the same question was answered correctly every time.

## Setup on your computer

1. Install Python 3.11 or newer, then:
   ```sh
   pip install jaclang byllm
   ```
2. Install [Ollama](https://ollama.com/download), then pull the model:
   ```sh
   ollama pull llama3.1:8b     # about 5 GB
   ```
3. Choose an access token of at least 16 characters. Keep it secret.
   ```sh
   python3 -c "import secrets; print(secrets.token_urlsafe(24))"
   ```

## Run

Open two terminals in the `jac-ai` folder and use the same token in both.

```sh
# Terminal 1: the API (also starts Ollama's model if needed)
AI_ACCESS_TOKEN="paste-your-token" jac start main.jac -n

# Terminal 2: the phone page
AI_ACCESS_TOKEN="paste-your-token" python3 web.py
```

On Windows PowerShell, use `$env:AI_ACCESS_TOKEN="paste-your-token"` instead.

The page is now at `http://localhost:8080` on your computer. For the terminal
chat instead, run `AI_ACCESS_TOKEN="paste-your-token" jac run cli.jac`.

## Use it from your phone (Tailscale)

1. Install [Tailscale](https://tailscale.com/download) on your computer and on
   your phone, and sign in with the same account on both.
2. Find your computer's name in the Tailscale app (for example `my-pc`).
3. On your phone, open `http://my-pc:8080` (or `http://` followed by the
   `100.x.x.x` address Tailscale shows, if the name does not resolve).
4. Enter your token once. The phone keeps it in the browser, and "Sign out" clears it.
5. Optional: add the page to your home screen (Safari: Share, then Add to Home Screen).

Keep both terminals running. If the computer sleeps, the app stops until it wakes.

## Security

- **Use Tailscale, not your home Wi-Fi or the internet.** The phone page is plain
  HTTP. Tailscale encrypts the connection, but on an open network the token could be read.
- **Do not port-forward or expose ports 8000 or 8080** on your router.
- `jac start` listens on every network interface (0.0.0.0), so port 8000 is reachable
  on your local network too. It refuses every request without the token, but keep your
  firewall on and keep the token secret.
- If `AI_ACCESS_TOKEN` is missing or shorter than 16 characters, the API refuses everything.

## Memory

Conversation turns are saved in a `.jac/` folder inside `jac-ai/`. The assistant
remembers them across restarts. To make it forget everything, stop the API and delete
that folder. It is listed in `.gitignore`, so it is never committed.

## Known limits

- **Context is capped** at the last 12 turns. Older turns are still stored, but the model does not see them.
- **No tools.** It only talks. It cannot browse, run code or read files.
- **One shared memory** for everyone who has the token.
- **Quality depends on the model.** A larger Ollama model will do better if your computer can run one.
