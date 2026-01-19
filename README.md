# Ralph - Your AI-Powered Software Development Assistant

Ralph is a command-line tool that uses AI to automate software development tasks. It reads a Product Requirements Document (PRD), a task list, and uses an AI provider to implement the changes.

## How it Works

1. **Define your project:** Create a `PRD.md` file that outlines the goals of your project.
2. **Create a task list:** Create a `progress.json` file that lists the tasks to be completed.
3. **Run Ralph:** Run the `ralph-once.sh` script from your project root.
4. **Automated execution:** Ralph selects the next task, constructs a prompt, and uses AI to complete the task.
5. **Track progress:** Ralph updates `progress.json` to reflect the status of each task.

## Installation

### Option 1: Clone into Your Existing Project (Recommended)

```bash
# Navigate to your project root
cd /path/to/your-project

# Clone ralph (this adds ralph scripts to your project)
git clone https://github.com/yourusername/ralph.git

# Create .ralph directory for working files
mkdir .ralph

# Copy template files to .ralph/
cp ralph/PRD.template.md .ralph/PRD.md
cp ralph/progress.template.json .ralph/progress.json

# Add .ralph/ to your project's .gitignore
echo -e "\n# Ralph working directory\n.ralph/" >> .gitignore

# You're ready to use ralph!
./ralph/ralph-once.sh --provider claude
```

### Option 2: Use the Setup Script

```bash
# Clone ralph
cd /path/to/your-project
git clone https://github.com/yourusername/ralph.git

# Run the setup script (creates .ralph/ and copies templates)
./ralph/setup.sh

# You're ready to use ralph!
./ralph/ralph-once.sh --provider claude
```

### Option 3: Clone Separately and Copy Scripts

```bash
# Clone ralph to any location
git clone https://github.com/yourusername/ralph.git ~/tools/ralph

# Copy scripts to your project
cd /path/to/your-project
cp -r ~/tools/ralph .
mkdir .ralph
cp ralph/PRD.template.md .ralph/PRD.md
cp ralph/progress.template.json .ralph/progress.json
echo -e "\n# Ralph working directory\n.ralph/" >> .gitignore
```

## Prerequisites

Before using Ralph, install these tools:

1. **`jq`**: For processing JSON in shell scripts
   ```bash
   # macOS
   brew install jq

   # Ubuntu/Debian
   sudo apt-get install jq
   ```

