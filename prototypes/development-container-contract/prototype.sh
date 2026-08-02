#!/usr/bin/env bash
set -euo pipefail

prototype_dir=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
# shellcheck source=model.sh
source "$prototype_dir/model.sh"

contract=unified
project=ubuntu
launcher=devcontainer
target=mac
source_trust=trusted
view=surface
snapshot_all=false

valid_contract() { [[ $1 == native || $1 == unified || $1 == generated ]]; }
valid_project() { [[ $1 == ubuntu || $1 == cuda ]]; }
valid_launcher() { [[ $1 == devcontainer || $1 == compose || $1 == docker ]]; }

render() {
  if [[ -t 1 ]]; then
    printf '\033[2J\033[H'
  fi
  printf '\033[1mPROTOTYPE - development-container consumption contract\033[0m\n'
  printf '\033[2mQuestion: one project toolchain + one Portable Core across three launch paths\033[0m\n\n'
  printf '\033[1mContract\033[0m: %s\n' "$(contract_title "$contract")"
  printf '\033[1mShape\033[0m: %s\n' "$(contract_summary "$contract")"
  printf '\033[1mProject\033[0m: %s (%s)\n' "$project" "$(project_base "$project")"
  printf '\033[1mLaunch path\033[0m: %s\n\n' "$launcher"
  printf '\033[1mTarget\033[0m: %s  \033[1mSource Trust\033[0m: %s  \033[1mView\033[0m: %s\n\n' "$target" "$source_trust" "$view"

  if [[ $snapshot_all == true || $view == surface ]]; then
    printf '\033[1mRepository surface\033[0m\n'
    render_tree "$contract"
    printf '\n\033[1mState and tradeoffs\033[0m\n'
    render_tradeoffs "$contract"
  fi
  if [[ $snapshot_all == true || $view == image ]]; then
    printf '\n\033[1mPortable Core composition\033[0m\n'
    render_core_snippet "$contract" "$project"
    if [[ $contract == unified ]]; then
      printf '\n\033[1mShared runtime composition\033[0m\n'
      render_runtime_snippet "$project"
    fi
  fi
  if [[ $snapshot_all == true || $view == requests ]]; then
    printf '\n\033[1mShared secret/capability request\033[0m\n'
    render_request_snippet
    printf '\n\033[1mBuild-secret policy\033[0m\n'
    render_build_policy
  fi
  if [[ $snapshot_all == true || $view == launch ]]; then
    printf '\n\033[1mInvocation\033[0m\n'
    render_launch "$launcher" "$project"
    printf '\n\033[1mTrust and persistence policy\033[0m\n'
    render_policy
    printf '\n'
    render_browser_result "$target" "$source_trust"
  fi
  printf '\n'
}

if [[ ${1:-} == --snapshot ]]; then
  [[ $# == 4 ]] || { printf 'usage: %s --snapshot <native|unified|generated> <ubuntu|cuda> <devcontainer|compose|docker>\n' "$0" >&2; exit 2; }
  valid_contract "$2" && valid_project "$3" && valid_launcher "$4" || { printf 'invalid snapshot selection\n' >&2; exit 2; }
  contract=$2
  project=$3
  launcher=$4
  snapshot_all=true
  render
  exit 0
fi

while true; do
  render
  printf '\033[1mKeys\033[0m: [1] native  [2] unified  [3] generated  [u] Ubuntu  [c] CUDA\n'
  printf '      [v] Dev Containers  [o] Compose  [d] direct Docker\n'
  printf '      [f] files  [i] image/runtime  [r] requests  [l] launch/trust\n'
  printf '      [s] toggle source trust  [h] cycle host  [q] quit\n> '
  IFS= read -r -n 1 key || exit 0
  printf '\n'
  case "$key" in
    1) contract=native ;;
    2) contract=unified ;;
    3) contract=generated ;;
    u) project=ubuntu ;;
    c) project=cuda ;;
    v) launcher=devcontainer ;;
    o) launcher=compose ;;
    d) launcher=docker ;;
    f) view=surface ;;
    i) view=image ;;
    r) view=requests ;;
    l) view=launch ;;
    s)
      if [[ $source_trust == trusted ]]; then source_trust=untrusted; else source_trust=trusted; fi
      ;;
    h)
      case "$target" in
        mac) target=wsl ;;
        wsl) target=dgx-editor ;;
        dgx-editor) target=dgx-ssh ;;
        dgx-ssh) target=mac ;;
      esac
      ;;
    q) exit 0 ;;
  esac
done
