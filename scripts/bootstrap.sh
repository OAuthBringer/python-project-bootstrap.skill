#!/usr/bin/env bash
set -euo pipefail

# ─── Args ────────────────────────────────────────────────────────────────────
PROJECT_NAME="${1:-}"
if [[ -z "$PROJECT_NAME" ]]; then
  echo "Usage: bootstrap.sh <project-name>" >&2
  exit 1
fi

# Validate name: lowercase, alphanumeric + hyphens only
if [[ ! "$PROJECT_NAME" =~ ^[a-z][a-z0-9-]*$ ]]; then
  echo "Error: project name must be lowercase alphanumeric with hyphens (e.g. my-project)" >&2
  exit 1
fi

# Package name = hyphens → underscores
PACKAGE_NAME="${PROJECT_NAME//-/_}"

if [[ -d "$PROJECT_NAME" ]]; then
  echo "Error: directory '$PROJECT_NAME' already exists" >&2
  exit 1
fi

echo "→ Bootstrapping $PROJECT_NAME"

# ─── Directory Structure ─────────────────────────────────────────────────────
mkdir -p "$PROJECT_NAME"/{src/"$PACKAGE_NAME",tests,scripts}
cd "$PROJECT_NAME"

# ─── uv init ─────────────────────────────────────────────────────────────────
uv init --name "$PROJECT_NAME" --python 3.14 --no-readme --vcs git .

# Remove the default files uv creates (hello.py + main.py)
rm -f hello.py main.py

# ─── src layout ──────────────────────────────────────────────────────────────
cat > "src/$PACKAGE_NAME/__init__.py" << EOF
"""$PROJECT_NAME"""

__all__: list[str] = []
EOF

cat > "src/$PACKAGE_NAME/main.py" << EOF
"""Entry point for $PROJECT_NAME."""

import logging

logger = logging.getLogger(__name__)


def main() -> None:
    logger.info("Starting $PROJECT_NAME")


if __name__ == "__main__":
    logging.basicConfig(level=logging.INFO)
    main()
EOF

# ─── pytest.ini ──────────────────────────────────────────────────────────────
# pytest.ini is needed so ptw (pytest-watch) picks up an INI config instead
# of pyproject.toml. ptw uses configparser which can't parse TOML.
cat > pytest.ini << 'EOF'
[pytest]
testpaths = tests
addopts = --cov=src --cov-report=term-missing -v
EOF

# ─── Tests ───────────────────────────────────────────────────────────────────
cat > tests/__init__.py << 'EOF'
EOF

cat > tests/test_main.py << EOF
"""Tests for $PACKAGE_NAME.main."""

from $PACKAGE_NAME.main import main


def test_main_runs() -> None:
    """Smoke test: main() runs without error."""
    main()
EOF

# ─── pyproject.toml ──────────────────────────────────────────────────────────
cat > pyproject.toml << EOF
[project]
name = "$PROJECT_NAME"
version = "0.1.0"
description = ""
requires-python = ">=3.14"
dependencies = []

[project.scripts]
$PROJECT_NAME = "$PACKAGE_NAME.main:main"

[build-system]
requires = ["hatchling"]
build-backend = "hatchling.build"

[tool.hatch.build.targets.wheel]
packages = ["src/$PACKAGE_NAME"]

[dependency-groups]
dev = [
    "pytest>=8.0",
    "pytest-cov>=5.0",
    "pytest-watch>=4.2",
    "mypy>=1.10",
    "ruff>=0.4",
]

[tool.ruff]
line-length = 100
target-version = "py314"

[tool.ruff.lint]
select = ["E", "F", "I", "UP", "B", "SIM", "ANN"]


[tool.ruff.lint.per-file-ignores]
"tests/*" = ["ANN"]

[tool.mypy]
python_version = "3.14"
strict = true
files = ["src"]

[tool.pytest.ini_options]
testpaths = ["tests"]
addopts = "--cov=src --cov-report=term-missing -v"
EOF

# ─── mise.toml ───────────────────────────────────────────────────────────────
cat > mise.toml << EOF
[tools]
python = "3.14"
uv = "latest"

[env]
UV_PROJECT_ENVIRONMENT = ".venv"

[tasks.test]
description = "Run tests with coverage"
run = "uv run pytest"

[tasks.watch]
description = "Watch tests with ptw"
run = "uv run ptw"

