#!/usr/bin/env bash

# ─────────────────────────────────────────────
# notebook.sh
# internal logic of the notebook
# HIST_TMP + LOG_TMP + rebuilding MD
# ─────────────────────────────────────────────

_NOTEBOOK_STATE="$HOME/.notebook_state"

# ────────────────
# START
# ────────────────
_notebook_start() {
    local OUTFILE="$1"
    local MODE="$2"

    [[ -z "$OUTFILE" ]] && {
        echo "Usage: notebook --start fichier.md [--output]"
        return 1
    }

    [[ -f "$_NOTEBOOK_STATE" ]] && {
        echo "Notebook déjà actif"
        return 1
    }

    # temporary files
    HIST_TMP=$(mktemp)
    LOG_TMP=$(mktemp)

    # initial state
    {
        echo "OUTFILE=$OUTFILE"
        echo "HIST_TMP=$HIST_TMP"
        echo "LOG_TMP=$LOG_TMP"
        echo "WITH_OUTPUT=$([[ "$MODE" == "--output" ]] && echo 1 || echo 0)"
        echo "OLD_HISTFILE=$HISTFILE"
        echo "OLD_PROMPT_COMMAND=$PROMPT_COMMAND"
    } > "$_NOTEBOOK_STATE"

    # minimal MD header
    {
        echo "# Notebook session"
        echo "_Démarré : $(date)_"
        echo
        echo "---"
        echo
    } > "$OUTFILE"

    # history
    export HISTFILE="$HIST_TMP"
    export HISTSIZE=1000000
    export HISTFILESIZE=1000000
    export HISTCONTROL=ignoredups:ignorespace
    export HISTIGNORE='sudo *:cd *:history *:clear:pwd'
    history -c
    history -w

    # flags runtime
    NOTEBOOK_ACTIVE=1
    NOTEBOOK_WITH_OUTPUT=$([[ "$MODE" == "--output" ]] && echo 1)

    export NOTEBOOK_ACTIVE NOTEBOOK_WITH_OUTPUT

    # hooks
    trap _notebook_debug_hook DEBUG
    PROMPT_COMMAND=_notebook_prompt_hook

    echo "Notebook actif → $OUTFILE"
    echo "HIST_TMP = $HIST_TMP"
    echo "LOG_TMP  = $LOG_TMP"
    echo "Tape tes commandes, puis arrête avec notebook --stop"
    [[ -n "$NOTEBOOK_WITH_OUTPUT" ]] && echo "Mode output activé"
    
}

# ────────────────
# DEBUG : final command capture
# ────────────────

_notebook_debug_hook() {
    # do nothing if notebook is inactive
    [[ -z "$NOTEBOOK_ACTIVE" ]] && return

    # ignore internal commands and prompts
    case "$BASH_COMMAND" in
        notebook\ *|_notebook_*|history\ *|trap\ *|PROMPT_COMMAND=* ) return ;;
    esac

    NB_LAST_CMD="$BASH_COMMAND"

    # OUTPUT MODE
    if [[ -n "$NOTEBOOK_WITH_OUTPUT" ]]; then
        # exécute et capture stdout/stderr
        NB_LAST_OUT="$(eval "$NB_LAST_CMD" 2>&1)"

        # écrire dans LOG_TMP
        echo "<<<NB_CMD:$NB_LAST_CMD>>>" >> "$LOG_TMP"

        if [[ -n "$NB_LAST_OUT" ]]; then
            while IFS= read -r l; do
                echo "<<<NB_OUT:$l>>>" >> "$LOG_TMP"
            done <<< "$NB_LAST_OUT"
        fi

    # SIMPLE MODE (no output)
    else
        echo "<<<NB_CMD:$NB_LAST_CMD>>>" >> "$LOG_TMP" # just write the command to LOG_TMP
    fi

    # reset temporary variables
    NB_LAST_CMD=""
    NB_LAST_OUT=""
}


# ────────────────
# PROMPT : flush history
# ────────────────
_notebook_prompt_hook() {
    history -a
}

# ────────────────
# STOP
# ────────────────
_notebook_stop() {
    [[ ! -f "$_NOTEBOOK_STATE" ]] && {
        echo "Notebook non actif"
        return 1
    }

    _notebook_rebuild

    source "$_NOTEBOOK_STATE"

    # restore environment
    trap - DEBUG
    PROMPT_COMMAND="$OLD_PROMPT_COMMAND"
    export HISTFILE="$OLD_HISTFILE"
    history -a

    rm -f "$_NOTEBOOK_STATE"

    echo "Notebook arrêté → $OUTFILE"
}

# ────────────────
# RECONSTRUCTION
# ────────────────
_notebook_rebuild() {
    source "$_NOTEBOOK_STATE"

    {
        echo "# Notebook session"
        echo "_Démarré : $(date)_"
        echo
        echo "---"
        echo
    } > "$OUTFILE"

	# skip internal commands and build MD
    if [[ "$WITH_OUTPUT" == "1" ]]; then
        awk '
        	BEGIN {skip=1; in_block=0}
        	/Mode output activé/ {skip=0; next}
        	skip {next}
        	
            /^<<<NB_CMD:/ {
                if (in_block) print ""
                print "```bash"
                sub(/^<<<NB_CMD:/, "", $0)
                sub(/>>>$/, "", $0)
                print $0
                print "```"
                in_block=1
                next
            }

            /^<<<NB_OUT:/ {
                sub(/^<<<NB_OUT:/, "", $0)
                sub(/>>>$/, "", $0)
                print
                next
            }
        ' "$LOG_TMP" >> "$OUTFILE"

    else
        while IFS= read -r CMD; do
            [[ -z "$CMD" ]] && continue
            echo '```bash' >> "$OUTFILE"
            echo "$CMD" >> "$OUTFILE"
            echo '```' >> "$OUTFILE"
            echo >> "$OUTFILE"
        done < "$HIST_TMP"
    fi

    echo >> "$OUTFILE"
    echo "---" >> "$OUTFILE"
    echo "_Notebook arrêté : $(date)_" >> "$OUTFILE"
}

