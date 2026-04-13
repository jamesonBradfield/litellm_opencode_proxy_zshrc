# LiteLLM OpenCode Proxy & Zsh Configuration

This repository documents a custom, highly-optimized local environment for AI-assisted development. It serves as a unified API gateway and routing architecture, solving several complex infrastructure and environment synchronization challenges.

## Files Included

- `zshrc`: The core Zsh configuration (symlinked from `~/.config/zsh/.zshrc`).
- `opencode.json`: The main OpenCode configuration defining providers, models, and MCP servers (symlinked from `~/.config/opencode/opencode.json`).
- `oh-my-opencode-slim.json`: The OpenCode plugin configuration defining agent presets, fallback chains, and council routing (symlinked from `~/.config/opencode/oh-my-opencode-slim.json`).

*Note: API keys have been sanitized from these files.*

## Issues Solved & Architecture Highlights

### 1. MSYS2/Zsh Terminal Quirks & Stability
When running complex background processes in MSYS2/Zsh on Windows, standard command chaining (like `&&`) can fail or cause the terminal to hang, especially when dealing with TTY and background jobs. 
- **The Fix:** The `oc` function in `zshrc` replaces `&&` with `;` for sequential execution and uses `nohup ... >/dev/null 2>&1 &` to completely detach the LiteLLM proxy from the TTY. This prevents `exit 3` errors and terminal lockups.
- **Graceful State Management:** The script safely pauses `zsh-autosuggestions` before launching the proxy and restores it afterward, preventing async background conflicts. It also includes a `trap` to ensure the proxy is killed if the shell exits unexpectedly.

### 2. Unified API Gateway via LiteLLM
Instead of configuring individual API keys and endpoints for every AI tool (Aider, OpenCode, etc.), LiteLLM acts as a single, unified proxy.
- **The Fix:** Tools only need to point to `http://localhost:4000/v1`. The proxy handles the translation to Hugging Face, Google Gemini, or other providers.
- **Cost Optimization:** By routing through LiteLLM, token usage is tracked accurately (`litellm_usage.csv`), and cheaper/faster models (like DeepSeek V3 or Qwen) can be seamlessly swapped in without reconfiguring the downstream tools.

### 3. Advanced Local Routing & Fallback Chains
The `oh-my-opencode-slim.json` configuration implements a sophisticated multi-agent architecture.
- **The Fix:** It defines specific roles (Orchestrator, Explorer, Librarian, Fixer, Oracle) and assigns the most cost-effective and capable model to each. For example, the Orchestrator uses `gemini-2.5-flash-lite` for fast, cheap reasoning, while the Fixer uses `gemini-2.5-flash` for execution.
- **Resilience:** It includes fallback chains. If a primary model fails or rate-limits, the system automatically falls back to alternative models (e.g., falling back to local/HF proxy models).

### 4. Dotfiles Standardization
This setup is designed to be modular and easily synchronized across machines (e.g., via Chezmoi). By keeping Zsh configurations, aliases, and AI tool configurations in dedicated `~/.config/` subdirectories, the environment remains clean, reproducible, and version-controllable.

### 5. Zombie Process Management
Running local proxies often leads to orphaned processes holding onto ports.
- **The Fix:** The `oc` function explicitly runs `pkill -f litellm` before starting a new instance, ensuring a clean slate and preventing port conflicts (`:4000`).

## Usage

The primary entry point is the `oc` alias defined in `zshrc`. Running `oc` will:
1. Clean up old proxy instances.
2. Spin up the LiteLLM proxy in the background.
3. Wait for the port to become available.
4. Launch OpenCode.
5. Safely tear down the proxy and restore terminal state upon exit.