[tasks.lint]
description = "Lint and format check"
run = [
    "uv run ruff check src tests",
    "uv run ruff format --check src tests",
]

[tasks.fmt]
description = "Auto-format code"
run = "uv run ruff format src tests"

[tasks.typecheck]
description = "Run mypy type checking"
run = "uv run mypy"

[tasks.dev]
description = "Run the application"
run = "uv run python -m src.$PACKAGE_NAME.main"

[tasks.clean]
description = "Remove build artifacts and caches"
run = [
    "rm -rf .venv dist build .pytest_cache .mypy_cache .ruff_cache",
    "find . -type d -name __pycache__ -exec rm -rf {} + 2>/dev/null || true",
]

[tasks.check]
description = "Run lint + typecheck + test (full CI suite)"
depends = ["lint", "typecheck", "test"]
EOF

# ─── .gitignore ──────────────────────────────────────────────────────────────
cat > .gitignore << 'EOF'
# Python
__pycache__/
*.py[cod]
*.pyo
*.pyd
.Python
*.egg-info/
dist/
build/
.eggs/

# Virtual environments
.venv/
venv/
env/

# Testing
.pytest_cache/
.coverage
htmlcov/
coverage.xml

# Type checking
.mypy_cache/

# Linting
.ruff_cache/

# Mise
.mise.local.toml

# IDE
.vscode/
.idea/
*.swp
*.swo

# OS
.DS_Store
Thumbs.db

# Secrets
.env
.env.*
!.env.example
*.pem
*.key
EOF

# ─── AGENTS.md ───────────────────────────────────────────────────────────────
cat > AGENTS.md << 'AGENTS_EOF'
# __PROJECT_NAME__ — Agent Context

## Stack
- Python 3.14
- Package manager: uv (never use pip directly)
- Task runner: mise
- Linter/formatter: ruff
- Type checker: mypy (strict)
- Tests: pytest with coverage

## Task Commands
Always use mise tasks — never run tools directly.

| Task              | Command            | Description                      |
|-------------------|--------------------|----------------------------------|
| Run tests         | \`mise run test\`    | pytest with coverage             |
| Watch tests       | \`mise run watch\`   | ptw — auto-retest on file change |
| Lint              | \`mise run lint\`    | ruff check + format check        |
| Auto-format       | \`mise run fmt\`     | ruff format                      |
| Type check        | \`mise run typecheck\`| mypy strict                     |
| Run app           | \`mise run dev\`     | run main entry point             |
| Full CI check     | \`mise run check\`   | lint + typecheck + test          |
| Clean             | \`mise run clean\`   | remove all artifacts             |

## Project Layout
\`\`\`
src/__PACKAGE_NAME__/     # All application code lives here
tests/                 # Mirror src structure
pytest.ini             # pytest config (required for ptw compatibility)
\`\`\`

## Adding Dependencies
\`\`\`bash
uv add <package>           # runtime dependency
uv add --dev <package>     # dev dependency
\`\`\`

## Conventions
- Type-annotate all function signatures
- Write tests in tests/ mirroring src/ structure
- Use logging not print()
- Conventional commits: feat:, fix:, chore:, refactor:, test:, docs:
- Never commit secrets or credentials

## CI/CD
Generate the GitHub Actions workflow with mise:

\`\`\`bash
mise generate github-action --write --task=check
\`\`\`

This creates `.github/workflows/ci.yml` that runs `mise run check` (lint + typecheck + test) on push and PR.

## Design Principles

### Separation of Concerns
Every module and class should have a single, well-defined responsibility.

**Example — HTTP client + service:**
```python
# src/myproject/client.py
# Single responsibility: HTTP communication with an external API
class APIClient:
    def __init__(self, base_url: str, api_key: str) -> None: ...
    def get_user(self, user_id: str) -> dict: ...
    def create_order(self, payload: dict) -> dict: ...

# src/myproject/service.py
# Single responsibility: business logic, composition of clients
class OrderService:
    def __init__(self, client: APIClient) -> None: ...
    def place_order(self, user_id: str, items: list[dict]) -> dict: ...
