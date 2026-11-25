#!/usr/bin/env python3
"""Captura sincronizada de Cyberpunk 2077 e MangoHud no mesmo host."""

import argparse
import csv
import json
import os
import re
import shlex
import shutil
import socket
import subprocess
import time
from contextlib import ExitStack
from datetime import datetime
from pathlib import Path

ROOT = Path(__file__).resolve().parent
LOGS = ROOT / "logs"
FRAMES = LOGS / "mangohud"
CONTROL = "revachol-cyberpunk-1091500"
PROC = Path("/proc")
CPU = Path("/sys/devices/system/cpu")
PMU = Path("/sys/bus/event_source/devices")
RAPL = Path("/sys/class/powercap/intel-rapl:0")
TICKS = os.sysconf("SC_CLK_TCK")
GAME = "cyberpunk2077.exe"
ENV_PREFIXES = ("PROTON_", "VKD3D_", "RADV_", "MESA_", "DXVK_", "WINE",
                "GAMESCOPE_", "MANGOHUD", "VK_", "FSR", "AMD_DEBUG", "STEAM_COMPAT_")
ENV_KEYS = {"SteamAppId", "SteamGameId", "LD_PRELOAD", "DRI_PRIME", "ENABLE_GAMESCOPE_WSI"}


def read(path):
    try:
        return path.read_text(errors="replace").strip()
    except OSError:
        return ""


def number(path, divisor=1):
    value = read(path)
    return int(value) / divisor if value.isdigit() else None


def labels(directories):
    result = dict.fromkeys(directories, "?")
    for kind, pmu in (("P", "cpu_core"), ("E", "cpu_atom")):
        for segment in read(PMU / pmu / "cpus").split(","):
            if segment:
                ends = [int(n) for n in segment.split("-")]
                result.update(dict.fromkeys(range(ends[0], ends[-1] + 1), kind))
    if "P" not in result.values() or "E" not in result.values():
        # Este i5 tem SMT nos P-cores. Sem ambos os tipos visíveis, preserve a incerteza.
        fallback = {cpu: read(path / "topology/thread_siblings_list")
                    for cpu, path in directories.items()}
        if any(re.search(r"[,-]", value) for value in fallback.values()):
            for cpu, value in fallback.items():
                if value:
                    result[cpu] = "P" if re.search(r"[,-]", value) else "E"
    return result


def game_process(pid):
    candidates = [PROC / str(pid)] if pid else PROC.glob("[0-9]*")
    found = []
    for path in candidates:
        command = read(path / "cmdline").split("\0", 1)[0].replace("\\", "/")
        if command.rsplit("/", 1)[-1].casefold() == GAME:
            found.append(path)
    if len(found) != 1:
        raise ValueError("Abra o Cyberpunk na Steam e rode no terminal da sessão. "
                         "Se houver mais de um processo, passe --pid.")
    return found[0]


def process_stat(path):
    line = read(path / "stat")
    if not line:
        return None
    end = line.rfind(")")
    fields = line[end + 2:].split()
    return (line[line.index("(") + 1:end], int(fields[11]) + int(fields[12]),
            int(fields[36]), int(fields[19]), int(fields[7]), int(fields[9]))


def load(previous, ticks, wall):
    return 100 * (ticks - previous) / wall if previous is not None and wall > 0 else None


def cpu_samples(stamp, paths, kinds, previous):
    rows = []
    current = {}
    for line in read(PROC / "stat").splitlines():
        if not re.match(r"^cpu\d+\s", line):
            continue
        label, *fields = line.split()
        cpu = int(label[3:])
        if cpu not in paths:
            continue
        user, nice, system, idle, iowait, irq, softirq, steal = map(int, fields[:8])
        busy = user + nice + system + irq + softirq + steal
        total = busy + idle + iowait
        current[cpu] = busy, total
        old_busy, old_total = previous.get(cpu, (None, total))
        path = paths[cpu]
        rows.append((stamp, cpu, kinds[cpu], load(old_busy, busy, total - old_total),
                     number(path / "cpufreq/cpuinfo_avg_freq", 1000),
                     number(path / "cpufreq/scaling_cur_freq", 1000),
                     number(path / "thermal_throttle/core_throttle_count")))
    return rows, current


