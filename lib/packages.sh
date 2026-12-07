# shellcheck shell=bash

_missing() {
  (($#)) || return 0
  pacman -T "$@" || true
}

# A reviewed PKGBUILD commit (paru 2.2.1): its checksums match the release
# digests on Morganamilo/paru. AUR packages get taken over, and this one builds
# with --noconfirm before anything can be reviewed.
PARU_BIN_COMMIT=1f8f309d0a77ce6ff76d39900a0bc0a8b564cd71

ensure_paru() {
  have paru && return 0
  log "installing paru (AUR helper)"
  local tmp
  tmp=$(mktemp -d)
  git clone -q https://aur.archlinux.org/paru-bin.git "$tmp/paru-bin"
  git -C "$tmp/paru-bin" checkout -q "$PARU_BIN_COMMIT"
  (cd "$tmp/paru-bin" && makepkg -s --noconfirm && sudo pacman -U --noconfirm paru-bin-[0-9]*.pkg.tar.zst)
  rm -rf "$tmp"
}

install_packages() {
  local m pac=() aur=()
  for m in "$@"; do
    mapfile -t -O "${#pac[@]}" pac < <(read_list "$WS_ROOT/modules/$m/packages")
    mapfile -t -O "${#aur[@]}" aur < <(read_list "$WS_ROOT/modules/$m/aur")
  done
  mapfile -t pac < <(_missing "${pac[@]}")
  mapfile -t aur < <(_missing "${aur[@]}")
  if ((${#pac[@]})); then
    log "pacman: ${pac[*]}"
    sudo pacman -S --needed --noconfirm "${pac[@]}"
  fi
  if ((${#aur[@]})); then
    ensure_paru
    log "aur: ${aur[*]}"
    # The release age guards upgrades of what is installed. Missing packages
    # come in whatever version is current, or a fresh machine would wait for
    # its browser.
    paru -S --needed --noconfirm --nominimumreleaseage "${aur[@]}"
  fi
}

all_declared_packages() {
  local f
  for f in "$WS_ROOT"/modules/*/packages "$WS_ROOT"/modules/*/aur; do
    read_list "$f"
  done | sort -u
}
