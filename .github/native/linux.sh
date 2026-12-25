#!/bin/bash
# Disposable Linux workers only. Use separate jobs: bash linux.sh deb / bash linux.sh rpm
set -Eeuo pipefail
mode=$1
if [[ $mode == fedora-guest ]]; then
  set -x
  [[ $EUID == 0 && $PWD == /midan-test && $(systemd-detect-virt --container) == systemd-nspawn ]]
  mode=rpm
  admin=()
else
  [[ $GITHUB_ACTIONS == true && $RUNNER_OS == Linux && $RUNNER_ENVIRONMENT == github-hosted ]]
  [[ -f smoke.py && -f midan.$mode && ( $mode == deb || $mode == rpm ) ]]
  admin=(sudo)
  if [[ $mode == rpm ]]; then
    # Boot a fresh Fedora userspace with its own systemd, RPM database and
    # loopback device. Do not install RPMs with dependency checks disabled.
    sudo apt-get -qq update
    sudo apt-get -qq install -y --no-install-recommends systemd-container
    # Keep the workspace private but give the guest's / its normal search permissions.
    root="$(mktemp -d "$RUNNER_TEMP/fedora.XXXXXXXX")/rootfs"
    sudo install -d -m 755 -o root -g root "$root"
    image=
    for i in registry.fedoraproject.org/fedora:44 docker.io/library/fedora:44; do
      if docker pull "$i"; then image=$i; break; fi
    done
    [[ -n $image ]]
    cid=$(docker create "$image" /bin/bash -ec \
      'dnf -y --setopt=install_weak_deps=False install systemd dbus-broker dbus-daemon shadow-utils libstdc++ python3 procps-ng && dnf clean all')
    trap 'docker rm -f "$cid" >/dev/null || true' EXIT
    docker start -a "$cid"
    [[ "$(docker inspect -f '{{.State.ExitCode}}' "$cid")" == 0 ]]
    docker export "$cid" | sudo tar -C "$root" -xf -
    sudo chmod 755 "$root"
    sudo install -d -m 700 "$root/midan-test"
    sudo install -m 600 "$0" "$root/midan-test/linux.sh"
    sudo install -m 600 midan.rpm smoke.py "$root/midan-test"
    # No credentials or checkout are mounted in this VM's container.
    sudo tee "$root/etc/systemd/system/midan-test.service" >/dev/null <<'UNIT'
[Unit]
Description=Offline Midan installation test
After=basic.target
[Service]
Type=oneshot
WorkingDirectory=/midan-test
ExecStart=/bin/bash linux.sh fedora-guest
ExecStartPost=/usr/bin/touch /midan-test/passed
ExecStopPost=/usr/bin/systemctl --no-block poweroff
StandardOutput=append:/midan-test/report.txt
StandardError=inherit
TimeoutStartSec=300
UNIT
    sudo mkdir -p "$root/etc/systemd/system/multi-user.target.wants"
    sudo ln -s ../midan-test.service "$root/etc/systemd/system/multi-user.target.wants/midan-test.service"
    echo 'Booting clean Fedora systemd test container'
    result=0
    sudo timeout 390s systemd-nspawn --boot --directory="$root" --machine=midan-rpm \
      --settings=no --private-network --resolv-conf=off --console=pipe --register=no --link-journal=no \
      -- --unit=multi-user.target --show-status=yes || result=$?
    sudo cat "$root/midan-test/report.txt"
    [[ $result == 0 ]]
    sudo test -f "$root/midan-test/passed"
    echo 'Fedora RPM and systemd lifecycle passed'
    exit 0
  fi
fi
as_root() { "${admin[@]}" "$@"; }
case "$(uname -m)" in
  aarch64) node_arch=arm64 ;;
  x86_64) node_arch=x64 ;;
  *) exit 1 ;;
esac
echo "Testing $mode on $(uname -m)"
grep '^PRETTY_NAME=' /etc/os-release
data=/var/lib/midan
app=/opt/midan
entry=/usr/share/applications/midan.desktop
unit=/usr/lib/systemd/system/midan.service
for path in "$app" "$entry" "$unit" "$data" /etc/midan; do
  [[ ! -e $path && ! -L $path ]] || { echo 'Existing installation. Stopping.'; exit 1; }
done
if id midan >/dev/null 2>&1; then echo 'Existing Midan account. Stopping.'; exit 1; fi
diagnose() {
  trap - ERR
  set +e
  as_root systemctl show midan.service -p ActiveState -p SubState -p Result -p ExecMainStatus
  as_root journalctl --no-pager -n 35 -u midan.service
  ls -ld /opt /opt/midan /opt/midan/node /var/lib/midan
  command -v ldd && ldd /opt/midan/node
  /opt/midan/node --version
  exit 1
}
trap diagnose ERR

install_package() {
  if [[ $mode == deb ]]; then
    [[ $(dpkg-deb -f midan.deb Architecture) == "$(dpkg --print-architecture)" ]]
    as_root dpkg -i ./midan.deb
    dpkg-query -W -f='${Status}' midan | grep -q 'install ok installed'
  else
    [[ $(rpm -qp --qf '%{ARCH}' midan.rpm) == "$(uname -m)" ]]
    rpm -ivh ./midan.rpm
    rpm -q midan
  fi
  [[ -x $app/node && "$("$app/node" -p 'process.arch')" == "$node_arch" ]]
  [[ "$(as_root stat -c '%U:%G:%a' "$data")" == midan:midan:700 ]]
  grep -Fxq 'Exec=xdg-open http://127.0.0.1:8341/' "$entry"
  grep -Fxq 'Icon=/opt/midan/apps/web/brand.svg' "$entry"
  [[ -s $app/apps/web/brand.svg ]]
  grep -Fxq 'ConditionFileIsExecutable=/opt/midan/node' "$unit"
  if grep -q '^ConditionPathIsExecutable=' "$unit"; then return 1; fi
  [[ $(as_root systemctl show midan.service -p ConditionResult --value) == yes ]]
  echo 'Verified the installed executable condition in the live service manager'
  as_root systemctl is-enabled --quiet midan.service
}
ready() {
  local i
  for i in {1..40}; do
    if python3 -c 'import urllib.request; assert urllib.request.urlopen("http://127.0.0.1:8341/", timeout=2).status==200' 2>/dev/null; then
      pid=$(as_root systemctl show midan.service -p MainPID --value)
      [[ $pid =~ ^[1-9][0-9]*$ && $(ps -p "$pid" -o uid= | tr -d ' ') == "$(id -u midan)" ]]
      as_root systemctl is-active --quiet midan.service
      echo 'systemd service is running as midan and launcher URL responded'
      return
    fi
    sleep 1
  done
  return 1
}
remove_package() {
  if [[ $mode == deb ]]; then as_root dpkg --remove midan; else rpm -e midan; fi
  if as_root systemctl is-active --quiet midan.service; then return 1; fi
  [[ ! -e $app/node && ! -e $entry && ! -e $unit ]]
  as_root test -s "$data/company.sqlite"
  as_root test -s "$data/identity/installation.sqlite"
  echo 'Uninstalled, service stopped, company and installation databases retained'
}
install_package
ready
python3 smoke.py create
first_pid=$pid
as_root systemctl restart midan.service
ready
[[ $first_pid != "$pid" ]]
python3 smoke.py verify
remove_package
install_package
ready
python3 smoke.py verify
remove_package
echo "$mode installation, service, restart, removal and reinstall passed"
