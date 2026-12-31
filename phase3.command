#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"
export PATH="/opt/homebrew/bin:$PATH"
trap 'echo "Setup stopped at line $LINENO. Check the error above before retrying."' ERR
command -v limactl >/dev/null || brew install lima
vm=ewb-student-lab
if limactl list --format '{{.Name}}' | grep -Fxq "$vm"; then
    limactl start -y "$vm"
else
    limactl start -y --name="$vm" --mount-none --cpus=2 --memory=4 --disk=24 template:ubuntu
fi
guest() { limactl shell --workdir / "$vm" "$@"; }
guest sudo mkdir -p /opt/ewb
COPYFILE_DISABLE=1 tar -cf - main.py requirements.txt new.service linux-setup.sh | guest sudo tar -xf - --no-same-owner -C /opt/ewb
guest sudo bash /opt/ewb/linux-setup.sh
