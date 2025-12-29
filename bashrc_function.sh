##### Notebook command loader

notebook () {
    case "$1" in
        --start)
        	shift 
            source "$HOME/.local/lib/notebook.sh"
            _notebook_start "$@"
            ;;
        --stop)
            source "$HOME/.local/lib/notebook.sh"
            _notebook_stop
            ;;
        *)
            echo "Usage:"
            echo "  notebook --start fichier.md [--output]"
            echo "  notebook --stop"
            ;;
    esac
}

