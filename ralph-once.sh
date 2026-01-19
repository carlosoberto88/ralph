#!/bin/bash

# Default CLIs
CLAUDE_BIN="${CLAUDE_BIN:-$HOME/.claude/local/claude}"
CODEX_BIN="${CODEX_BIN:-/opt/homebrew/bin/codex}"
GEMINI_BIN="${GEMINI_BIN:-/opt/homebrew/bin/gemini}"
OLLAMA_BIN="${CLAUDE_BIN:-$HOME/.claude/local/claude}"

# Parse arguments
PROVIDER="claude"  # default
SKIP_FAILED=false

while [[ $# -gt 0 ]]; do
  case $1 in
    --provider)
      PROVIDER="$2"
      shift 2
      ;;
    --skip-failed)
      SKIP_FAILED=true
      shift
      ;;
    *)
      echo "Unknown option: $1"
      echo "Usage: $0 [--provider claude|codex|gemini] [--skip-failed]"
      exit 1
      ;;
  esac
done

# Validate provider
case "$PROVIDER" in
  claude|codex|gemini|ollama)
    ;;
  *)
    echo "Error: Invalid provider '$PROVIDER'"
    echo "Valid providers: claude, codex, gemini, ollama"
    exit 1
    ;;
esac

# Build command based on provider
echo "Selected provider: $PROVIDER"
case "$PROVIDER" in
  claude|codex|gemini|ollama)
    echo "Provider is valid. Starting execution..."

    # Check for jq
    if ! command -v jq &> /dev/null
    then
        echo "jq could not be found. Please install jq to continue."
        exit 1
    fi
    echo "jq is installed."

    # Read the PRD file
    echo "Reading PRD file..."
    PRD_CONTENT=$(cat .ralph/PRD.md)
    echo "PRD file read successfully."

    # Find the next task to run
    echo "Finding next task in progress.json..."
    if [ "$SKIP_FAILED" = true ]; then
      echo "Skipping failed tasks."
      NEXT_TASK_JSON=$(jq -c '.tasks[] | select(.status == "pending")' .ralph/progress.json | head -n 1)
    else
      echo "Prioritizing failed tasks."
      NEXT_TASK_JSON=$(jq -c '.tasks[] | select(.status == "failed" or .status == "pending")' .ralph/progress.json | head -n 1)
    fi

    if [ -z "$NEXT_TASK_JSON" ]; then
      echo "No pending or failed tasks found in .ralph/progress.json"
      exit 0
    fi
    echo "Next task found: $NEXT_TASK_JSON"

    NEXT_TASK_ID=$(echo "$NEXT_TASK_JSON" | jq -r '.id')
    NEXT_TASK_NAME=$(echo "$NEXT_TASK_JSON" | jq -r '.name')
    NEXT_TASK_STATUS=$(echo "$NEXT_TASK_JSON" | jq -r '.status')
    NEXT_TASK_ERROR=$(echo "$NEXT_TASK_JSON" | jq -r '.error')
    echo "Task details parsed."

    # Construct the prompt
    PROMPT="
Here is the PRD:
$PRD_CONTENT
"

    if [ "$NEXT_TASK_STATUS" == "pending" ]; then
      PROMPT="$PROMPT

The next task to complete is:
$NEXT_TASK_ID: $NEXT_TASK_NAME"
    elif [ "$NEXT_TASK_STATUS" == "failed" ]; then
      PROMPT="$PROMPT

The last attempt to complete this task failed.
Task: $NEXT_TASK_ID: $NEXT_TASK_NAME
Previous error: $NEXT_TASK_ERROR

Please analyze the error and try to fix the issue.
"
    fi

    PROMPT="$PROMPT

Based on the PRD and the task, please implement the changes.

Run type checks and tests for the affected code.
"
    echo "Prompt constructed."

    # Mark the task as in_progress
    echo "Marking task $NEXT_TASK_ID as in_progress..."
    jq --arg TASK_ID "$NEXT_TASK_ID" '(.tasks[] | select(.id == $TASK_ID)).status = "in_progress"' .ralph/progress.json > .ralph/progress.json.tmp && mv .ralph/progress.json.tmp .ralph/progress.json
    echo "Task status updated to in_progress."

    # Call the selected AI provider
    echo "Calling AI provider: $PROVIDER"
    case "$PROVIDER" in
        claude) AI_BIN="$CLAUDE_BIN"; ARGS="--permission-mode acceptEdits";;
        codex) AI_BIN="$CODEX_BIN"; ARGS="exec --full-auto";;
        gemini) AI_BIN="$GEMINI_BIN"; ARGS="";;
        ollama)
            export ANTHROPIC_AUTH_TOKEN=ollama
            export ANTHROPIC_API_KEY=ollama
            export ANTHROPIC_BASE_URL=http://localhost:11434
            AI_BIN="$OLLAMA_BIN"
            ARGS="--model glm-4.7:cloud"
            ;;
    esac

    "$AI_BIN" $ARGS "$PROMPT"
    EXIT_CODE=$?
    echo "AI provider execution finished with exit code: $EXIT_CODE"

    if [ $EXIT_CODE -eq 0 ]; then
      # Mark the task as completed
      echo "Marking task $NEXT_TASK_ID as completed."
      jq --arg TASK_ID "$NEXT_TASK_ID" '(.tasks[] | select(.id == $TASK_ID)).status = "completed" | (.tasks[] | select(.id == $TASK_ID)).error = null' .ralph/progress.json > .ralph/progress.json.tmp && mv .ralph/progress.json.tmp .ralph/progress.json
      echo "Task status updated to completed."
    else
      # Mark the task as failed and save the error
      echo "Marking task $NEXT_TASK_ID as failed."
      ERROR_MSG="The command failed with exit code $EXIT_CODE. See the output above for details."
      jq --arg TASK_ID "$NEXT_TASK_ID" --arg ERROR "$ERROR_MSG" '(.tasks[] | select(.id == $TASK_ID)).status = "failed" | (.tasks[] | select(.id == $TASK_ID)).error = $ERROR' .ralph/progress.json > .ralph/progress.json.tmp && mv .ralph/progress.json.tmp .ralph/progress.json
      echo "Task status updated to failed with error: $ERROR_MSG"
    fi
    ;;
esac
