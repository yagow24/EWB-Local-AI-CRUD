# EWB Student Assistant · Local AI CRUD API

Manage a student directory with FastAPI and SQLite, then ask a local Llama model questions about the records. For example, add a student, update their year and ask who is now in year 3. The API saves each successful question and answer in SQLite. No paid API key is required.

**EWB Python with AI internship project** · Python 3.11+ · FastAPI · SQLite · Ollama · systemd

## Quick start on macOS or Linux

Use fictional records and keep the server on localhost. This demo has no login. The database is created automatically on first use.

```bash
git clone https://github.com/yagow24/EWB-Local-AI-CRUD.git
cd EWB-Local-AI-CRUD
python3 -m venv .venv
source .venv/bin/activate
python -m pip install -r requirements.txt
python -m unittest -v
python -m uvicorn main:app --reload
```

Open [Swagger UI](http://127.0.0.1:8000/docs). CRUD works without Ollama. For AI requests, follow the local AI setup below.

## API reference

| Method | Route | Purpose |
| --- | --- | --- |
| POST | `/students` | Create a record and return its ID |
| GET | `/students` | List records in ID order |
| GET | `/students/{student_id}` | Read one record |
| PUT | `/students/{student_id}` | Replace name, department and year |
| DELETE | `/students/{student_id}` | Remove one record |
| POST | `/ai/ask` or `/bot` | Ask Llama about the current directory |
| GET | `/ai/history` | Read the latest 50 saved exchanges |

## Try it in Swagger UI

Select **Try it out**, enter the request and choose **Execute**.

1. POST /students with {"name":"Kavi","department":"CS AI","year":2}
2. GET /students and GET /students/{student_id} using the returned id.
3. PUT /students/{student_id} with all three fields and year changed to 3.
4. POST /ai/ask with {"query":"Which students are in year 3?"}
5. DELETE /students/{student_id} and repeat GET for that id. Expect 404.

SQLite saves students.db in the working directory. Tests use a separate temporary database and mock Ollama.

## Local AI

Install and open Ollama from https://ollama.com/download then run ollama pull llama3.2:1b in another terminal. If the local server is stopped, run ollama serve. Override OLLAMA_MODEL before starting FastAPI to use another installed Llama model. The bot sends up to 40 records to local Ollama for read-only answers. Verify answers against GET /students. Long records may exceed model context. CRUD works independently.

## Linux with systemd

Install Python with venv support and set up Ollama on the Linux host. From the repository root on a fresh host run

    sudo mkdir -p /opt/ewb
    sudo cp main.py requirements.txt /opt/ewb/
    sudo python3 -m venv /opt/ewb/.venv
    sudo /opt/ewb/.venv/bin/python -m pip install -r /opt/ewb/requirements.txt
    sudo cp new.service /etc/systemd/system/
    sudo systemctl daemon-reload
    sudo systemctl enable --now new.service
    sudo systemctl status new.service
    sudo journalctl -u new.service -f

Press Ctrl+C to leave live logs. Check with curl http://127.0.0.1:8000/students on Linux. Service data lives in /var/lib/ewb/students.db.

## Q&A history

POST /ai/ask with {"query":"How many students are registered?"}. The original /bot route remains available. Both store successful questions and answers in SQLite. GET /ai/history returns the latest 50 entries, newest first. History persists after student deletion. Use fictional data only.

## Mac Phase 3 lab

Run bash phase3.command from this folder with Homebrew installed. This creates or updates a dedicated Lima VM named ewb-student-lab (2 CPUs, 4 GiB RAM, 24 GiB virtual disk). It installs Linux Ollama and pulls the model independently. No Mac student records are copied. The script uses port 8001 inside Ubuntu, saves a sample Q&A, then deliberately kills only the lab API process once to verify recovery. Look for PASS and the new PID. Re-running repeats the test.

    limactl shell --workdir / ewb-student-lab systemctl status new.service --no-pager
    limactl shell --workdir / ewb-student-lab sudo journalctl -u new.service -f
    limactl stop ewb-student-lab
    limactl start ewb-student-lab

The service starts at Linux boot. The VM must be running. Mac FastAPI stays separate on port 8000.

## Troubleshooting

- **404** means the student ID does not exist. Use the ID returned by POST.
- **422** means the input is invalid. Use a year from 1 to 6 and a nonempty question of up to 500 characters.
- **413** means the directory exceeds the 40-record chat limit. CRUD remains available.
- **503** means the local model did not return a usable answer. Check Ollama and run `ollama list`.

The four automated tests cover CRUD, input validation, AI responses and history. They use a temporary database and simulate Ollama. To check the real model, submit a question through Swagger and compare the result with the saved history.
