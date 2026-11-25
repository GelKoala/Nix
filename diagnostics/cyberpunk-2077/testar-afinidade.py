#!/usr/bin/env python3
"""Compara máscaras de CPU temporárias no processo já aberto do Cyberpunk."""

import argparse
import os
import signal
import socket
import sys
import time
from contextlib import contextmanager, nullcontext
from pathlib import Path
from types import SimpleNamespace

import coletar


def live_threads(process):
    threads = {}
    for task in (process / "task").glob("[0-9]*"):
        state = coletar.process_stat(task)
        if state is None:
            continue
        tid = int(task.name)
        try:
            threads[tid] = (state[3], os.sched_getaffinity(tid))
        except ProcessLookupError:
            pass
    return threads


@contextmanager
def affinity(process, p_cores, mode):
    pid = int(process.name)
    before = live_threads(process)
    if pid not in before:
        raise ValueError("O jogo fechou antes de aplicar a máscara.")
    original = before[pid][1]
    confined = original & p_cores
    if not confined or confined == original:
        raise ValueError("A thread principal precisa ter P-cores e E-cores disponíveis na referência.")
    if any(mask != original for _, mask in before.values()):
        raise ValueError("As threads já têm máscaras diferentes. Revise a referência antes do teste.")
    changed = {}
    targets = [pid] if mode == "principal" else sorted(before, key=lambda tid: tid != pid)
    try:
        for tid in targets:
            try:
                os.sched_setaffinity(tid, confined)
            except ProcessLookupError:
                continue
            changed[tid] = before[tid][0]
        if pid not in changed or os.sched_getaffinity(pid) != confined:
            raise ValueError("O kernel não aplicou a máscara de P-cores solicitada.")
        live = live_threads(process)
        restricted = sum(mask == confined for _, mask in live.values())
        print(f"Máscara aplicada: {sorted(confined)}, {restricted}/{len(live)} threads.",
              flush=True)
        yield
    finally:
        for tid, (birth, mask) in live_threads(process).items():
            # Threads novas podem herdar a máscara temporária de quem as criou.
            inherited = tid not in before and mask == confined
            if changed.get(tid) != birth and not inherited:
                continue
            try:
                os.sched_setaffinity(tid, original)
            except ProcessLookupError:
                pass
        remaining = live_threads(process)
        if any(mask == confined and (tid not in before or changed.get(tid) == birth)
               for tid, (birth, mask) in remaining.items()):
            raise ValueError("Uma thread ainda está com a máscara temporária após a restauração.")
        print("Afinidade original restaurada.", flush=True)


def has_control():
    return f"@{coletar.CONTROL}" in coletar.read(coletar.PROC / "net/unix").split()


def await_control(seconds):
    until = time.monotonic() + seconds
    while not has_control() and time.monotonic() < until:
        time.sleep(0.5)
    return has_control()


@contextmanager
def temporary_config(process):
    # Usa o arquivo específico do jogo, com criação exclusiva e sem editar as preferências do usuário.
    env = dict(field.split("=", 1) for field in coletar.read(process / "environ").split("\0")
               if "=" in field)
    if "MANGOHUD_CONFIG" in env or "MANGOHUD_CONFIGFILE" in env:
        raise ValueError("O processo já tem uma configuração MangoHud explícita.")
    config_home = Path(env.get("XDG_CONFIG_HOME") or Path(env["HOME"]) / ".config")
    folder = config_home / "MangoHud"
    source = folder / "MangoHud.conf"
    path = folder / "wine-Cyberpunk2077.conf"
    coletar.FRAMES.mkdir(parents=True, exist_ok=True)
    config = source.read_text() + (
        f"\nlog_interval=0\nlog_duration=0\noutput_folder={coletar.FRAMES}\n"
        f"control={coletar.CONTROL}\npermit_upload=0\n"
    )
    stream = path.open("x")
    try:
        with stream:
            identity = os.fstat(stream.fileno())
            stream.write(config)
        print("Configuração temporária pronta. Pressione Shift direito + F4 uma vez dentro do jogo.",
              flush=True)
        yield
    finally:
        try:
            current = path.stat(follow_symlinks=False)
            if (current.st_dev, current.st_ino) == (identity.st_dev, identity.st_ino):
                path.unlink()
        except FileNotFoundError:
            pass
        print("Arquivo temporário removido. Shift direito + F4 recarrega o HUD original.", flush=True)


def interrupted(signum, frame):
    raise KeyboardInterrupt


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--duracao", type=int, default=30)
    parser.add_argument("--esperar-hud", type=int, default=0,
                        help="cria configuração temporária e aguarda recarga pelo jogo")
    args = parser.parse_args()
    if args.duracao < 10 or args.esperar_hud < 0:
        parser.error("Use pelo menos dez segundos de captura e espera não negativa.")
    signal.signal(signal.SIGTERM, interrupted)
    signal.signal(signal.SIGHUP, interrupted)
    process = coletar.game_process(None)
    paths = {int(p.name[3:]): p for p in coletar.CPU.glob("cpu[0-9]*")}
    p_cores = {cpu for cpu, kind in coletar.labels(paths).items() if kind == "P"}
    configure = args.esperar_hud and not has_control()
    with temporary_config(process) if configure else nullcontext():
        use_hud = await_control(args.esperar_hud)
        print("Medindo frametimes." if use_hud else "Medindo apenas CPU e GPU.", flush=True)
        scenarios = (
            ("A1-TODOS", None), ("B-PRINCIPAL-P", "principal"),
            ("A2-TODOS", None), ("C-JOGO-P", "todos"), ("A3-TODOS", None),
        )
        for name, mode in scenarios:
            with affinity(process, p_cores, mode) if mode else nullcontext():
                print(f"Agora: {name}. Mantenha a mesma câmera.", flush=True)
                coletar.capture(SimpleNamespace(
                    pid=int(process.name), gpu=None, cenario=f"AFINIDADE-{name}",
                    duracao=args.duracao, espera=4, intervalo=1, sem_mangohud=not use_hud,
                    nota="Teste de afinidade ao vivo no mesmo processo e local de jogo.",
                ))


if __name__ == "__main__":
    try:
        main()
    except (ValueError, OSError) as error:
        sys.exit(str(error))
    except KeyboardInterrupt:
        sys.exit("Teste interrompido.")
