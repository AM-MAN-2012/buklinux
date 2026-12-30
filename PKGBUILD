pkgname=buklinux
pkgver=1.1.0
pkgrel=1
pkgdesc="A macOS-like desktop shell written from scratch with Quickshell"
arch=('x86_64')
license=('MIT')
options=('!debug')
# 예전 이름(torii-shell) 패키지를 대신함
replaces=('torii-shell')
conflicts=('torii-shell')
install=buklinux.install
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
         'noto-fonts-emoji' 'networkmanager-openvpn' 'wireguard-tools' 'curl'
         'gnome-disk-utility' 'exfatprogs' 'dosfstools' 'ntfs-3g'
         'wayfire' 'wlr-randr' 'wlopm' 'wlsunset' 'xdg-desktop-portal-wlr' 'gtk4')
# Wayfire 둥근 창 모서리 플러그인 (MIT). 시험한 커밋으로 고정
makedepends=('git' 'meson' 'ninja' 'cmake' 'glm' 'vulkan-headers')
source=("pixdecor::git+https://github.com/soreau/pixdecor.git#commit=bbe05b472d7b81537ebadc594f0b6fe70b94c20d")
sha256sums=('SKIP')
optdepends=('firefox: web browser pinned to the dock'
            'fcitx5-configtool: input method settings')

build() {
  meson setup --wipe "$srcdir/build-pixdecor" "$srcdir/pixdecor" --prefix=/usr
  ninja -C "$srcdir/build-pixdecor"
  # 부키 창 미리보기 플러그인 (plugin/buk-thumb.cpp)
  g++ -shared -fPIC -O2 -std=c++17 -DWLR_USE_UNSTABLE -DWAYFIRE_PLUGIN $(pkg-config --cflags wayfire cairo) \
    "$startdir/plugin/buk-thumb.cpp" -o "$srcdir/libbuk-thumb.so" $(pkg-config --libs cairo)
}

package() {
  DESTDIR="$pkgdir" meson install -C "$srcdir/build-pixdecor"
  install -Dm755 "$srcdir/libbuk-thumb.so" "$pkgdir/usr/lib/wayfire/libbuk-thumb.so"
  install -Dm644 "$startdir/plugin/buk-thumb.xml" "$pkgdir/usr/share/wayfire/metadata/buk-thumb.xml"
  install -Dm644 "$startdir/LICENSE" "$pkgdir/usr/share/licenses/buklinux/LICENSE"
  local share="$pkgdir/usr/share/buklinux"
  install -d "$share"
  cp -r --no-preserve=ownership "$startdir/shell" "$startdir/defaults" "$share/"
  find "$share" -type d -exec chmod 755 {} +
  find "$share" -type f -exec chmod 644 {} +
  install -Dm755 "$startdir/session/buk-session" "$pkgdir/usr/bin/buk-session"
  install -Dm755 "$startdir/session/buk-ctl" "$pkgdir/usr/bin/buk-ctl"
  local tool
  for tool in buk-shot buk-archive buk-files-setup buk-stats buk-system buk-fs buk-text buk-pkg buk-perf buk-bell buk-record buk-term buk-greeter buk-admin buk-backup buk-dictate buk-cast buk-print buk-net buk-users buk-wm buk-format; do
    install -Dm755 "$startdir/session/$tool" "$pkgdir/usr/bin/$tool"
  done
  for tool in settings screenshot disks archive activity files notes viewer camera pdf calc calendar; do
    install -Dm644 "$startdir/session/buk-$tool.desktop" "$pkgdir/usr/share/applications/buk-$tool.desktop"
  done
  install -Dm644 "$startdir/session/buklinux.desktop" "$pkgdir/usr/share/wayland-sessions/buklinux.desktop"
}
