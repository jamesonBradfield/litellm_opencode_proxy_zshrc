# ZSH_DISABLE_COMPFIX is required on Windows to avoid insecure directory warnings
ZSH_DISABLE_COMPFIX="true"

# Path to your oh-my-zsh installation.
export ZSH="$HOME/.config/zsh/oh-my-zsh"

# Set name of the theme to load. 
ZSH_THEME="robbyrussell"

# Custom directory so OMZ finds the plugins we already cloned
ZSH_CUSTOM="$HOME/.config/zsh"

# Ghost text (autosuggestions) strategy for better Windows performance
# We use 'history completion' so you get suggestions even if history is empty
export ZSH_AUTOSUGGEST_STRATEGY=(history completion)
export ZSH_AUTOSUGGEST_HIGHLIGHT_STYLE="fg=244"

# Add zsh-completions to fpath BEFORE Oh My Zsh loads (which runs compinit)
fpath+=( $ZSH_CUSTOM/plugins/zsh-completions/src )

# Which plugins would you like to load?
plugins=(
  git
  zsh-autosuggestions
  zsh-syntax-highlighting
)

# Load Oh My Zsh
source $ZSH/oh-my-zsh.sh

# Accept ghost text autosuggestion with right-arrow (default, but good to be explicit)
bindkey '^[[C' forward-char
bindkey '^I' expand-or-complete

# Initialize zoxide if it exists
if command -v zoxide &> /dev/null; then
    eval "$(zoxide init zsh)"
fi

# Set up fzf keybindings and fuzzy completion
source <(fzf --zsh)

# --- Aider Model Multiplexer ---
# All of these automatically use your mcpm-aider tools!

# 1. Local (No Architect) - Fastest local response
alias aider-local='aider --model openai/mcp-proxy'

# 2. Gemini Architect (Local Editor) - Best overall balance
alias aider-gemini-arch='aider --architect --model gemini/gemini-2.0-flash --editor-model openai/mcp-proxy'

# 3. Gemini Solo (No Architect) - Pure cloud speed
alias aider-gemini='aider --model gemini/gemini-2.0-flash'

alias sandbox='cd C:/Users/jamie/projects/sandbox'
# --- OpenCode & LiteLLM Proxy ---
# Ensure no alias exists before defining the function to avoid "alias eval" issues
unalias oc 2>/dev/null

oc() {
  # 1. Gracefully pause autosuggestions
  if typeset -f _zsh_autosuggest_async_stop >/dev/null; then
    _zsh_autosuggest_async_stop
  fi
  export ZSH_AUTOSUGGEST_USE_ASYNC=""

  # 2. Kill any zombie proxies before starting
  pkill -f litellm 2>/dev/null

  echo "Spinning up litellm proxy..."
  
  # 3. Use nohup to detach.
  # FIXED: Commented out the text below and replaced && with ; for MSYS2 stability
  # This prevents the 'exit 3' by making sure the proxy doesn't talk to the TTY.
  export PYTHONIOENCODING=utf-8 ; nohup litellm --config "/c/Users/jamie/.config/proxy_config.yaml" >/dev/null 2>&1 &
  local PROXY_PID=$!

  # NEW: Setup a trap to kill the proxy if the shell exits or is interrupted
  trap "kill $PROXY_PID 2>/dev/null; export ZSH_AUTOSUGGEST_USE_ASYNC='true'; _zsh_autosuggest_async_start 2>/dev/null" EXIT INT TERM

  # 4. Wait for the port to open (Replaced && with ;)
  local count=0
  while ! netstat -ano | grep -q ":4000.*LISTENING" ; do
    if [ $count -ge 30 ]; then break; fi
    echo -n "."
    sleep 0.5
    ((count++))
  done

  # Verify it's actually alive
  if ! ps -p $PROXY_PID > /dev/null; then
    echo -e "\nERROR: Proxy failed to start."
    return 1
  fi
  
  echo " Proxy Ready!"

  # 5. Launch OpenCode
  opencode
  
  # 6. Manual Cleanup (Trap will also handle this if terminal closes)
  echo "Shutting down proxy..."
  kill $PROXY_PID 2>/dev/null
  
  # 7. Restore terminal state
  stty sane
  reset
  export ZSH_AUTOSUGGEST_USE_ASYNC="true"
  if typeset -f _zsh_autosuggest_async_start >/dev/null; then
    _zsh_autosuggest_async_start
  fi
  
  # Clear the trap now that we're done
  trap - EXIT INT TERM
}

# Set Hugging Face token for LiteLLM proxy
export HF_TOKEN="your_hf_token_here"
export OPENAI_API_KEY="$HF_TOKEN"

# Google Gemini API Key
export GOOGLE_API_KEY="your_google_api_key_here"

# Accurate cost tracking: save usage logs to this CSV file
export LITELLM_CSV_FILE="/c/Users/jamie/.config/litellm_usage.csv"

# Fix for LiteLLM encoding issue
export PYTHONIOENCODING=utf-8
