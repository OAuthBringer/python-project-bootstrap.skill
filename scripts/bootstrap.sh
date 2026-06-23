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
mkdir -p "$PROJECT_NAME"/{src/"$PACKAGE_NAME",tests,scripts,.github/workflows}
cd "$PROJECT_NAME"

# ─── uv init ─────────────────────────────────────────────────────────────────
uv init --name "$PROJECT_NAME" --python 3.14 --no-readme --vcs git .

# Remove the default hello.py uv creates
rm -f hello.py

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

[env]
UV_PROJECT_ENVIRONMENT = ".venv"

[tasks.test]
description = "Run tests with coverage"
run = "uv run pytest"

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
cat > AGENTS.md << EOF
# $PROJECT_NAME — Agent Context

## Stack
- Python 3.14
- Package manager: uv (never use pip directly)
- Task runner: mise
- Linter/formatter: ruff
- Type checker: mypy (strict)
- Tests: pytest with coverage

## Task Commands
Always use mise tasks — never run tools directly.

| Task              | Command            | Description              |
|-------------------|--------------------|--------------------------|
| Run tests         | \`mise run test\`    | pytest with coverage     |
| Lint              | \`mise run lint\`    | ruff check + format check|
| Auto-format       | \`mise run fmt\`     | ruff format              |
| Type check        | \`mise run typecheck\`| mypy strict             |
| Run app           | \`mise run dev\`     | run main entry point     |
| Full CI check     | \`mise run check\`   | lint + typecheck + test  |
| Clean             | \`mise run clean\`   | remove all artifacts     |

## Project Layout
\`\`\`
src/$PACKAGE_NAME/     # All application code lives here
tests/                 # Mirror src structure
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
EOF

# ─── CONTRIBUTING.md ─────────────────────────────────────────────────────────
cat > CONTRIBUTING.md << EOF
# Contributing to $PROJECT_NAME

## Setup

Prerequisites: [mise](https://mise.jdx.dev/) and [uv](https://docs.astral.sh/uv/)

\`\`\`bash
git clone <repo>
cd $PROJECT_NAME
mise trust
uv sync
\`\`\`

## Development Workflow

All tasks run through mise:

\`\`\`bash
mise run test       # run tests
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
EOF

# ─── GitHub Actions CI ───────────────────────────────────────────────────────
cat > .github/workflows/ci.yml << 'EOF'
name: CI

on:
  push:
    branches: [main]
  pull_request:
    branches: [main]

jobs:
  check:
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v4

      - name: Install mise
        uses: jdx/mise-action@v2

      - name: Install uv
        uses: astral-sh/setup-uv@v4
        with:
          enable-cache: true

      - name: Install dependencies
        run: uv sync

      - name: Lint
        run: mise run lint

      - name: Type check
        run: mise run typecheck

      - name: Test
        run: mise run test
EOF

# ─── Install deps ────────────────────────────────────────────────────────────
echo "→ Installing dependencies"
uv sync

echo ""
echo "✓ $PROJECT_NAME bootstrapped successfully"
echo ""
echo "Next steps:"
echo "  cd $PROJECT_NAME"
echo "  mise trust"
echo "  mise run test"
