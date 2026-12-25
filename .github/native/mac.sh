#!/bin/bash
# Only for a fresh GitHub-hosted macOS test VM. No user data or signing credentials.
set -euo pipefail
[[ "$GITHUB_ACTIONS" == true && "$RUNNER_OS" == macOS && "$(uname -s)" == Darwin ]]
[[ -f midan.pkg && -f smoke.py ]]
case "$(uname -m)" in
  arm64) node_arch=arm64 ;;
  x86_64) node_arch=x64 ;;
  *) exit 1 ;;
esac
sw_vers -productVersion
echo "Testing PKG on $(uname -m)"
id=app.midan.host
program=/opt/midan
plist=/Library/LaunchDaemons/app.midan.host.plist
launcher=/Applications/Midan.webloc
data='/Library/Application Support/Midan'
for item in "$program" "$plist" "$launcher" "$data"; do
  [[ ! -e "$item" && ! -L "$item" ]] || { echo 'Existing installation. Stopping.'; exit 1; }
done
if id _midan >/dev/null 2>&1 || pkgutil --pkg-info "$id" >/dev/null 2>&1; then
  echo 'Unexpected service account or package receipt.'
  exit 1
fi

install_package() {
  sudo /usr/sbin/installer -pkg "$PWD/midan.pkg" -target / -verboseR -dumplog
  pkgutil --pkg-info "$id"
  plutil -lint "$plist" "$launcher"
  [[ -x "$program/node" && "$("$program/node" -p 'process.arch')" == "$node_arch" ]]
  [[ "$(sudo stat -f '%Su:%Sg:%Lp' "$data")" == '_midan:_midan:700' ]]
  url="$(plutil -extract URL raw -o - "$launcher")"
  [[ "$url" == 'http://127.0.0.1:8341/' ]]
}

ready() {
  local i
  for i in {1..45}; do
    if curl --silent --fail --max-time 2 -o /dev/null "$url"; then
      service_pid="$(sudo launchctl print "system/$id" | awk '$1=="pid" && $2=="=" {if(!found++)print $3}')"
      [[ "$service_pid" =~ ^[0-9]+$ && "$(ps -p "$service_pid" -o uid= | tr -d ' ')" == "$(id -u _midan)" ]]
      echo 'Verified launcher URL and launchd process identity'
      return
    fi
    sleep 1
  done
  sudo launchctl print "system/$id" | grep -E 'state =|last exit code|last terminating signal' || true
  return 1
}

install_package
ready
python3 smoke.py create
first_pid=$service_pid
sudo launchctl kickstart -k "system/$id"
ready
[[ "$first_pid" != "$service_pid" ]]
python3 smoke.py verify

# macOS has no general package uninstaller. Move only the three payload
# locations created in this disposable VM, preserving the service's data.
sudo launchctl bootout "system/$id"
saved="$(sudo mktemp -d /private/tmp/midan-check.XXXXXXXX)"
sudo mv "$program" "$plist" "$launcher" "$saved/"
sudo pkgutil --forget "$id"
sudo test -s "$data/company.sqlite"
sudo test -s "$data/identity/installation.sqlite"
[[ ! -e "$program" && ! -e "$launcher" && ! -e "$plist" ]]
echo 'Manual removal retained company and identity databases'
install_package
ready
python3 smoke.py verify
sudo launchctl bootout "system/$id"
echo 'macOS PKG install, restart, manual removal and reinstall passed'
