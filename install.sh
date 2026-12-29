#!/bin/bash
# Install personal memory for the selected CLIs, without replacing user files.
# Works with bash 3.2 (macOS) and on Linux.
set -euo pipefail

usage() {
    echo 'Usage: ./install.sh pi|claude|codex|copilot [more CLIs ...] | all'
}

if [ "$#" -eq 0 ]; then usage; exit 1; fi
if [ "$1" = --help ] || [ "$1" = -h ]; then usage; exit 0; fi
if [ "$#" -eq 1 ] && [ "$1" = all ]; then set -- pi claude codex copilot; fi
for cli in "$@"; do
    case "$cli" in
        pi|claude|codex|copilot) ;;
        *) usage >&2; exit 1 ;;
    esac
done

root="$(cd "$(dirname "$0")" && pwd -P)"
if [ -f "$root/.git" ]; then
    echo "$root is a worktree: its links would die with it. Install from the main checkout." >&2
    exit 1
fi
for tool in git lb; do
    command -v "$tool" >/dev/null || { echo "Missing $tool (see README.md)" >&2; exit 1; }
done
if ! command -v shasum >/dev/null && ! command -v sha256sum >/dev/null; then
    echo 'Missing shasum or sha256sum' >&2
    exit 1
fi
missing=""
lb merge-config --help >/dev/null 2>&1 || missing="merge-config"
case "$(lb context --help 2>&1 || true)" in
    *--prefer-extra*) ;;
    *) missing="${missing:+$missing and }context --prefer-extra" ;;
esac
if [ -n "$missing" ]; then
    echo "$(command -v lb), $(lb --version), lacks $missing: install the Dimentium fork, 0.2.1+dk.2 or newer (see README.md)" >&2
    exit 1
fi

status=0
link() {
    local src=$1 dest=$2
    if [ "$src" -ef "$dest" ]; then return; fi
    if [ -e "$dest" ] || [ -L "$dest" ]; then
        if [ -f "$src" ] && [ -f "$dest" ] && cmp -s "$src" "$dest"; then return; fi
        echo "Conflict: kept $dest; compare with $src" >&2
        status=1
        return
    fi
    mkdir -p "$(dirname "$dest")"
    ln -s "$src" "$dest"
    echo "Linked $dest"
}

for script in task-memory knowledge-sync; do
    link "$root/bin/$script" "$HOME/.local/bin/$script"
done
case ":$PATH:" in
    *":$HOME/.local/bin:"*) ;;
    *) echo "Note: $HOME/.local/bin is not in the PATH of this shell; the CLIs need it" >&2 ;;
esac

# The shared rules name the skills by this path, so every CLI gets it.
skills="task recall distill memory-review"
for name in $skills; do
    link "$root/skills/$name" "$HOME/.agents/skills/$name"
done

for cli in "$@"; do
    case "$cli" in
        pi) rules="$HOME/.pi/agent/AGENTS.md" ;;
        # A file of its own: the CLAUDE.md of the user stays as it is.
        claude) rules="$HOME/.claude/rules/lorebookworm.md" ;;
        codex) rules="$HOME/.codex/AGENTS.md" ;;
        copilot) rules="$HOME/.copilot/copilot-instructions.md" ;;
    esac
    for name in $skills; do
        case "$cli" in
            pi) link "$root/prompts/$name.md" "$HOME/.pi/agent/prompts/$name.md" ;;
            claude) link "$root/skills/$name" "$HOME/.claude/skills/$name" ;;
        esac
    done
    if ! [ "$root/memory.md" -ef "$rules" ] && [ -f "$rules" ] && grep -Fq 'skills/task/SKILL.md' "$rules"; then
        echo "Keeping existing memory instructions: $rules"
    else
        link "$root/memory.md" "$rules"
    fi
done

knowledge="$HOME/knowledge"
if [ -f "$knowledge/lorebook.toml" ]; then
    lb -C "$knowledge" book
elif [ -e "$knowledge" ]; then
    echo "Conflict: $knowledge is there and has no lorebook.toml" >&2
    status=1
else
    mkdir -p "$knowledge"
    git -C "$knowledge" init -q
    lb -C "$knowledge" init >/dev/null
    lb -C "$knowledge" book new unsorted --about 'Items that fit no other book; memory-review moves them on' >/dev/null
    echo "Made an empty collection in $knowledge with the book unsorted; it is not committed yet"
fi
exit "$status"
