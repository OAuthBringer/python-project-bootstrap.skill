---
name: python-project-bootstrap
description: Bootstraps a new opinionated Python project with uv, mise, ruff, mypy, and pytest. Generates project structure, mise tasks, pyproject.toml, AGENTS.md, CONTRIBUTING.md, and .gitignore. Use when starting a new Python project from scratch or when asked to scaffold, initialize, or create a new project.
---

# Python Project Bootstrap

Creates a fully configured Python 3.14 project with:
- uv for dependency and environment management
- mise for task running and Python version pinning
- ruff for linting and formatting
- mypy for type checking
- pytest for testing
- src layout
- AGENTS.md for agent context
- CONTRIBUTING.md for human contributors

## Prerequisites

Verify these are installed before bootstrapping:

```bash
mise --version
uv --version
```

If either is missing, stop and tell the user.

## Usage

```bash
./scripts/bootstrap.sh <project-name>
```

## What Gets Created

See [project layout reference](references/project-layout.md) for the full structure.

## After Bootstrap

Once the script completes:

1. `cd <project-name>`
2. Run `mise trust` to trust the mise config
3. Run `mise generate github-action --write --task=check` to create the CI workflow
4. Run `mise run test` to verify the setup is working
5. The project is ready — no further configuration needed

## Important Rules

- Always use the script — do not manually scaffold files
- Project name must be lowercase, hyphens allowed, no spaces
- If the target directory already exists, stop and ask the user
- After bootstrap, read the generated AGENTS.md before doing any further work in the project