def thread_samples(stamp, process, kinds, previous, interval):
    rows = []
    current = {}
    for task in (process / "task").glob("[0-9]*"):
        stats = process_stat(task)
        if stats is None:
            continue
        name, ticks, cpu, start, minor, major = stats
        tid = int(task.name)
        key = (tid, start)
        current[key] = (ticks, cpu)
        old_ticks, old_cpu = previous.get(key, (None, cpu))
        kind = kinds.get(cpu, "?")
        old_kind = kinds.get(old_cpu, "?")
        switched = int(kind != old_kind) if old_ticks is not None and "?" not in (kind, old_kind) else None
        sched = (read(task / "schedstat").split() + [""] * 3)[:3]
        migrations = re.search(r"^se\.nr_migrations\s*:\s*(\d+)", read(task / "sched"), re.M)
        affinity = next((line.split(":", 1)[1].strip() for line in read(task / "status").splitlines()
                         if line.startswith("Cpus_allowed_list:")), "")
        rows.append((stamp, tid, start, name, cpu, kind, load(old_ticks, ticks, interval * TICKS),
                     switched, *sched, migrations[1] if migrations else None,
                     minor, major, affinity))
    return rows, current


def drm_samples(stamp, process, previous, interval):
    rows = []
    current = {}
    for fd in (process / "fdinfo").glob("[0-9]*"):
        fields = {key: value.strip() for key, _, value in
                  (line.partition(":") for line in read(fd).splitlines())}
        if fields.get("drm-driver") != "amdgpu" or "drm-client-id" not in fields:
            continue
        client = (fields.get("drm-pdev", ""), fields["drm-client-id"])
        if client in current:
            continue
        current[client] = fields
        for field, value in fields.items():
            parts = value.split()
            if not parts or not parts[0].isdigit():
                continue
            if field.startswith("drm-engine-") and parts[1:] == ["ns"]:
                counter = int(parts[0])
                old = previous.get(client, {}).get(field)
                old_counter = int(old.split()[0]) if old else None
                usage = load(old_counter, counter, interval * 1e9) if (
                    old_counter is None or counter >= old_counter) else None
                rows.append((stamp, *client, field, counter, "ns", usage))
            elif field.startswith(("drm-memory-", "drm-resident-")):
                rows.append((stamp, *client, field, parts[0], " ".join(parts[1:]), None))
    return rows, current


def sensors(device):
    paths = {
        "gpu_busy_pct": (device / "gpu_busy_percent", 1),
        "gpu_vram_mib": (device / "mem_info_vram_used", 2**20),
        "gpu_gtt_mib": (device / "mem_info_gtt_used", 2**20),
        "pl1_w": (RAPL / "constraint_0_power_limit_uw", 1e6),
        "pl2_w": (RAPL / "constraint_1_power_limit_uw", 1e6),
        "cpu_package_throttle_count": (CPU / "cpu0/thermal_throttle/package_throttle_count", 1),
    }
    for hw in device.glob("hwmon/hwmon*"):
        for metric, name, divisor in (
            ("gpu_core_mhz", "freq1_input", 1e6), ("gpu_mem_mhz", "freq2_input", 1e6),
            ("gpu_edge_c", "temp1_input", 1000), ("gpu_junction_c", "temp2_input", 1000),
            ("gpu_memory_c", "temp3_input", 1000), ("gpu_power_w", "power1_average", 1e6),
        ):
            paths[metric] = hw / name, divisor
    for hw in Path("/sys/class/hwmon").glob("hwmon*"):
        if read(hw / "name") == "coretemp":
            for label in hw.glob("temp*_label"):
                name = read(label).lower().replace(" ", "_").replace("id_", "")
                paths[f"cpu_{name}_c"] = label.with_name(label.name.replace("_label", "_input")), 1000
    return paths


def proc_values(path, names):
    values = {}
    for line in read(path).splitlines():
        parts = line.replace(":", " ", 1).split()
        if len(parts) >= 2 and parts[0] in names:
            values[parts[0]] = int(parts[1])
    return [values.get(name) for name in names]


def snapshot(process, paths, old_energy, interval):
    energy = number(RAPL / "energy_uj")
    power = None
    if energy is not None and old_energy is not None and interval > 0:
        delta = energy - old_energy
        if delta < 0:
            delta += number(RAPL / "max_energy_range_uj") or 0
        if delta >= 0:
            power = delta / interval / 1e6
    pressure = []
    for kind in ("cpu", "memory", "io"):
        found = re.search(r"^some .*?total=(\d+)", read(PROC / "pressure" / kind), re.M)
        pressure.append(int(found[1]) if found else None)
    return ([number(path, divisor) for path, divisor in paths.values()] + [power] +
            proc_values(PROC / "meminfo", ["MemAvailable", "SwapFree"]) +
            proc_values(PROC / "vmstat", ["pswpin", "pswpout", "pgmajfault"]) +
            proc_values(process / "status", ["VmRSS", "VmSwap", "Threads"]) +
            pressure), energy


