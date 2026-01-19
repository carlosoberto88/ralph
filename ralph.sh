#!/bin/bash
# Ralph Wiggum - Long-running AI agent loop
# Usage: ./ralph.sh [max_iterations]
# Env:
#   RALPH_CLI=codex|claude (default: codex)
#   RALPH_DOCKER=1 (use Docker Desktop sandbox with claude, requires Docker Desktop 4.50+)
#   RALPH_CMD="codex [args]" (overrides RALPH_CLI; must accept prompt on stdin)

set -e

MAX_ITERATIONS=${1:-10}
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "$SCRIPT_DIR/../.." && pwd)"
PRD_FILE="$SCRIPT_DIR/prd.json"
PROGRESS_FILE="$SCRIPT_DIR/progress.txt"
ARCHIVE_DIR="$SCRIPT_DIR/archive"
LAST_BRANCH_FILE="$SCRIPT_DIR/.last-branch"

# Archive previous run if branch changed
if [ -f "$PRD_FILE" ] && [ -f "$LAST_BRANCH_FILE" ]; then
  CURRENT_BRANCH=$(jq -r '.branchName // empty' "$PRD_FILE" 2>/dev/null || echo "")
  LAST_BRANCH=$(cat "$LAST_BRANCH_FILE" 2>/dev/null || echo "")
  
  if [ -n "$CURRENT_BRANCH" ] && [ -n "$LAST_BRANCH" ] && [ "$CURRENT_BRANCH" != "$LAST_BRANCH" ]; then
    # Archive the previous run
    DATE=$(date +%Y-%m-%d)
    # Strip "ralph/" prefix from branch name for folder
    FOLDER_NAME=$(echo "$LAST_BRANCH" | sed 's|^ralph/||')
    ARCHIVE_FOLDER="$ARCHIVE_DIR/$DATE-$FOLDER_NAME"
    
    echo "Archiving previous run: $LAST_BRANCH"
    mkdir -p "$ARCHIVE_FOLDER"
    [ -f "$PRD_FILE" ] && cp "$PRD_FILE" "$ARCHIVE_FOLDER/"
    [ -f "$PROGRESS_FILE" ] && cp "$PROGRESS_FILE" "$ARCHIVE_FOLDER/"
    echo "   Archived to: $ARCHIVE_FOLDER"
    
    # Reset progress file for new run
    echo "# Ralph Progress Log" > "$PROGRESS_FILE"
    echo "Started: $(date)" >> "$PROGRESS_FILE"
    echo "---" >> "$PROGRESS_FILE"
  fi
fi

# Track current branch
if [ -f "$PRD_FILE" ]; then
  CURRENT_BRANCH=$(jq -r '.branchName // empty' "$PRD_FILE" 2>/dev/null || echo "")
  if [ -n "$CURRENT_BRANCH" ]; then
    echo "$CURRENT_BRANCH" > "$LAST_BRANCH_FILE"
  fi
fi

# Initialize progress file if it doesn't exist
if [ ! -f "$PROGRESS_FILE" ]; then
  echo "# Ralph Progress Log" > "$PROGRESS_FILE"
  echo "Started: $(date)" >> "$PROGRESS_FILE"
  echo "---" >> "$PROGRESS_FILE"
fi

echo "Starting Ralph - Max iterations: $MAX_ITERATIONS"

for i in $(seq 1 $MAX_ITERATIONS); do
  echo ""
  echo "═══════════════════════════════════════════════════════"
  echo "  Ralph Iteration $i of $MAX_ITERATIONS"
  echo "═══════════════════════════════════════════════════════"
  
  # Run the selected CLI with the ralph prompt
  PROMPT_TEXT=$(cat "$SCRIPT_DIR/prompt.md")
  
  if [ -n "$RALPH_CMD" ]; then
    # Custom command override - user provides full command
    read -r -a CLI_ARGS <<< "$RALPH_CMD"
    OUTPUT=$(cat "$SCRIPT_DIR/prompt.md" | "${CLI_ARGS[@]}" 2>&1 | tee /dev/stderr) || true
  elif [ "${RALPH_DOCKER:-0}" = "1" ]; then
    # Docker Desktop sandbox mode (requires Docker Desktop 4.50+ with Claude Code integration)
    if ! command -v docker >/dev/null 2>&1; then
      echo "Error: Docker not found. Install Docker Desktop 4.50+ for sandbox mode."
      exit 2
    fi
    OUTPUT=$(docker sandbox run claude --permission-mode acceptEdits -p "$PROMPT_TEXT" 2>&1 | tee /dev/stderr) || true
  else
    # Standard CLI modes
    case "${RALPH_CLI:-codex}" in
      codex)
        # Use codex exec for non-interactive mode (fixes terminal cursor position error)
        # Pass prompt as argument to avoid "stdin is not a terminal" error
        OUTPUT=$(codex exec --full-auto -C "$REPO_ROOT" "$PROMPT_TEXT" 2>&1 | tee /dev/stderr) || true
        ;;
      claude)
        OUTPUT=$(claude --permission-mode acceptEdits -p "$PROMPT_TEXT" 2>&1 | tee /dev/stderr) || true
        ;;
      *)
        echo "Unsupported RALPH_CLI. Use 'codex' or 'claude', or set RALPH_CMD."
        exit 2
        ;;
    esac
  fi
  
  # Check for completion signal
  if echo "$OUTPUT" | grep -q "<promise>COMPLETE</promise>"; then
    echo ""
    echo "Ralph completed all tasks!"
    echo "Completed at iteration $i of $MAX_ITERATIONS"
    exit 0
  fi
  
  echo "Iteration $i complete. Continuing..."
  sleep 2
done

echo ""
echo "Ralph reached max iterations ($MAX_ITERATIONS) without completing all tasks."
echo "Check $PROGRESS_FILE for status."
exit 1
