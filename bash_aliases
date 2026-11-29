#!/bin/bash

# enable color support of ls and also add handy aliases
if [ -x /usr/bin/dircolors ]; then
    test -r ~/.dircolors && eval "$(dircolors -b ~/.dircolors)" || eval "$(dircolors -b)"
    alias ls='ls --color=auto'
    #alias dir='dir --color=auto'
    #alias vdir='vdir --color=auto'

    alias grep='grep --color=auto'
    alias fgrep='fgrep --color=auto'
    alias egrep='egrep --color=auto'
fi

# some more ls aliases
alias ll='ls -alF'
alias la='ls -A'
alias l='ls -CF'
alias c='clear'
alias cd..='cd ..'
alias gac='git add *.java; git commit'

alias gradlew-hc='./gradlew cleanIdea cleanIdeaWorkspace idea'
alias gb='./gradlew build'

# Add an "alert" alias for long running commands.  Use like so:
#   sleep 10; alert
alias alert='notify-send --urgency=low -i "$([ $? = 0 ] && echo terminal || echo error)" "$(history|tail -n1|sed -e '\''s/^\s*[0-9]\+\s*//;s/[;&|]\s*alert$//'\'')"'

# Re-sign every commit on the current branch since the most recent signed
# commit (following first parents). Authors, committers, dates, messages and
# trees are preserved exactly; only the signatures change. The pre-resign
# branch is kept at refs/original/refs/heads/<branch>.
#   --strip-claude  also drop Claude co-author trailers and "Generated with
#                   Claude Code" lines from commit messages, going back past
#                   signed commits to the last signed one without them
resign() {
    local branch base sha strip= msg_filter=cat
    local claude_re='^(?:co-authored-by:[^\n]*(?:claude|anthropic)[^\n]*|[^\n]*generated with \[?claude code\b[^\n]*)\n?'
    while [ $# -gt 0 ]; do
        case $1 in
            --strip-claude)
                strip=1
                msg_filter="perl -0777 -pe 's/$claude_re//gim and s/\n{3,}/\n\n/g, s/\n\s*\z/\n/'" ;;
            *) echo "usage: resign [--strip-claude]" >&2; return 1 ;;
        esac
        shift
    done
    branch=$(git symbolic-ref --quiet --short HEAD) || { echo "resign: not on a branch" >&2; return 1; }
    if ! git diff --quiet || ! git diff --cached --quiet; then
        echo "resign: working tree has uncommitted changes" >&2
        return 1
    fi

    while read -r sha; do
        git cat-file commit "$sha" | sed '/^$/q' | grep -q '^gpgsig' || continue
        if [ -n "$strip" ] && git cat-file commit "$sha" | sed '1,/^$/d' |
            perl -0777 -ne "exit(/$claude_re/im ? 0 : 1)"; then
            continue
        fi
        base=$sha
        break
    done < <(git rev-list --first-parent HEAD)

    if [ "$base" = "$(git rev-parse HEAD)" ]; then
        echo "resign: nothing to do, HEAD is already signed${strip:+ and clean}"
        return 0
    fi

    FILTER_BRANCH_SQUELCH_WARNING=1 git filter-branch -f \
        --commit-filter 'git commit-tree -S "$@"' \
        --msg-filter "$msg_filter" \
        -- ${base:+"$base.."}"$branch"
}
