#!/bin/bash
set -e

# Parse arguments
PROVIDER="claude"  # default
ITERATIONS="10"    # default
SKIP_FAILED=false

while [[ $# -gt 0 ]]; do
  case $1 in
    --provider)
      PROVIDER="$2"
      shift 2
      ;;
    --iterations)
      ITERATIONS="$2"
      shift 2
      ;;
    --skip-failed)
      SKIP_FAILED=true
      shift
      ;;
    *)
      echo "Unknown option: $1"
      echo "Usage: $0 [--provider claude|codex|gemini|ollama] [--iterations 10] [--skip-failed]"
      exit 1
      ;;
  esac
done

echo "Starting Ralph loop..."
echo "Provider: $PROVIDER"
echo "Max iterations: $ITERATIONS"

for ((i=1; i<=$ITERATIONS; i++)); do
  echo ""
  echo "═══════════════════════════════════════════════════════"
  echo "  Loop Iteration $i of $ITERATIONS"
  echo "═══════════════════════════════════════════════════════"

  # Check for remaining tasks
  PENDING_TASKS=$(jq -c '.tasks[] | select(.status == "pending" or .status == "failed")' .ralph/progress.json | wc -l | tr -d ' ')
  if [ "$PENDING_TASKS" -eq 0 ]; then
    echo "All tasks are completed. Exiting loop."
    exit 0
  fi

  # Build arguments for ralph-once.sh
  ARGS="--provider $PROVIDER"
  if [ "$SKIP_FAILED" = true ]; then
    ARGS="$ARGS --skip-failed"
  fi

  # Run the ralph-once.sh script
  ./ralph-once.sh $ARGS

  # Check exit code of ralph-once.sh
  EXIT_CODE=$?
  if [ $EXIT_CODE -ne 0 ]; then
    echo "ralph-once.sh failed with exit code $EXIT_CODE. Exiting loop."
    exit $EXIT_CODE
  fi

  echo "Iteration $i complete. Continuing..."
  sleep 2
done

echo ""
echo "Ralph reached max iterations ($ITERATIONS)."
echo "There may be pending tasks remaining. Check .ralph/progress.json for status."
exit 0