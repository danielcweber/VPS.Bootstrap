#!/bin/bash
#
# Bootstraps a new server running Debian 13 or later: updates the system, installs Podman, creates the container user
# podmanuser and the administrator dcw, clones a repository to /opt and runs its setup script. Runs once, as root.

set -e

if [ "$(id -u)" -ne 0 ]; then
  echo "vps-bootstrap.sh has to run as root." >&2
  exit 1
fi

# Questions from apt and dpkg (e.g. about changed configuration files) go to the terminal, also when this script is
# piped into bash.
apt-get -y update
apt-get -y upgrade < /dev/tty
apt-get -y install sudo git podman podman-compose aardvark-dns uidmap passt < /dev/tty

# podmanuser runs the containers rootless. Its subordinate IDs have to be exactly 100000-165535: the setup scripts
# derive the host UID of a container user from that (container UID n is host UID 99999 + n). useradd may assign a
# range on its own; podmanuser is created first, so that such a range starts at 100000 too.
useradd --create-home --user-group --shell /bin/bash podmanuser
grep -q '^podmanuser:' /etc/subuid || usermod --add-subuids 100000-165535 podmanuser
grep -q '^podmanuser:' /etc/subgid || usermod --add-subgids 100000-165535 podmanuser
for file in /etc/subuid /etc/subgid; do
  if [ "$(grep '^podmanuser:' "$file")" != "podmanuser:100000:65536" ]; then
    echo "podmanuser's subordinate IDs in $file are not exactly 100000-165535:" >&2
    grep '^podmanuser:' "$file" >&2
    exit 1
  fi
done

# Lets podmanuser's systemd user manager, and with it the containers, run without a login session. podmanuser has no
# SSH access: from dcw, use sudo -iu podmanuser, and sudo systemctl -M podmanuser@ --user … for its services.
loginctl enable-linger podmanuser

# dcw administers the server: sudo with a password, SSH with root's keys.
useradd --create-home --shell /bin/bash dcw
read -r -s -p "Enter password for dcw: " dcw_password < /dev/tty
echo
echo "dcw:$dcw_password" | chpasswd
usermod -aG sudo dcw
install -d -m 700 -o dcw -g dcw /home/dcw/.ssh
install -m 600 -o dcw -g dcw /root/.ssh/authorized_keys /home/dcw/.ssh/authorized_keys

# The clone's folder under /opt is the repository name from the URL, case included; the setup scripts expect it exactly
# as the repository is named (e.g. https://github.com/Gremlinq/Gremlinq.Backend -> /opt/Gremlinq.Backend).
read -r -p "Repository URL to clone: " repo_url < /dev/tty
repo_name=$(basename "$repo_url" .git)
git clone --recurse-submodules "$repo_url" "/opt/$repo_name" < /dev/tty

cd "/opt/$repo_name"
if [ -f deploy/setup.sh ]; then
  /bin/bash deploy/setup.sh
else
  /bin/bash ./setup.sh
fi
