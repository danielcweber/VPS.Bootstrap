#!/bin/sh

set -e

apt-get -y update
apt-get -y upgrade
apt-get -y install git

# Basic podman
apt-get -y install podman podman-compose aardvark-dns

# Für Rootless podman
apt-get -y install uidmap passt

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
