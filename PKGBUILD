pkgname=torii-shell
pkgver=0.17.0
pkgrel=1
pkgdesc="A macOS-like desktop shell written from scratch with Quickshell"
arch=('x86_64')
license=('custom')
options=('!debug')
depends=('hyprland' 'quickshell' 'qt6-svg' 'qt6-wayland' 'qt6-imageformats' 'webp-pixbuf-loader' 'ghostscript' 'foot' 'thunar' 'nano'
         'networkmanager' 'bluez' 'bluez-utils' 'pipewire-audio' 'util-linux' 'zenity' 'upower' 'brightnessctl' 'wireplumber' 'pipewire-pulse'
         'fcitx5' 'fcitx5-hangul' 'fcitx5-gtk' 'fcitx5-qt'
         'noto-fonts-cjk' 'papirus-icon-theme' 'xdg-desktop-portal-hyprland'
         'grim' 'slurp' 'wl-clipboard' 'xdg-utils' 'xdg-user-dirs' 'python' 'libarchive' '7zip' 'udisks2' 'hyprpolkitagent'
         'hypridle' 'hyprlock' 'hyprsunset' 'power-profiles-daemon' 'python-gobject' 'pipewire-audio' 'glib2' 'gtk3' 'gsettings-desktop-schemas' 'polkit'
         'qt6-multimedia' 'qt6-multimedia-ffmpeg' 'pciutils'
         'cliphist' 'wf-recorder' 'poppler' 'libnotify'
         'ttf-jetbrains-mono' 'ttf-fira-code' 'ttf-cascadia-code' 'ttf-hack'
         'greetd' 'greetd-agreety' 'cage' 'pacman-contrib'
         'cups' 'cups-filters' 'avahi' 'nss-mdns' 'ipp-usb' 'ufw'
         'whisper-cpp' 'wtype' 'git' 'less'
         'noto-fonts-emoji' 'fprintd' 'networkmanager-openvpn' 'dnsmasq' 'wireguard-tools' 'curl'
         'wayfire' 'wlr-randr' 'wlopm' 'wlsunset' 'xdg-desktop-portal-wlr')
makedepends=('git' 'gcc' 'make' 'pkgconf')
# 창 버튼용 공식 플러그인. Hyprland 0.57.2에 맞춘 커밋으로 고정
source=("hyprland-plugins::git+https://github.com/hyprwm/hyprland-plugins.git#commit=2e03a09a92ba8b0adcd2840a69d84ffc2174b886")
sha256sums=('SKIP')
optdepends=('firefox: web browser pinned to the dock'
            'fcitx5-configtool: input method settings')

prepare() {
  # 제목줄 끌기가 끝날 때 torii.drop() 을 부르게 함 (화면 가장자리에 창 붙이기)
  local f="$srcdir/hyprland-plugins/hyprbars/barDeco.cpp"
  grep -q 'torii.drop()' "$f" || sed -i '/Dragging ended on.*m_pWindow\.lock/i\        Config::Supplementary::executor()->spawn("hyprctl eval \x27torii.drop()\x27");' "$f"
  grep -q 'torii.drop()' "$f"
  # 상단바 위에서 마우스를 놓아도 끌기가 끝나게 함 (원래는 무시돼서 최대화가 안 됨)
  grep -q 'torii-release' "$f" || sed -i '/^void CHyprBar::onMouseButton/a\    if (e.state != WL_POINTER_BUTTON_STATE_PRESSED \&\& m_bDraggingThis) { handleUpEvent(info); return; } // torii-release' "$f"
  grep -q 'torii-release' "$f"
}

build() {
  make -C "$srcdir/hyprland-plugins/hyprbars"
}

package() {
  install -Dm755 "$srcdir/hyprland-plugins/hyprbars/hyprbars.so" "$pkgdir/usr/lib/torii-shell/hyprbars.so"
  local share="$pkgdir/usr/share/torii-shell"
  install -d "$share"
  cp -r --no-preserve=ownership "$startdir/shell" "$startdir/defaults" "$share/"
  find "$share" -type d -exec chmod 755 {} +
  find "$share" -type f -exec chmod 644 {} +
  install -Dm755 "$startdir/session/torii-session" "$pkgdir/usr/bin/torii-session"
  install -Dm755 "$startdir/session/torii-ctl" "$pkgdir/usr/bin/torii-ctl"
  local tool
  for tool in torii-shot torii-archive torii-files-setup torii-stats torii-system torii-fs torii-text torii-pkg torii-perf torii-bell torii-record torii-term torii-greeter torii-admin torii-backup torii-dictate torii-cast torii-print torii-net torii-users torii-wm; do
    install -Dm755 "$startdir/session/$tool" "$pkgdir/usr/bin/$tool"
  done
  for tool in settings screenshot disks archive activity files notes viewer camera pdf calc calendar; do
    install -Dm644 "$startdir/session/torii-$tool.desktop" "$pkgdir/usr/share/applications/torii-$tool.desktop"
  done
  install -Dm644 "$startdir/session/torii-shell.desktop" "$pkgdir/usr/share/wayland-sessions/torii-shell.desktop"
}
