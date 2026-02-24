#!/bin/sh

set -e

apt-get -y update
apt-get -y upgrade
apt-get -y install git

# Basic podman
apt-get -y install podman podman-compose aardvark-dns uidmap passt

#sudoer dcw anlegen
useradd --create-home --shell /bin/bash dcw
read -sp "Enter password for dcw: " dcw_password < /dev/tty
echo ""
echo "dcw:$dcw_password" | chpasswd
usermod -aG sudo dcw
mkdir --parents /home/dcw/.ssh
cp /root/.ssh/authorized_keys /home/dcw/.ssh/
chown -R dcw:dcw /home/dcw/.ssh
chmod 700 /home/dcw/.ssh
chmod 600 /home/dcw/.ssh/authorized_keys

# User podmanuser einrichten,
useradd --create-home --uid 1000 --user-group --shell /bin/bash podmanuser
usermod --add-subuids 100000-165535 --add-subgids 100000-165535 podmanuser
mkdir --parents /home/podmanuser/.ssh
cp /root/.ssh/authorized_keys /home/podmanuser/.ssh/authorized_keys
chmod o=r /home/podmanuser/.ssh/authorized_keys

# podmanuser erlauben, auch ohne Anmeldung Anwendungen auszuführen
loginctl enable-linger podmanuser

read -p "Repository URL to clone: " repo_url < /dev/tty
repo_name=$(basename "$repo_url" .git)

git clone --recurse-submodules "$repo_url" "/opt/$repo_name" < /dev/tty

cd "/opt/$repo_name"
/bin/bash ./setup.sh
