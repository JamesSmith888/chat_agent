# chat_agent

A mobile-first AI chat application with a built-in autonomous Agent.

## What this is

A production-grade, iteratively developed AI chat tool for iOS and Android.
The long-term goal is an on-device Agent capable of reading and operating the mobile UI.
Development starts with a solid chat foundation and grows toward full agent capability.

## Architecture

| Service | Tech Stack | Responsibility |
|---|---|---|
| `flutter/` | Flutter / Dart | Mobile UI client |
| `python/` | Python / FastAPI / LangGraph | AI & Agent layer |
| `java/` | Java / Spring Boot 3 | Business logic & persistence |

## For AI Coding Agents

See [AGENTS.md](./AGENTS.md) — the authoritative guide covering architecture,
setup commands, coding standards, and update rules.

## Quick Start

**Flutter**
```bash
cd flutter && flutter pub get && flutter run
```

**Python AI service**
```bash
cd python && python -m venv .venv && source .venv/bin/activate
pip install -r requirements.txt && uvicorn app.main:app --reload --port 8001
```

**Java business service**
```bash
cd java && ./mvnw spring-boot:run
```
# chat_agent
