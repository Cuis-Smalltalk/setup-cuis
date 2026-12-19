#!/usr/bin/env bash
# Installs Cuis Smalltalk from a ref of Cuis-Smalltalk-Dev and puts the `cuis` command in the PATH.
#
# Expects the variables of a GitHub Actions runner (GITHUB_WORKSPACE, GITHUB_OUTPUT, GITHUB_PATH,
# RUNNER_OS, RUNNER_ARCH, RUNNER_TEMP) and REF, the branch, tag or full commit hash to install.

set -euo pipefail

readonly REPOSITORY_URL="https://github.com/Cuis-Smalltalk/Cuis-Smalltalk-Dev"

fail() {
  echo "::error::$1" >&2
  exit 1
}

runs_on_windows() {
  [[ "$RUNNER_OS" == "Windows" ]]
}

# Git Bash on Windows works with /d/a/... paths, but the outputs and the VM need D:/a/...
path_for_the_runner() {
  if runs_on_windows; then
    cygpath --mixed "$1"
  else
    echo "$1"
  fi
}

path_for_bash() {
  if runs_on_windows; then
    cygpath --unix "$1"
  else
    echo "$1"
  fi
}

fetch_cuis() {
  local a_directory="$1"

  git init --quiet "$a_directory"
  git -C "$a_directory" remote add origin "$REPOSITORY_URL"
  git -C "$a_directory" fetch --quiet --depth 1 origin "$REF"
  git -C "$a_directory" -c advice.detachedHead=false checkout --quiet FETCH_HEAD
}

# The 32 bits image lives in CuisImage/32BitsImage/, so only the first level is searched.
image_in() {
  local a_directory="$1"
  local images=("$a_directory"/CuisImage/Cuis*.image)

  echo "${images[0]}"
}

vm_in() {
  local a_directory="$1"
  local vm_in_the_app

  case "$RUNNER_OS/$RUNNER_ARCH" in
    Linux/X64) vm_in_the_app="Linux-x86_64/squeak" ;;
    Linux/ARM64) vm_in_the_app="Linux-arm64/squeak" ;;
    macOS/ARM64) vm_in_the_app="MacOS/Squeak" ;;
    # Squeak.exe is a GUI program, whose output never reaches the console.
    Windows/X64) vm_in_the_app="Windows-x86_64/SqueakConsole.exe" ;;
    *) fail "Cuis cannot run on $RUNNER_OS $RUNNER_ARCH: only Linux X64, Linux ARM64, macOS ARM64 and Windows X64 are supported." ;;
  esac
  echo "$a_directory/CuisVM.app/Contents/$vm_in_the_app"
}

# What each VM needs to run without a window. Linux also takes the encoding from RunCuisOnLinux.sh.
headless_options() {
  case "$RUNNER_OS" in
    Linux) echo "-vm-display-null -encoding UTF-8" ;;
    *) echo "-headless" ;;
  esac
}

# The -u that the launchers pass before the image arguments installs the updates in CoreUpdates/
# that are newer than the image, so the image runs as the ref has it.
write_bash_command() {
  local a_vm="$1"
  local an_image="$2"
  local a_command="$3"

  printf '#!/usr/bin/env bash\nexec %q %s %q -u "$@"\n' \
    "$a_vm" \
    "$(headless_options)" \
    "$(path_for_the_runner "$an_image")" \
    >"$a_command"
  chmod +x "$a_command"
}

write_cmd_command() {
  local a_vm="$1"
  local an_image="$2"
  local a_command="$3"

  printf '@echo off\r\n"%s" %s "%s" -u %%*\r\nexit /b %%ERRORLEVEL%%\r\n' \
    "$(cygpath --windows "$a_vm")" \
    "$(headless_options)" \
    "$(cygpath --windows "$an_image")" \
    >"$a_command.cmd"
}

install_cuis() {
  local directory
  local image
  local vm
  local commands_directory

  directory="$(path_for_bash "$GITHUB_WORKSPACE")/Cuis-Smalltalk-Dev"
  fetch_cuis "$directory"
  image="$(image_in "$directory")"
  vm="$(vm_in "$directory")"

  commands_directory="$(path_for_bash "$RUNNER_TEMP")/setup-cuis"
  mkdir -p "$commands_directory"
  write_bash_command "$vm" "$image" "$commands_directory/cuis"
  if runs_on_windows; then
    write_cmd_command "$vm" "$image" "$commands_directory/cuis"
    cygpath --windows "$commands_directory" >>"$GITHUB_PATH"
  else
    echo "$commands_directory" >>"$GITHUB_PATH"
  fi
  echo "image=$(path_for_the_runner "$image")" >>"$GITHUB_OUTPUT"
  echo "directory=$(path_for_the_runner "$directory")" >>"$GITHUB_OUTPUT"
  echo "Cuis $(basename "$image") installed in $(path_for_the_runner "$directory")"
}

install_cuis