2. **AI Provider CLI**: At least one of the following:
   - `claude` - Claude Code CLI ([Installation guide](https://github.com/anthropics/claude-code))
   - `codex` - GitHub Codex CLI
   - `gemini` - Google Gemini CLI
   - `ollama` - Local Ollama instance

## Quick Start

### 1. Create Your PRD

**Option A: Write PRD Manually**

Edit `.ralph/PRD.md` with your project goals and requirements.

**Option B: Generate PRD from Requirements**

```bash
# Create requirements.md with your project needs
cat > .ralph/requirements.md << 'EOF'
# My Project Requirements

- Feature 1: User authentication
- Feature 2: Dashboard with analytics
- Feature 3: Export data to CSV
EOF

# Generate PRD using AI
./ralph/create-prd.sh --provider claude
```

### 2. Define Tasks

Edit `.ralph/progress.json` to list your tasks:

```json
{
  "tasks": [
    {
      "id": "T1",
      "name": "Implement user authentication",
      "status": "pending",
      "error": null
    },
    {
      "id": "T2",
      "name": "Create dashboard component",
      "status": "pending",
      "error": null
    }
  ]
}
```

### 3. Run Ralph

**Execute a single task:**
```bash
./ralph/ralph-once.sh --provider claude
```

**Run all tasks in a loop:**
```bash
./ralph/ralph-loop.sh --provider claude --iterations 50
```

**Skip failed tasks:**
```bash
./ralph/ralph-loop.sh --provider claude --skip-failed
```

## Example Project

The `example/` directory contains a complete working implementation: a grain elevator inventory management system with 15 completed tasks. Review it to understand:

- How to structure a comprehensive PRD
- How to break down complex features into tasks
- How progress tracking works in practice
- Real-world task completion flow

## File Structure

After installation, your project will look like:

```
your-project/
├── src/                      # Your application code
├── ralph/                    # Ralph scripts (cloned repo)
│   ├── ralph-once.sh         # Single task executor
│   ├── ralph-loop.sh         # Loop executor
│   ├── create-prd.sh         # PRD generator
│   ├── setup.sh              # Setup helper script
│   ├── PRD.template.md       # PRD template
│   ├── progress.template.json # Progress template
│   └── example/              # Reference implementation
│       ├── PRD.md
│       ├── progress.json
│       └── inventory-repo.ts
├── .ralph/                   # Your ralph working directory (gitignored)
│   ├── PRD.md                # Your project's PRD
│   ├── progress.json         # Your task tracking
│   └── requirements.md       # (Optional) Raw requirements
└── .gitignore                # Should include .ralph/
```

## How Ralph Works

### Task Execution Flow

1. **Task Selection**: Ralph reads `progress.json` and finds the next `pending` or `failed` task
2. **Prompt Construction**: Combines PRD content with task details
3. **AI Invocation**: Calls your chosen AI provider with the prompt
4. **Status Update**: Marks task as `completed` or `failed` based on exit code
5. **Iteration**: In loop mode, repeats until all tasks are done

### Task States

- **`pending`**: Task not yet started
- **`in_progress`**: Task currently executing
- **`completed`**: Task finished successfully
- **`failed`**: Task encountered an error (includes error message)

### AI Provider Configuration

Ralph supports multiple AI providers via the `--provider` flag:

- **`claude`** (default): Uses `--permission-mode acceptEdits` for automatic approval
- **`codex`**: Uses `exec --full-auto` mode
- **`gemini`**: Standard invocation
- **`ollama`**: Local model execution

## Advanced Usage

### Customizing the Prompt

Edit the scripts to modify how Ralph constructs prompts for the AI. The prompt includes:
- Full PRD content
- Task ID and description
- Execution context

### Handling Failed Tasks

When a task fails:
1. Review the error message in `progress.json`
2. Fix the underlying issue manually if needed
3. Re-run Ralph - it will retry failed tasks first
4. Use `--skip-failed` to skip failed tasks temporarily

### Loop Configuration

```bash
# Run up to 100 iterations
./ralph/ralph-loop.sh --provider claude --iterations 100

# Default is 10 iterations
./ralph/ralph-loop.sh --provider claude
```

## Best Practices

1. **Start Small**: Begin with 3-5 well-defined tasks
2. **Specific Tasks**: Make task descriptions clear and actionable
3. **Incremental Complexity**: Order tasks from simple to complex
4. **Monitor Progress**: Check `progress.json` regularly
5. **Review Changes**: Always review AI-generated code before committing
6. **Backup Often**: Commit your code before running Ralph on critical tasks

## Troubleshooting

**"Error: .ralph/PRD.md not found"**
- Ensure you've created the `.ralph/` directory: `mkdir .ralph`
- Check that `PRD.md` exists: `ls -la .ralph/PRD.md`
- Run the setup script: `./ralph/setup.sh`

**"Error: .ralph/requirements.md not found"** (when using create-prd.sh)
- Create the requirements file first: `echo "Your requirements..." > .ralph/requirements.md`
- Or write your PRD manually instead

**"No pending or failed tasks found"**
- All tasks are completed! Check `.ralph/progress.json` to confirm
- Add new tasks if you need more work done

**"AI provider not found"**
- Install the AI provider CLI you're trying to use
- Verify it's in your PATH: `which claude` or `which codex`

**Tasks stuck in "in_progress"**
- Manually edit `.ralph/progress.json` and change status to "pending"
- This can happen if Ralph is interrupted mid-execution

**.ralph/ directory is tracked in git**
- Add `.ralph/` to your project's `.gitignore`
- Remove from git: `git rm -r --cached .ralph/`

## Contributing

Contributions are welcome! Please:
1. Fork the repository
2. Create a feature branch
3. Make your changes
4. Submit a pull request

## License

[Your chosen license]

## Support

- **Issues**: Report bugs at [GitHub Issues](https://github.com/yourusername/ralph/issues)
- **Discussions**: Ask questions in [GitHub Discussions](https://github.com/yourusername/ralph/discussions)
