#!/bin/sh
set -eu
cd "$(dirname "$0")"
if [ ! -s linux ]; then
  curl -fL https://dl-cdn.alpinelinux.org/alpine/v3.22/releases/x86_64/netboot/vmlinuz-virt -o linux.part
  mv linux.part linux
fi
if [ ! -s root.gz ]; then
  d=$(mktemp -d)
  trap 'rm -rf "$d"' EXIT
  mkdir -p "$d"/bin "$d"/dev "$d"/proc "$d"/sys "$d"/tmp "$d"/home/student "$d"/etc
  echo 'root:x:0:0:root:/home/student:/bin/sh' > "$d"/etc/passwd
  cp "$(command -v busybox)" "$d/bin/"
  cp init "$d/"
  cp check demo "$d/bin/"
  chmod +x "$d/init" "$d/bin/"*
  (cd "$d/bin"; for a in $(busybox --list); do [ -e "$a" ] || ln -s busybox "$a"; done)
  (cd "$d"; find . | cpio -o -H newc > ../"$(basename "$d")".cpio)
  gzip -c "$d.cpio" > root.gz
  rm "$d.cpio"
  rm -rf "$d"
  trap - EXIT
fi
mode=''
[ "${1:-}" != demo ] || mode=labdemo
exec qemu-system-x86_64 -accel tcg -m 256 -nic none -nodefaults -display none -serial stdio -no-reboot -kernel linux -initrd root.gz -append "console=ttyS0 quiet panic=1 $mode"
