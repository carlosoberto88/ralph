#!/bin/bash

# Default CLIs
CLAUDE_BIN="${CLAUDE_BIN:-$HOME/.claude/local/claude}"
CODEX_BIN="${CODEX_BIN:-/opt/homebrew/bin/codex}"
GEMINI_BIN="${GEMINI_BIN:-/opt/homebrew/bin/gemini}"
OLLAMA_BIN="${CLAUDE_BIN:-$HOME/.claude/local/claude}"

# Parse arguments
PROVIDER="claude"  # default
while [[ $# -gt 0 ]]; do
  case $1 in
    --provider)
      PROVIDER="$2"
      shift 2
      ;;
    *)
      echo "Unknown option: $1"
      echo "Usage: $0 [--provider claude|codex|gemini|ollama]"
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

# Read the requirements file
if [ ! -f .ralph/requirements.md ]; then
  echo "Error: .ralph/requirements.md not found."
  exit 1
fi
REQUIREMENTS=$(cat .ralph/requirements.md)

# Construct the prompt
PROMPT="
Here are the project requirements:
$REQUIREMENTS

Based on these requirements, please generate a detailed Product Requirements Document (PRD) in Markdown format.
The PRD should include the following sections:
- Overview
- Stack
- Architecture Constraints
- Goals
- Non-Goals
- Key Requirements
- Implementation Tasks
- Acceptance Criteria
- Migration Strategy
- Performance Considerations
- Open Questions

Please use the provided PRD.template.md as a guide for the structure and level of detail.
"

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

"$AI_BIN" $ARGS "$PROMPT" > .ralph/PRD.md

# Check if PRD was generated successfully
if [ ! -f .ralph/PRD.md ]; then
  echo "Error: PRD.md was not generated successfully."
  exit 1
fi

echo "✓ PRD.md generated successfully"

# Generate progress.json from PRD tasks
echo "Generating progress.json from PRD tasks..."
PRD_CONTENT=$(cat .ralph/PRD.md)

PROGRESS_PROMPT="
Please analyze the following PRD and extract all implementation tasks.

Generate a JSON file with this exact structure:
{
  \"tasks\": [
    {
      \"id\": \"task_id_from_prd\",
      \"name\": \"task_name_from_prd\",
      \"status\": \"pending\",
      \"error\": null
    }
  ]
}

Rules:
- Extract task IDs and names from the 'Implementation Tasks' section
- Task IDs follow the pattern **ID**: in the PRD (e.g., **S1**, **T1**, **TASK-1**)
- Task names are the text immediately after the ID and colon
- All tasks should have status \"pending\" and error null
- Preserve the order of tasks as they appear in the PRD
- Output ONLY valid JSON, no additional text or markdown code blocks
- If there are no tasks, return: {\"tasks\": []}

PRD Content:
$PRD_CONTENT
"

"$AI_BIN" $ARGS "$PROGRESS_PROMPT" > .ralph/progress.json

# Validate JSON was generated
if [ ! -f .ralph/progress.json ]; then
  echo "Warning: progress.json was not generated successfully."
  echo "You may need to create it manually using progress.template.json"
else
  # Optional: Validate JSON syntax with jq if available
  if command -v jq &> /dev/null; then
    if jq empty .ralph/progress.json 2>/dev/null; then
      echo "✓ progress.json generated successfully"
    else
      echo "Warning: progress.json was generated but contains invalid JSON."
      echo "Please review and fix .ralph/progress.json manually."
    fi
  else
    echo "✓ progress.json generated successfully"
  fi
fi

echo ""
echo "Setup complete!"
echo "✓ .ralph/PRD.md created"
echo "✓ .ralph/progress.json created"
echo ""
echo "Next steps:"
echo "1. Review .ralph/PRD.md and make any adjustments"
echo "2. Review .ralph/progress.json and verify all tasks are listed"
echo "3. Run: ./ralph/ralph-once.sh --provider $PROVIDER"
