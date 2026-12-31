#!/bin/bash
set -euo pipefail
cd /opt/ewb
export DEBIAN_FRONTEND=noninteractive
apt-get update -qq
apt-get install -y python3-venv curl zstd
python3 -m venv .venv
.venv/bin/python -m pip install -q -r requirements.txt
if ! command -v ollama >/dev/null; then
    curl -fsSL https://ollama.com/install.sh -o /opt/ewb/install-ollama.sh
    sh /opt/ewb/install-ollama.sh
fi
systemctl enable --now ollama.service
curl -fsS --retry 15 --retry-connrefused --retry-delay 2 http://127.0.0.1:11434/api/tags >/dev/null
ollama pull llama3.2:1b
# Keep the Mac development server on port 8000.
sed 's/--port 8000/--port 8001/' new.service > /etc/systemd/system/new.service
systemd-analyze verify /etc/systemd/system/new.service
systemctl daemon-reload
systemctl enable new.service
systemctl restart new.service
base=http://127.0.0.1:8001
ready() {
    for i in {1..30}; do
        if curl -fs "$base/students" >/dev/null; then return 0; fi
        sleep 1
    done
    journalctl -u new.service -n 30 --no-pager
    return 1
}
ready
.venv/bin/python - <<'PY'
import httpx
with httpx.Client(base_url="http://127.0.0.1:8001", timeout=100, trust_env=False) as client:
    q = "How many student records are there?"
    r = client.post("/ai/ask", json={"query": q})
    r.raise_for_status()
    answer = r.json()["answer"]
    saved = client.get("/ai/history").json()[0]
    assert saved["answer"] == answer and saved["question"] == q
    print("AI history verified. Answer:", answer)
PY
pid() { systemctl show new.service -p MainPID --value; }
old=$(pid)
test "$old" -gt 0
# Simulate a failure only in this dedicated test VM.
systemctl kill --kill-whom=main --signal=SIGKILL new.service
sleep 3
ready
new=$(pid)
test "$new" -gt 0 && test "$old" != "$new" || exit 1
systemctl is-enabled new.service
systemctl is-active new.service
systemctl status new.service --no-pager
journalctl -u new.service -n 20 --no-pager
echo "PASS: new.service restarted ($old -> $new), API reachable in Linux."
