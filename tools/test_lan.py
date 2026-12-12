#!/usr/bin/env python3
"""Prueba la arena LAN real con dos procesos, sin tocar el progreso del jugador."""
import os
from pathlib import Path
import socket
import subprocess
import tempfile
import time

ROOT = Path(__file__).resolve().parent.parent


def run_pair(scenario):
    with tempfile.TemporaryDirectory(prefix="sinapsis-lan-") as folder:
        with socket.socket(socket.AF_INET, socket.SOCK_DGRAM) as reservation:
            reservation.bind(("127.0.0.1", 0))
            port = reservation.getsockname()[1]
        processes = []
        logs = []
        try:
            for role in ("host", "client"):
                if role == "client":
                    deadline = time.monotonic() + 15
                    while not Path(folder, "listening").exists():
                        if processes[0].poll() is not None or time.monotonic() > deadline:
                            raise RuntimeError("El anfitrión no llegó a escuchar")
                        time.sleep(0.05)
                env = dict(os.environ, XDG_CONFIG_HOME=f"{folder}/{role}/config", XDG_DATA_HOME=f"{folder}/{role}/data")
                log = open(Path(folder, f"{role}.log"), "w+")
                logs.append(log)
                processes.append(subprocess.Popen([
                    "godot", "--headless", "--max-fps", "60", "--path", str(ROOT / "game"),
                    "--script", "tests/lan_peer.gd", "--", role, str(port), scenario, folder,
                ], env=env, stdout=log, stderr=subprocess.STDOUT))
            for process in processes:
                process.wait(timeout=25)
            for process, log in zip(processes, logs):
                log.flush()
                log.seek(0)
                output = log.read()
                print(output, end="")
                assert process.returncode == 0 and "OK: LAN" in output and "SCRIPT ERROR" not in output, scenario
        finally:
            for process in processes:
                if process.poll() is None:
                    process.terminate()
                    try:
                        process.wait(timeout=3)
                    except subprocess.TimeoutExpired:
                        process.kill()
                        process.wait()
            for log in logs:
                log.close()


if __name__ == "__main__":
    for scenario in ("finish", "disconnect"):
        run_pair(scenario)
    print("OK: LAN integrada: dos participantes, órdenes inválidas, prórroga, premio único y abandono sin premio")
