# Project Layout Reference

After running bootstrap.sh, the project looks like this:

```
<project-name>/
├── .github/
│   └── workflows/
│       └── ci.yml              # GitHub Actions: lint + typecheck + test
├── src/
│   └── <package_name>/
│       ├── __init__.py         # Public API surface (__all__)
│       └── main.py             # Entry point
├── tests/
│   ├── __init__.py
│   └── test_main.py            # Mirror src structure
├── scripts/                    # Utility scripts (not application code)
├── .gitignore
├── AGENTS.md                   # Agent context — read this first
├── CONTRIBUTING.md             # Human contributor guide
├── mise.toml                   # Python version + task definitions
└── pyproject.toml              # Project metadata, deps, tool config
```

## Key Files

### mise.toml
Defines Python version (3.14) and all runnable tasks. This is the single source of truth for how to run things.

### pyproject.toml
Single config file for: project metadata, runtime deps, dev deps, ruff, mypy, pytest. No setup.cfg, no tox.ini, no separate .mypy.ini.

### AGENTS.md
Agent-facing context: task commands, layout, conventions. Read this before doing any work in the project.

### src/<package>/
All application code. The src layout means the package is only importable after `uv sync` installs it — prevents subtle import path bugs.

## Adding New Modules

```
src/<package>/
├── __init__.py
├── main.py
└── <new_module>.py      ← add here

tests/
├── __init__.py
├── test_main.py
└── test_<new_module>.py ← mirror it here
```

## Environment

The virtual environment lives at `.venv/` and is managed entirely by uv. Never activate it manually — `uv run` handles it, and mise tasks use `uv run` internally.
