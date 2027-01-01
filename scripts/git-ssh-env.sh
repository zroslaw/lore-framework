# git-ssh-env.sh — fail-fast remote git calls that keep the user's SSH command.
# Source this file; do not run it. Bash 3.2+.
#
#   lr_net_git <repo> <git arguments...>    runs `git -C <repo> ...`
#   lr_net_git ""     clone ...             no repo yet: system and global config
#
# The SSH command comes from git's own order: GIT_SSH_COMMAND, then
# core.sshCommand, then GIT_SSH, then `ssh`. `-o BatchMode=yes -o
# ConnectTimeout=10` is added only when its program (first word) is `ssh` or
# `ssh.exe`. A wrapper, a different client, or a GIT_SSH program stays as it is.
# Same rule as `network_env` in lr_core/common.py.

lr_net_git() {
  local repo="$1" command="${GIT_SSH_COMMAND:-}" program rc=0
  shift
  local where=(--git-dir=/dev/null) run=(git)
  if [[ -n "$repo" ]]; then
    where=(-C "$repo")
    run=(git -C "$repo")
  fi
  if [[ -z "$command" ]]; then
    command="$(git "${where[@]}" config --get core.sshCommand 2>/dev/null)" || rc=$?
    # Status 1: the key is not set.
    if [[ $rc -eq 1 && -z "${GIT_SSH:-}" ]]; then command="ssh"; fi
  fi
  program="${command#"${command%%[![:space:]]*}"}"
  case "$program" in
    \"*) program="${program#\"}"; program="${program%%\"*}" ;;
    \'*) program="${program#\'}"; program="${program%%\'*}" ;;
    *) program="${program%%[[:space:]]*}" ;;
  esac
  case "${program##*[/\\]}" in
    ssh|ssh.exe)
      GIT_SSH_COMMAND="$command -o BatchMode=yes -o ConnectTimeout=10" "${run[@]}" "$@" ;;
    *) "${run[@]}" "$@" ;;
  esac
}
