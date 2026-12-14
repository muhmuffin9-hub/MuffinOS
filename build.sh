#!/bin/bash
# MuffinOS ISO builder. Run on 64-bit Debian 13:  sudo ./build.sh
set -e
[ "$EUID" -eq 0 ] || { echo "Run with: sudo ./build.sh"; exit 1; }
cd "$(dirname "$(readlink -f "$0")")"

apt update
apt install -y live-build

mkdir -p build
cd build
lb clean

lb config \
  --distribution trixie \
  --architecture amd64 \
  --binary-images iso-hybrid \
  --debian-installer live \
  --archive-areas "main contrib non-free-firmware" \
  --iso-volume MuffinOS \
  --bootappend-live "boot=live components hostname=muffinos username=muffin"

mkdir -p config/package-lists config/hooks/normal \
         config/includes.chroot/usr/local/bin config/includes.chroot/etc

# Apps baked into the ISO
cat > config/package-lists/muffin.list.chroot <<'EOF'
xfce4
xfce4-terminal
lightdm
network-manager-gnome
firefox-esr
flatpak
gnome-software
gnome-software-plugin-flatpak
sudo
firmware-linux
firmware-iwlwifi
firmware-realtek
EOF

# The "muffin" command
cat > config/includes.chroot/usr/local/bin/muffin <<'EOF'
#!/bin/sh
case "$1" in
  add)    shift; sudo apt update && sudo apt install "$@" ;;
  remove) shift; sudo apt remove "$@" ;;
  bake)   sudo apt update && sudo apt full-upgrade ;;
  find)   shift; apt search "$@" ;;
  *)      echo "Usage: muffin add|remove|find <app>  or  muffin bake" ;;
esac
EOF
chmod +x config/includes.chroot/usr/local/bin/muffin

# Welcome art for text logins
cat > config/includes.chroot/etc/motd <<'EOF'
     .-"""-.
    (  o  o )   Welcome to MuffinOS
     \_____/
     |||||||
EOF

# Branding and the Flathub app store
cat > config/hooks/normal/0100-muffin.hook.chroot <<'EOF'
#!/bin/sh
set -e
sed -i 's/^PRETTY_NAME=.*/PRETTY_NAME="MuffinOS"/' /usr/lib/os-release
flatpak remote-add --if-not-exists flathub https://dl.flathub.org/repo/flathub.flatpakrepo
EOF
chmod +x config/hooks/normal/0100-muffin.hook.chroot

lb build
echo "Done! Your ISO is in: $(pwd)"
ls -lh ./*.iso
