#!/usr/bin/env bash

# https://www.gnu.org/software/bash/manual/html_node/The-Set-Builtin.html
set -o pipefail # If set, the return value of a pipeline is the value of the last (rightmost) command to exit with a non-zero status, or zero if all commands in the pipeline exit successfully. This option is disabled by default.
set -e # set -o errexit # set -e # Exit immediately if a pipeline, which may consist of a single simple command, a list, or a compound command returns a non-zero status.
set -u # set -o nounset # set -u # Treat unset variables and parameters other than the special parameters ‘@’ or ‘*’, or array variables subscripted with ‘@’ or ‘*’, as an error when performing parameter expansion. An error message will be written to the standard error, and a non-interactive shell will exit.
# set -o xtrace  # set -x # Print a trace of simple commands, for commands, case commands, select commands, and arithmetic for commands and their arguments or associated word lists after they are expanded and before they are executed. The value of the PS4 variable is expanded and the resultant value is printed before the command and its expanded arguments.

# https://www.gnu.org/software/bash/manual/html_node/The-Shopt-Builtin.html
# shopt -s inherit_errexit # If set, command substitution inherits the value of the errexit option, instead of unsetting it in the subshell environment. This option is enabled when POSIX mode is enabled.

if [ -d ".git" ] || git rev-parse --git-dir >/dev/null 2>&1; then
  GIT_ROOT_DIRECTORY=$(git rev-parse --show-toplevel)
  echo "\${GIT_ROOT_DIRECTORY}: ${GIT_ROOT_DIRECTORY}"
fi

SCRIPT_DIRECTORY="$(cd "$(dirname "${BASH_SOURCE[0]}")" >/dev/null 2>&1 && pwd)"
echo "\${SCRIPT_DIRECTORY}: ${SCRIPT_DIRECTORY}"

# ----------------------------------------------------------------------

pushd "${GIT_ROOT_DIRECTORY}"
date -u +"%Y%m%dT%H%M%SZ"

# Check if the script is running as non-root user.
if [ ${EUID:-0} -eq 0 ] || [ "$(id -u)" -eq 0 ]; then
  echo "This script requires non-root access."
  exit 42
fi

# ----------------------------------------------------------------------

NIX_PATH='nixpkgs=channel:nixpkgs-unstable' \
  nix-shell \
  --packages ssh-to-age \
  --run 'sudo cat /etc/ssh/ssh_host_ed25519_key.pub | ssh-to-age'

nix shell nixpkgs#ssh-to-age \
  --command sh -c "sudo cat /etc/ssh/ssh_host_ed25519_key.pub | ssh-to-age"

# ----------------------------------------------------------------------

NIX_PATH='nixpkgs=channel:nixpkgs-unstable' \
  nix-shell \
  --packages ssh-to-age \
  --run 'cat ~/.ssh/id_ed25519.pub | ssh-to-age'

nix shell nixpkgs#ssh-to-age \
  --command sh -c "cat ~/.ssh/id_ed25519.pub | ssh-to-age"

# ----------------------------------------------------------------------

NIX_PATH='nixpkgs=channel:nixpkgs-unstable' \
  nix-shell \
  --packages ssh-to-age \
  --run "sudo ssh-to-age -private-key -i /etc/ssh/ssh_host_ed25519_key | sudo tee /etc/sops/age/keys.txt"

nix shell nixpkgs#ssh-to-age \
  --command sh -c "sudo ssh-to-age -private-key -i /etc/ssh/ssh_host_ed25519_key | sudo tee /etc/sops/age/keys.txt"

# ----------------------------------------------------------------------

NIX_PATH='nixpkgs=channel:nixpkgs-unstable' \
  nix-shell \
  --packages ssh-to-age \
  --run "ssh-to-age -private-key -i ~/.ssh/id_ed25519 | tee ~/.config/sops/age/keys.txt"

nix shell nixpkgs#ssh-to-age \
  --command sh -c "ssh-to-age -private-key -i ~/.ssh/id_ed25519 | tee ~/.config/sops/age/keys.txt"
