# Claudio

A Flutter recreation of the Claude chat experience: warm cream-and-terracotta
palette, conversations in the sidebar, token-by-token streaming — free, no
sign-up, and no payment anywhere.

The free cloud model has the provider's limit (1 message every 45 s, up to 100
per day). The local **Claudio** model — Qwen2.5-Coder 1.5B tuned for this app —
runs on your machine with **no message cap and no provider filter**, because the
request never leaves it. The app switches to the local model automatically when
Ollama is running.

There are no paid models and no credit cards. It talks to the free model out of
the box, and to the local unlimited model when it is available.

> The public page cannot call `127.0.0.1`: browsers block public sites from
> reaching loopback addresses (Local Network Access). Unlimited mode runs from
> `run.ps1` or the desktop build, where the page is local.

![Chat with markdown code](docs/chat-en.png)

## Run

**Ready to use (web):**

```powershell
.\run.ps1
```

Opens at `http://127.0.0.1:8787`. The first run compiles the app.

**Unlimited local model (one time):**

```powershell
ollama pull qwen2.5-coder:1.5b
ollama create claudio -f Modelfile
.\run.ps1
```

`run.ps1` starts Ollama if needed and opens the app; the model picker shows
**Claudio — unlimited · no cloud filter**.

**Development (hot reload):**

```powershell
.\dev.ps1
```

**Manual builds:**

```powershell
flutter build web --release
flutter build windows --release   # needs Visual Studio C++ and Developer Mode
```

## Features

- **GPT-6 Luna via Pollinations**: free, no key, no account. The provider caps
  it at 1 message every 45 s and 100 per day.
- **Claudio local** (`claudio` in Ollama): unlimited, offline, and unfiltered by
  any provider. The app selects it automatically when Ollama answers.
- Streaming with stop, retry, and a collapsible reasoning block.
- Conversations stored on device: search, pin, rename, delete, export as Markdown.
- Full Markdown: headings, lists, tables, quotes, code blocks with copy, links.
- Attachments: images (downscaled before upload) and text/code files.
- Light/dark/system theme, **English by default with a Portuguese switch in
  Settings**, font scale, and system prompt presets (Default, Code, Game dev).
- Responsive layout: sidebar on desktop, drawer on phones.
- Web deploy through GitHub Pages (the `gh-pages` branch).

## Platforms

| Platform | Status |
|---|---|
| Web | ✅ built and tested |
| Windows | pending — needs Visual Studio Build Tools (C++) and Developer Mode |
| Linux | pending — build via WSL or GitHub Actions (no cross-compile on Windows) |
| Android | pending — needs Android SDK + JDK |
| iOS/macOS | pending — needs macOS or a macOS runner in CI |

## Models

| Provider | Key | Limit | Model |
|---|---|---|---|
| Pollinations | none | 1 msg/45 s, 100/day | GPT-6 Luna |
| Ollama local | none | none (your hardware) | `claudio` (built from this repo) |
| Custom endpoint | optional | depends on your server | any OpenAI-compatible |

All three are free. The default works without creating an account. Only the
local model is genuinely unlimited; the cloud free tier is rate-limited by
Pollinations.

### Why paid models are not listed

- **GPT-6.3 Astra** is a paid OpenRouter model (about $8/$40 per 1M tokens).
- OpenRouter `:free` models and Groq's free tier have provider rate limits, so
  they are not "unlimited" either.
- Anthropic's API is paid per token.

None of them are bundled, so nobody can pick a model and be asked for money.
The **Game dev** preset helps with mods, tools and single-player trainers; the
assistant is instructed not to help cheat in online games or bypass anti-cheat.

## Language

The interface ships in English. **Settings → Language** switches to Portuguese
and back; the choice is stored on the device. The assistant replies in whatever
language you write in, regardless of the UI language.

## Privacy

- Chats and settings live in local storage, not on a server.
- On the web, attached images are session-only (browser `localStorage` is too
  small); the rest of the history persists.
- Messages go straight to the provider you pick — no middleman.

## License

MIT — see [LICENSE](LICENSE). The app is an independent interface, not
affiliated with Anthropic; Claude model names belong to their owners.

## Português

Recriação de interface feita em Flutter. O modelo grátis de nuvem tem o limite
do provedor (1 mensagem a cada 45 s, até 100 por dia). O modelo local
**Claudio** (Qwen2.5-Coder 1.5B ajustado) roda na sua máquina: mensagens
ilimitadas e sem filtro de provedor, porque nada sai do computador. O app troca
para ele sozinho quando o Ollama responde.

Para conversas **ilimitadas**, rode `ollama create claudio -f Modelfile` e abra
com `.\run.ps1`. O site público não alcança o `127.0.0.1` (o navegador bloqueia
páginas públicas acessando loopback); o modo ilimitado roda no app local.
Não há modelo pago, cartão de crédito nem cobrança em lugar nenhum.

A interface vem em inglês e pode ser trocada para português em
**Configurações → Idioma**. Conversas e preferências ficam no dispositivo.

```powershell
.\run.ps1   # http://127.0.0.1:8787
```
