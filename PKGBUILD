pkgname=torii-shell
pkgver=0.1.0
pkgrel=1
pkgdesc="A macOS-like desktop shell written from scratch with Quickshell"
arch=('any')
license=('custom')
depends=('hyprland' 'quickshell' 'qt6-svg' 'qt6-wayland' 'foot' 'thunar' 'nano'
         'networkmanager' 'upower' 'brightnessctl' 'wireplumber' 'pipewire-pulse'
         'fcitx5' 'fcitx5-hangul' 'fcitx5-gtk' 'fcitx5-qt'
         'noto-fonts-cjk' 'papirus-icon-theme' 'xdg-desktop-portal-hyprland')
optdepends=('firefox: web browser pinned to the dock'
            'fcitx5-configtool: input method settings')

package() {
  local share="$pkgdir/usr/share/torii-shell"
  install -d "$share"
  cp -r --no-preserve=ownership "$startdir/shell" "$startdir/defaults" "$share/"
  find "$share" -type d -exec chmod 755 {} +
  find "$share" -type f -exec chmod 644 {} +
  install -Dm755 "$startdir/session/torii-session" "$pkgdir/usr/bin/torii-session"
  install -Dm755 "$startdir/session/torii-ctl" "$pkgdir/usr/bin/torii-ctl"
  install -Dm644 "$startdir/session/torii-shell.desktop" "$pkgdir/usr/share/wayland-sessions/torii-shell.desktop"
}
