#!/usr/bin/env bash
set -euo pipefail
[[ $EUID == 0 ]] || { echo 'Run with sudo bash build.sh on a Debian-compatible build host'; exit 1; }
base="$(cd "$(dirname "$0")" && pwd)"
work="${FURY_BUILD_DIR:-/var/tmp/fury-os-build}"
[[ ! -e "$work" ]] || { echo "Build directory already exists: $work (choose a new FURY_BUILD_DIR)"; exit 1; }
apt-get update
apt-get install -y live-build python3 librsvg2-bin
mkdir -p "$work"; cd "$work"
lb config --distribution bookworm --architectures amd64 --binary-images iso-hybrid --archive-areas 'main contrib non-free non-free-firmware' --iso-application 'FURY OS' --iso-volume 'FURY_OS' --bootappend-live 'boot=live components quiet splash username=fury hostname=fury-os'
mkdir -p config/package-lists config/includes.chroot/usr/share/backgrounds/fury config/includes.chroot/usr/local/bin config/includes.chroot/etc/xdg/autostart config/includes.chroot/etc/skel/Desktop
cat > config/package-lists/fury.list.chroot <<'PKGS'
task-xfce-desktop
firefox-esr
xfce4-terminal
thunar
mesa-utils
firmware-linux
firmware-misc-nonfree
sudo
plymouth
plymouth-themes
steam-installer
lutris
PKGS
cp "$base/dragon.svg" config/includes.chroot/usr/share/backgrounds/fury/logo.svg
cat > config/includes.chroot/usr/share/backgrounds/fury/wallpaper.svg <<'SVG'
<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 1920 1080"><defs><radialGradient id="r"><stop stop-color="#470719"/><stop offset="1" stop-color="#050505"/></radialGradient></defs><rect width="1920" height="1080" fill="url(#r)"/><path d="M0 1000 L600 0 H680 L80 1080 H0 Z M1500 1080 L1920 340 V520 L1600 1080 Z" fill="#8c0829"/><g transform="translate(640 360) scale(2)"><path d="M112 22 H220 L200 43 H146 L134 58 H190 L171 79 H120 L89 113 H65 Z" fill="#ff1744"/><path d="M83 39 L111 22 L66 86 L43 98 Z M213 48 L239 31 L205 78 L181 90 Z" fill="#b8002b"/><text x="160" y="145" text-anchor="middle" font-family="sans-serif" font-weight="bold" font-size="31" fill="white" letter-spacing="7">FURY OS</text></g></svg>
SVG
cat > config/includes.chroot/usr/local/bin/fury-wallpaper <<'SH'
#!/bin/sh
sleep 3
for prop in $(xfconf-query -c xfce4-desktop -l 2>/dev/null | grep '/last-image$'); do
 xfconf-query -c xfce4-desktop -p "$prop" -s /usr/share/backgrounds/fury/wallpaper.svg || true
done
SH
chmod +x config/includes.chroot/usr/local/bin/fury-wallpaper
cat > config/includes.chroot/etc/xdg/autostart/fury-wallpaper.desktop <<'DESK'
[Desktop Entry]
Type=Application
Name=FURY Wallpaper
Exec=/usr/local/bin/fury-wallpaper
OnlyShowIn=XFCE;
DESK
theme=config/includes.chroot/usr/share/plymouth/themes/fury
mkdir -p "$theme" config/hooks/live
python3 "$base/animate.py" "$theme"
cat > "$theme/fury.plymouth" <<'PLY'
[Plymouth Theme]
Name=FURY Dragon
Description=FURY OS animated dragon
ModuleName=script
[script]
ImageDir=/usr/share/plymouth/themes/fury
ScriptFile=/usr/share/plymouth/themes/fury/fury.script
PLY
cat > "$theme/fury.script" <<'PLY'
Window.SetBackgroundTopColor(0.01,0.0,0.01);
Window.SetBackgroundBottomColor(0.01,0.0,0.01);
for (i=0;i<24;i++) {
  name = "frame-";
  if (i<10) name += "0";
  name += i + ".png";
  frames[i] = Image(name);
}
sprite = Sprite();
sprite.SetX((Window.GetWidth()-800)/2);
sprite.SetY((Window.GetHeight()-600)/2);
fun refresh() {
  n = Math.Int( Plymouth.GetTime() * 12 ) % 24;
  sprite.SetImage(frames[n]);
}
Plymouth.SetRefreshFunction(refresh);
PLY
cat > config/hooks/live/0900-fury-plymouth.hook.chroot <<'HOOK'
#!/bin/sh
set -e
plymouth-set-default-theme -R fury
HOOK
chmod +x config/hooks/live/0900-fury-plymouth.hook.chroot
lb build
echo "ISO output in $work"
