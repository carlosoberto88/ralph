#!/bin/bash

# Ralph Setup Script
# Creates .ralph/ directory and copies template files for easy project setup

echo "Setting up Ralph in your project..."

# Check if we're in the ralph directory
if [ ! -f "ralph-once.sh" ]; then
  echo "Error: Please run this script from the ralph directory"
  exit 1
fi

# Get the project root (parent directory)
PROJECT_ROOT=".."

# Create .ralph directory if it doesn't exist
if [ ! -d "$PROJECT_ROOT/.ralph" ]; then
  mkdir "$PROJECT_ROOT/.ralph"
  echo "✓ Created .ralph/ directory"
else
  echo "✓ .ralph/ directory already exists"
fi

# Copy templates to .ralph/
cp PRD.template.md "$PROJECT_ROOT/.ralph/PRD.md"
cp progress.template.json "$PROJECT_ROOT/.ralph/progress.json"

echo "✓ Created .ralph/PRD.md"
echo "✓ Created .ralph/progress.json"

# Add .ralph/ to .gitignore if not already there
if [ -f "$PROJECT_ROOT/.gitignore" ]; then
  if ! grep -q "^\.ralph/" "$PROJECT_ROOT/.gitignore"; then
    echo -e "\n# Ralph working directory\n.ralph/" >> "$PROJECT_ROOT/.gitignore"
    echo "✓ Added .ralph/ to .gitignore"
  else
    echo "✓ .ralph/ already in .gitignore"
  fi
else
  echo -e "# Ralph working directory\n.ralph/" > "$PROJECT_ROOT/.gitignore"
  echo "✓ Created .gitignore with .ralph/"
fi

echo ""
echo "Setup complete! Next steps:"
echo "1. Edit .ralph/PRD.md with your project requirements"
echo "2. Edit .ralph/progress.json with your tasks"
echo "3. Run: ./ralph/ralph-once.sh --provider claude"
