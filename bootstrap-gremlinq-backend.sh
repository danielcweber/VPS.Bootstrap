#!/bin/sh

set -e

apt-get -y update
apt-get -y upgrade
apt-get -y install git

git clone --recurse-submodules -b hetzner https://github.com/Gremlinq/Gremlinq.Backend /opt/gremlinq.backend < /dev/tty

read -s -p "NuGetFeed KeePass Secret Suffix: " nuGetFeedKeePassSecretSuffix < /dev/tty
echo
read -s -p "PaymentProcessor KeePass Secret Suffix: " paymentProcessorKeePassSecretSuffix < /dev/tty
echo

/opt/gremlinq.backend/setup.sh "$nuGetFeedKeePassSecretSuffix" "$paymentProcessorKeePassSecretSuffix"