def command(*args):
    if not shutil.which(args[0]):
        return f"{args[0]} indisponível no PATH"
    try:
        result = subprocess.run(args, text=True, stdout=subprocess.PIPE, stderr=subprocess.STDOUT,
                                timeout=5, check=False)
    except subprocess.TimeoutExpired:
        return f"{args[0]} excedeu 5 segundos"
    return result.stdout.strip()


def runtime(process, device):
    maps = set()
    for line in read(process / "maps").splitlines():
        path = line.split(maxsplit=5)[-1]
        if re.search(r"d3d12|libvulkan_radeon|MangoHud|amd_fidelityfx|amdxcffx64|wine64|ntdll|"
                     r"winewayland|winex11|libgamemode", path, re.I):
            maps.add(path)
    env = {}
    for entry in read(process / "environ").split("\0"):
        key, _, value = entry.partition("=")
        if key.startswith(ENV_PREFIXES) or key in ENV_KEYS:
            env[key] = value
    ancestors = []
    parent = process
    while parent and parent != PROC / "0":
        name = read(parent / "comm")
        if not name:
            break
        ancestors.append([parent.name, name])
        pid = proc_values(parent / "status", ["PPid"])[0]
        parent = PROC / str(pid) if pid is not None else None
    return {"pid": int(process.name), "environment": env, "mapped_files": sorted(maps),
            "ancestry": ancestors, "power_profile": command("powerprofilesctl", "get"),
            "gamemode": command("gamemoded", "-s"), "gpu": device.name,
            "vram_total_mib": number(device / "mem_info_vram_total", 2**20)}


def prepare():
    FRAMES.mkdir(parents=True, exist_ok=True)
    config = f"read_cfg,output_folder={FRAMES},log_interval=0,control={CONTROL},permit_upload=0"
    print(f"MANGOHUD_CONFIG={shlex.quote(config)} PROTON_FSR4_UPGRADE=1 "
          "PROTON_FSR4_INDICATOR=0 mangohud %command%")


