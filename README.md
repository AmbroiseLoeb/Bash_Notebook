# Bash_Notebook
A lightweight Bash “notebook” tool to capture your terminal sessions as Markdown files.

## Installation

1. Copy `notebook.sh` to `~/.local/lib/`
2. Add the `notebook` function from `bashrc_function.sh` to your `~/.bashrc`
3. Reload the shell:
```bash
source ~/.bashrc
```

## Usage

### Start notebook session

- Start simple capture without output:
  ```bash
  notebook --start mysession.md
  ```
  Select simple mode.
  The bash code block will contain the typed commands (may differ from the executed command if it contains aliases). Ignores commands beginning with a space ` ` , duplicates, and commands stored in HISTIGNORE (sudo, cd, history, clear, pwd).
  

- Start capture with commands and outputs
  ```bash
  notebook --start mysession.md --output
  ```
  Select output mode.
  The bash code block will contain the commands that are actually executed, not aliases. Standard output will be displayed after the bash code block.

After starting the session, type your commands as usual in the terminal.
  
### Stop notebook session

```bash
notebook --stop
```

This command stops capturing and rebuilds the Markdown file.

The final file will contain:
- Bash code blocks with the executed commands.
- The corresponding command outputs (if --output was enabled).


### Quick Example

```bash
notebook --start session_test.md --output
```
```bash
echo "Hello World"
```
```bash
ls
```
```bash
notebook --stop
```

Then, open the markdown file `session_test.md` in your favourite md file viewer (Obsidian, VSCode, etc.).


