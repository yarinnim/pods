#! /usr/bin/bash

set -e

# The repo package installs the signing key that matches this Ubuntu release.
# Ubuntu 26.04 is signed with microsoft-2025.asc, not the older microsoft.asc.
# shellcheck disable=SC1091
source /etc/os-release
repo_deb=$(mktemp --suffix=.deb)
curl -fsSL -o "${repo_deb}" \
  "https://packages.microsoft.com/config/ubuntu/${VERSION_ID}/packages-microsoft-prod.deb"
sudo dpkg -i "${repo_deb}"
rm -f "${repo_deb}"

# Older runs of this script wrote a second copy of the same repository.
sudo rm -f /etc/apt/sources.list.d/mssql-release.list

sudo apt-get update
sudo ACCEPT_EULA=Y apt-get install -y mssql-tools18 unixodbc-dev

if ! grep -q '/opt/mssql-tools18/bin' ~/.bashrc; then
  echo 'export PATH="$PATH:/opt/mssql-tools18/bin"' >> ~/.bashrc
fi
export PATH="$PATH:/opt/mssql-tools18/bin"