def capture(args):
    process = game_process(args.pid)
    start_info = process_stat(process)
    if start_info is None:
        raise ValueError("O jogo fechou antes da captura.")
    directories = {int(path.name[3:]): path for path in CPU.glob("cpu[0-9]*")}
    kinds = labels(directories)
    devices = {p.resolve().name: p.resolve() for p in Path("/sys/class/drm").glob("card[0-9]*/device")
               if (p / "driver").resolve().name == "amdgpu"}
    if args.gpu:
        device = devices.get(args.gpu)
    else:
        device = next(iter(devices.values())) if len(devices) == 1 else None
    if device is None:
        raise ValueError(f"Selecione a GPU AMD com --gpu PCI. Dispositivos: {', '.join(devices)}")
    paths = sensors(device)
    if not args.sem_mangohud and not FRAMES.is_dir():
        raise ValueError("Execute primeiro 'coletar.py preparar' para configurar o MangoHud.")
    folder = LOGS / f"{args.cenario}-{datetime.now():%Y%m%d-%H%M%S-%f}"
    folder.mkdir(parents=True)
    metadata = runtime(process, device)
    metadata.update(cenario=args.cenario, cpu_types=kinds, sampling_s=args.intervalo,
                    seconds=args.duracao, note=args.nota, status="incompleta",
                    frame_log_mode="por_quadro" if not args.sem_mangohud else "sem_captura")
    meta = folder / "execucao.json"
    columns = {
        "sistema": ("t_s", *paths, "cpu_package_w", "mem_available_kib", "swap_free_kib",
                    "swap_pages_in", "swap_pages_out", "system_major_faults", "game_rss_kib",
                    "game_swap_kib", "game_threads", "cpu_psi_some_us", "mem_psi_some_us",
                    "io_psi_some_us"),
        "cpu": ("t_s", "cpu", "tipo", "cpu_pct", "freq_avg_mhz", "freq_scaling_mhz", "thermal_count"),
        "threads": ("t_s", "tid", "start_ticks", "nome", "cpu", "tipo", "cpu_pct",
                    "mudanca_tipo_observada", "runtime_ns", "runqueue_ns", "slices",
                    "migrations_total", "minor_faults", "major_faults", "affinity"),
        "drm": ("t_s", "pci", "client_id", "metric", "value", "unit", "engine_pct"),
    }
    try:
        with ExitStack() as stack:
            control = None
            if not args.sem_mangohud:
                control = stack.enter_context(socket.socket(socket.AF_UNIX))
                control.settimeout(3)
                try:
                    control.connect("\0" + CONTROL)
                except OSError as error:
                    raise ValueError("Socket MangoHud inacessível. Confira as opções temporárias "
                                     "da Steam e reinicie o jogo.") from error
                metadata["mangohud_control"] = control.recv(4096).decode(errors="replace")
            writers = {}
            for name, fields in columns.items():
                file = stack.enter_context((folder / f"{name}.csv").open("w", newline=""))
                writers[name] = csv.writer(file)
                writers[name].writerow(fields)
            print(f"Captura em {folder}. Volte ao jogo em {args.espera:g} s.", flush=True)
            time.sleep(args.espera)
            old_files = set(FRAMES.glob("*.csv"))
            metadata["start_local"] = datetime.now().astimezone().isoformat()
            start = time.monotonic()
            if control:
                control.sendall(b":logging=1;")
            previous_ticks, previous_threads, previous_drm = {}, {}, {}
            previous_energy = None
            last = start
            iteration = 0
            try:
                while True:
                    now = time.monotonic()
                    state = process_stat(process)
                    if state is None or state[3] != start_info[3]:
                        raise ValueError("O processo do jogo encerrou durante a captura.")
                    stamp = round(now - start, 6)
                    interval = now - last
                    last = now
                    rows, previous_ticks = cpu_samples(stamp, directories, kinds, previous_ticks)
                    writers["cpu"].writerows(rows)
                    rows, previous_threads = thread_samples(stamp, process, kinds, previous_threads, interval)
                    writers["threads"].writerows(rows)
                    rows, previous_drm = drm_samples(stamp, process, previous_drm, interval)
                    writers["drm"].writerows(rows)
                    values, previous_energy = snapshot(process, paths, previous_energy, interval)
                    writers["sistema"].writerow([stamp, *values])
                    if now >= start + args.duracao:
                        break
                    iteration += 1
                    deadline = min(start + iteration * args.intervalo, start + args.duracao)
                    time.sleep(max(0, deadline - time.monotonic()))
            finally:
                if control:
                    try:
                        control.sendall(b":logging=0;")
                        reply = b""
                        while b"LoggingFinished" not in reply:
                            chunk = control.recv(4096)
                            if not chunk:
                                break
                            reply += chunk
                        metadata["mangohud_stop_ack"] = b"LoggingFinished" in reply
                    except OSError as error:
                        metadata["mangohud_stop_error"] = str(error)
                    frame_logs = [p for p in set(FRAMES.glob("*.csv")) - old_files
                                  if p.name.casefold().startswith("cyberpunk2077")
                                  and not p.stem.endswith("_summary")]
                    if len(frame_logs) == 1:
                        shutil.copyfile(frame_logs[0], folder / "quadros.csv")
                        metadata["mangohud_file"] = frame_logs[0].name
                    else:
                        metadata["mangohud_new_files"] = sorted(p.name for p in frame_logs)
            if control and not (folder / "quadros.csv").is_file():
                raise ValueError("Nenhum CSV de quadros inequivocamente associado a esta execução.")
            metadata["status"] = "completa"
    finally:
        meta.write_text(json.dumps(metadata, indent=2, ensure_ascii=False) + "\n")
    print(f"Captura completa em {folder}")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    commands = parser.add_subparsers(dest="command", required=True)
    commands.add_parser("preparar", help="imprime as opções temporárias de inicialização da Steam")
    collect = commands.add_parser("capturar", help="mede uma execução no jogo aberto")
    collect.add_argument("cenario", help="identificador como A1, B1, C1 ou D-GE1")
    collect.add_argument("--duracao", type=float, default=60)
    collect.add_argument("--espera", type=float, default=15)
    collect.add_argument("--intervalo", type=float, default=1)
    collect.add_argument("--nota", default="")
    collect.add_argument("--pid", type=int)
    collect.add_argument("--gpu", help="endereço PCI, se houver mais de uma GPU AMD")
    collect.add_argument("--sem-mangohud", action="store_true", help="só telemetria, sem métricas de FPS")
    args = parser.parse_args()
    if args.command == "preparar":
        prepare()
        return
    if not re.fullmatch(r"[A-Za-z0-9_-]+", args.cenario):
        parser.error("O cenário aceita letras, números, hífen e sublinhado.")
    if not (0 < args.intervalo <= args.duracao < float("inf") and 0 <= args.espera < float("inf")):
        parser.error("Use duração e intervalo finitos e positivos e espera finita não negativa.")
    try:
        capture(args)
    except (ValueError, OSError) as error:
        parser.exit(1, f"{error}\n")


if __name__ == "__main__":
    main()
