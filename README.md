<img src="https://raw.githubusercontent.com/JD3M0N/JD3M0N/main/assets/cover-stage.png" width="480" alt="Pixel art theatre stage with three characters">

# BiPlan-Forge

**Story generation with LLM agents: a plan decides what happens, and characters with their own memory decide how.**

Bachelor's thesis in Computer Science, University of Havana, 2026.

## How it works

```text
request → plan (DAG) → script → performance (director + actors) → log → narrator → story
             top-down                    bottom-up                         discourse
```

- **Plan.** Agents build the world, the characters and an event graph. The graph is validated as a DAG, and its errors are fed back to the model so it can repair the plan.
- **Performance.** Each character acts knowing only what it has witnessed. Actors never see the script or future scenes.
- **Narration.** A narrator turns the record of the performance into prose.

The project compares two approaches: **top-down** (plan, then write) and **hybrid** (plan, act it out, then narrate).

## What is in the repo

| Folder | Contents |
| --- | --- |
| `packages/core` | Shared configuration, model access and command help |
| `packages/stagecraft` | The story generator |
| `packages/evaluation` | Studies, metrics, judge and thesis tables |
| `apps/studio` | Local web interface to create, read and compare stories |
| `apps/telegram` | Telegram bot to create stories and compare them blind |
| `docs` | Technical summary and architecture notes (in Spanish) |

## Getting started

Requires Python 3.12 or 3.15. On Windows:

```powershell
.\setup.ps1
```

Copy `.env.example` to `.env` and set `GEMINI_API_KEY`. The bot also needs `TELEGRAM_BOT_TOKEN`.

```powershell
asg-studio     # web interface at http://127.0.0.1:8765
asg-telegram   # Telegram bot
asg help       # every command
```

## Read more

- [Technical summary](docs/resumen.md)
- [Architecture](docs/architecture)
- [Evaluation](packages/evaluation/README.md) and [how the thesis tables are produced](docs/resultados_tesis.md)

**Built with** Python, Gemini API, Pydantic, FastAPI and Pytest.