```

This pattern yields:
- **Reusability** — the client is reusable across services
- **Unit testability** — inject a mock `APIClient` to test `OrderService` in isolation
- **Modularity** — swap implementations (e.g., retry client, mock client) without touching business logic

### DRY (Don't Repeat Yourself)
When you find yourself copying logic across two or more places, extract it:
- Shared logic → a standalone function or utility module
- Shared configuration → a single source of truth (env vars, config class)
- Shared error handling → a centralized exception hierarchy

### Cyclomatic Complexity
- Keep functions focused: if a function does more than one thing, split it
- Prefer early returns and guard clauses over deep nesting
- Aim for functions under 30 lines and classes under 200 lines as a rough guideline
- If you need a comment to explain what a function does, the function is probably too large

### Module Organization
```
src/myproject/
├── __init__.py          # Public API surface
├── client.py            # External service clients (HTTP, gRPC, etc.)
├── service.py           # Business logic, composes clients
├── models.py            # Data classes / Pydantic models
├── exceptions.py        # Custom exception hierarchy
├── config.py            # Configuration loading (env vars, defaults)
└── main.py              # Entry point — thin, wires things together
```

### Testing Strategy
- Test business logic (services) with mocked dependencies
- Test clients (HTTP, DB) with integration tests or moto/boto3 mocks for AWS
- Never test private implementation details — test observable behavior
AGENTS_EOF
sed -i '' "s/__PROJECT_NAME__/$PROJECT_NAME/g; s/__PACKAGE_NAME__/$PACKAGE_NAME/g" AGENTS.md

# ─── CONTRIBUTING.md ─────────────────────────────────────────────────────────
cat > CONTRIBUTING.md << 'CONTRIB_EOF'
# Contributing to __PROJECT_NAME__

## CI/CD
Generate the GitHub Actions workflow with mise:

\`\`\`bash
mise generate github-action --write --task=check
\`\`\`

This creates `.github/workflows/ci.yml` that runs `mise run check` (lint + typecheck + test) on push and PR.

## Setup

Prerequisites: [mise](https://mise.jdx.dev/) and [uv](https://docs.astral.sh/uv/)

\`\`\`bash
git clone <repo>
cd __PROJECT_NAME__
mise trust
uv sync
\`\`\`

## Development Workflow

All tasks run through mise:

\`\`\`bash
mise run test       # run tests
mise run watch      # auto-retest on file change (ptw)
mise run lint       # check linting
mise run fmt        # auto-format
mise run typecheck  # type check
mise run check      # full CI suite (lint + typecheck + test)
\`\`\`

## Decisions

**Why uv?** Fast, single-tool replacement for pip + venv + pip-tools. Deterministic installs.

**Why mise?** Single config for Python version pinning and task running. Replaces pyenv + Makefile.

**Why ruff?** Replaces black + isort + flake8 in one tool. 10-100x faster.

**Why src layout?** Prevents accidental imports of local source over installed package. Forces proper install.

## Design Principles

This project follows two core principles:

### Separation of Concerns
Modules and classes own a single responsibility. An HTTP client that talks to an external API lives in its own module (`client.py`). Services that consume that client live in separate modules (`service.py`). This makes code reusable, testable, and easy to reason about.

### DRY
Copy-pasted logic gets extracted into shared functions or utilities. Configuration lives in one place. Error handling is centralized. If you see the same pattern twice, make it a function.

### Low Cyclomatic Complexity
Functions are small and focused. Early returns and guard clauses replace deep nesting. As a rough guideline: functions under 30 lines, classes under 200 lines. If a function needs a comment to explain what it does, it's probably too large.

## Commit Style

Conventional commits required:

- \`feat: add new feature\`
- \`fix: correct a bug\`
- \`chore: update dependencies\`
- \`refactor: restructure without behaviour change\`
- \`test: add or update tests\`
- \`docs: documentation only\`

## Branch Strategy

- \`main\` — always deployable
- Feature branches: \`feat/<name>\`
- Fix branches: \`fix/<name>\`
CONTRIB_EOF
sed -i '' "s/__PROJECT_NAME__/$PROJECT_NAME/g" CONTRIBUTING.md



# ─── Install deps ────────────────────────────────────────────────────────────
echo "→ Installing dependencies"
uv sync

echo ""
echo "✓ $PROJECT_NAME bootstrapped successfully"
echo ""
echo "Next steps:"
echo "  cd $PROJECT_NAME"
echo "  mise trust"
echo "  mise generate github-action --write --task=check"
