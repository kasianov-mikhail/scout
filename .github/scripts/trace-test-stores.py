import datetime
import json
import os
from pathlib import Path
import signal
import subprocess
import sys
import threading
import time

device, output = sys.argv[1:]
out = Path(output)
data = Path.home() / "Library/Developer/CoreSimulator/Devices" / device / "data"
root = data / "Library/Application Support/ScoutTests"
done = out / "done"

def now():
    return datetime.datetime.now(datetime.timezone.utc).isoformat()

def collect(label, args, handler, refresh=None):
    with (out / (label + ".log")).open("a", buffering=1) as log, (out / (label + "-errors.log")).open("a", buffering=1) as errors:
        while not done.exists():
            proc = subprocess.Popen(["sudo", "-n", *args], stdout=subprocess.PIPE, stderr=errors, text=True, errors="replace", start_new_session=True)
            def stop(child=proc):
                subprocess.run(["sudo", "kill", "-TERM", "--", str(-child.pid)], capture_output=True)
            timer = threading.Timer(refresh or 3600, stop)
            timer.start()
            for line in proc.stdout:
                if done.exists():
                    break
                msg = handler(line)
                if msg:
                    print(msg, file=log)
            timer.cancel()
            stop()
            try:
                proc.wait(timeout=2)
            except subprocess.TimeoutExpired:
                pass
            if label == "endpoint" and not done.exists():
                break

def kernel(line):
    if any(key in line for key in ["ScoutTests", "ScoutModel.sqlite", "Seed.sqlite", "ScoutTracePulse"]):
        return line.rstrip()

def endpoint(line):
    if not any(key in line for key in ["ScoutTests", "ScoutTracePulse", "ScoutModel.sqlite", "Seed.sqlite", "Application Support"]):
        return
    record = json.loads(line)
    event = record.get("event", {})
    paths = []
    def visit(o):
        if isinstance(o, dict):
            for k, v in o.items():
                if k == "path" and isinstance(v, str):
                    paths.append(v)
                else:
                    visit(v)
    visit(event)
    if not any(("ScoutTests" in p or "ScoutTracePulse" in p or (device in p and p.endswith("/Application Support"))) for p in paths):
        return
    proc = record.get("process", {})
    return json.dumps([record.get("time"), list(event), paths, proc.get("executable", {}).get("path"), proc.get("audit_token", {}).get("pid")])

for args in [("endpoint", ["eslogger", "unlink", "rename"], endpoint, None),
             ("kernel", ["fs_usage", "-w", "-f", "filesys", "-t", "20"], kernel, 26)]:
    threading.Thread(target=collect, args=args, daemon=True).start()

last = ()
next_pulse = 0
with (out / "directories.log").open("w", buffering=1) as log:
    while not done.exists():
        try:
            entries = list(root.iterdir())
            value = (root.stat().st_ino, len(entries))
        except FileNotFoundError:
            value = (None, 0)
        if value != last:
            print(now(), *value, file=log)
            last = value
        if data.is_dir() and time.monotonic() > next_pulse:
            pulse = data / "ScoutTracePulse"
            pulse.touch()
            pulse.unlink()
            next_pulse = time.monotonic() + 5
        time.sleep(0.1)
