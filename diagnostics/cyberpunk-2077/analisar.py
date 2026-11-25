#!/usr/bin/env python3
"""Calcula FPS e frametimes, reúne telemetria e gera gráficos com gnuplot."""

import argparse
import csv
import json
import math
import shutil
import statistics
import subprocess
from collections import defaultdict
from pathlib import Path

ROOT = Path(__file__).resolve().parent
LOGS = ROOT / "logs"
PLOTS = ROOT / "graficos"

SYSTEM_METRICS = {
    "gpu_busy_pct": "GPU ocupada (%)",
    "gpu_core_mhz": "Clock da GPU (MHz)",
    "gpu_power_w": "Potência da GPU (W)",
    "gpu_edge_c": "Temperatura da GPU (°C)",
    "gpu_junction_c": "Temperatura de junção da GPU (°C)",
    "gpu_vram_mib": "VRAM global (MiB)",
    "gpu_gtt_mib": "GTT global (MiB)",
    "cpu_package_w": "Potência do pacote da CPU (W)",
    "cpu_package_0_c": "Temperatura do pacote da CPU (°C)",
    "mem_available_kib": "Memória disponível (KiB)",
}


def csv_rows(path):
    if not path.is_file():
        return []
    with path.open(newline="", encoding="utf-8-sig", errors="replace") as file:
        return list(csv.DictReader(file))


def value(value):
    if value:
        result = float(value)
        return result if math.isfinite(result) else None
    return None


def frames(path, trim):
    # Antes da tabela de quadros, o MangoHud escreve informações do sistema.
    with path.open(newline="", encoding="utf-8-sig", errors="replace") as file:
        for line in file:
            if {"fps", "frametime", "elapsed"} <= set(line.strip().lower().split(",")):
                columns = line.strip().lower().split(",")
                break
        else:
            raise ValueError(f"Cabeçalho do MangoHud ausente em {path}.")
        result = []
        for row in csv.DictReader(file, fieldnames=columns):
            dt, elapsed = value(row["frametime"]), value(row["elapsed"])
            if dt is not None and dt > 0 and elapsed is not None:
                result.append((elapsed / 1e9, dt))
    if len(result) < 2 or any(b[0] <= a[0] for a, b in zip(result, result[1:])):
        raise ValueError(f"Timestamps ausentes ou fora de ordem em {path}.")
    return [(t, ms) for t, ms in result if result[0][0] + trim <= t <= result[-1][0] - trim]


def native_frames(path):
    elapsed = 0.0
    result = []
    with path.open(newline="", encoding="utf-8-sig") as file:
        for index, row in enumerate(csv.DictReader(file, skipinitialspace=True)):
            ms = value(row["Frame time (ms)"])
            if int(row["Frame index"]) != index or ms is None or ms <= 0:
                raise ValueError(f"Quadro inválido na linha {index + 2} de {path}.")
            elapsed += ms
            result.append((elapsed / 1000, ms))
    return result


def percentile(ordered, percentile):
    return ordered[max(0, math.ceil(len(ordered) * percentile) - 1)]


def frame_statistics(points):
    times = sorted(ms for _, ms in points)
    if not times:
        return {}
    # Com frames consecutivos, a soma dos frametimes deve acompanhar o relógio.
    span = (points[-1][0] - points[0][0]) * 1000
    coverage = sum(ms for _, ms in points[1:]) / span if span else 0
    if not 0.95 <= coverage <= 1.05:
        raise ValueError("Os tempos de quadro não cobrem o intervalo observado. Confira log_interval=0.")
    count = len(times)

    def low(fraction):
        return 1000 / statistics.mean(times[-math.ceil(count * fraction):])

    return {
        "quadros": count,
        "fps_medio": 1000 / statistics.mean(times),
        "fps_1pct_low": low(0.01) if count >= 100 else None,
        "fps_0_1pct_low": low(0.001) if count >= 1000 else None,
        "frametime_medio_ms": statistics.mean(times),
        "p50_ms": percentile(times, 0.50),
        "p95_ms": percentile(times, 0.95),
        "p99_ms": percentile(times, 0.99) if count >= 100 else None,
        "p999_ms": percentile(times, 0.999) if count >= 1000 else None,
        "pior_ms": times[-1],
        "quadros_acima_33_3ms": len([n for n in times if n > 1000 / 30]),
    }


def series(rows, key, title, series_type="lines"):
    points = [(float(row["t_s"]), value(row.get(key))) for row in rows]
    return (title, series_type, points)


def average(points):
    values = [v for _, v in points if v is not None]
    return statistics.mean(values) if values else None


def counter_delta(rows, field):
    values = [row[field] for row in rows if row.get(field)]
    values = [int(text.split(".", 1)[0]) for text in values]
    return values[-1] - values[0] if len(values) >= 2 else None


def thread_report(rows):
    threads = defaultdict(list)
    for row in rows:
        threads[(row["tid"], row["start_ticks"])].append(row)
    summaries = []
    for (tid, birth), samples in threads.items():
        cpu = series(samples, "cpu_pct", "CPU")
        summaries.append({
            "tid": tid, "start_ticks": birth, "nome": samples[-1]["nome"],
            "cpu_pct_media": average(cpu[2]),
            "amostras_p": sum(row["tipo"] == "P" for row in samples),
            "amostras_e": sum(row["tipo"] == "E" for row in samples),
            "trocas_tipo_observadas": sum(int(row["mudanca_tipo_observada"] or 0) for row in samples),
            "migracoes_total_delta": counter_delta(samples, "migrations_total"),
            "runqueue_ns_delta": counter_delta(samples, "runqueue_ns"),
            "major_faults_delta": counter_delta(samples, "major_faults"),
        })
    return sorted(summaries, key=lambda row: row["cpu_pct_media"] or 0, reverse=True)


def write_csv(path, rows):
    if rows:
        with path.open("w", newline="", encoding="utf-8") as file:
            writer = csv.DictWriter(file, fieldnames=list(rows[0]))
            writer.writeheader()
            writer.writerows(rows)


def graph(gnuplot, output, title, panels):
    panels = [[curve for curve in panel if any(v is not None for _, v in curve[2])]
              for panel in panels]
    panels = [panel for panel in panels if panel]
    if not gnuplot or not panels:
        return
    quote = lambda s: json.dumps(str(s), ensure_ascii=False)
    script = []
    commands = [
        f"set terminal svg size 1060,{len(panels) * 260 + 60} dynamic font 'sans,11'",
        f"set output {quote(output)}",
        f"set multiplot layout {len(panels)},1 title {quote(title)}",
        "set grid", "set xlabel 'Tempo (s)'", "set key outside top center",
        "set datafile missing 'NaN'",
    ]
    for panel_index, panel in enumerate(panels):
        curves = []
        for curve_index, (name, style, points) in enumerate(panel):
            label = f"$data_{panel_index}_{curve_index}"
            script.append(f"{label} << EOD")
            script.extend(f"{t} {v if v is not None else 'NaN'}" for t, v in points)
            script.append("EOD")
            curves.append(f"{label} using 1:2 with {style} title {quote(name)}")
        commands.append("plot " + ", ".join(curves))
    commands.append("unset multiplot")
    subprocess.run([gnuplot], input="\n".join(script + commands) + "\n", text=True, check=True)


def analyze(folder, gnuplot, trim):
    meta = json.loads((folder / "execucao.json").read_text())
    if meta.get("status") != "completa":
        return None
    frame_file = folder / "quadros.csv"
    native = meta.get("frame_log_mode") == "benchmark_nativo"
    if native:
        points = native_frames(folder / "frames.csv")
    else:
        points = frames(frame_file, trim) if frame_file.is_file() else []
    system = csv_rows(folder / "sistema.csv")
    cpu = csv_rows(folder / "cpu.csv")
    threads = csv_rows(folder / "threads.csv")
    drm = csv_rows(folder / "drm.csv")
    window = meta.get("telemetry_window_s")
    if points and not native:
        window = [points[0][0], points[-1][0]]
    if window:
        lo, hi = window
        system, cpu, threads, drm = ([row for row in rows if lo <= float(row["t_s"]) <= hi]
                                      for rows in (system, cpu, threads, drm))
    report = thread_report(threads)
    write_csv(folder / "threads-resumo.csv", report)
    summary = {"cenario": meta["cenario"], "execucao": folder.name, "nota": meta.get("note", "")}
    summary.update(frame_statistics(points))
    curves = {key: series(system, key, title) for key, title in SYSTEM_METRICS.items()}
    summary.update({key + "_media": average(curve[2]) for key, curve in curves.items()})
    clocks_by_time = defaultdict(list)
    for row in cpu:
        freq = value(row["freq_avg_mhz"])
        if row["tipo"] == "P" and (value(row["cpu_pct"]) or 0) > 0 and freq:
            clocks_by_time[float(row["t_s"])].append(freq)
    p_clocks = ("Média dos P-cores em atividade (MHz)", "lines",
                [(t, statistics.mean(freqs)) for t, freqs in clocks_by_time.items()])
    summary["p_core_freq_avg_mhz"] = average(p_clocks[2])
    for counter in ("cpu_package_throttle_count", "mem_psi_some_us", "cpu_psi_some_us",
                    "swap_pages_in", "swap_pages_out"):
        summary[counter + "_delta"] = counter_delta(system, counter)
    top = []
    for thread in report[:4]:
        samples = [row for row in threads if (row["tid"], row["start_ticks"]) ==
                   (thread["tid"], thread["start_ticks"])]
        top.append(series(samples, "cpu_pct", f"{thread['nome']} ({thread['tid']})"))
    engines = defaultdict(list)
    for row in drm:
        if row["metric"].startswith("drm-engine-"):
            engines[row["metric"], row["client_id"]].append(row)
    engine_curves = [series(rows, "engine_pct", f"{key} ({client})")
                     for (key, client), rows in sorted(engines.items()) if key in
                     ("drm-engine-gfx", "drm-engine-compute")]
    panels = [[("Frametime (ms)", "lines", points)], [curves["gpu_busy_pct"], *engine_curves],
              [curves["gpu_core_mhz"], p_clocks], top,
              [curves["gpu_edge_c"], curves["gpu_junction_c"], curves["cpu_package_0_c"]],
              [curves["gpu_power_w"], curves["cpu_package_w"]],
              [curves["gpu_vram_mib"], curves["gpu_gtt_mib"]]]
    graph(gnuplot, PLOTS / f"{folder.name}.svg", folder.name, panels)
    return summary


def native_comparison(folders, gnuplot):
    curves = []
    for folder in folders:
        meta = json.loads((folder / "execucao.json").read_text())
        if meta.get("frame_log_mode") != "benchmark_nativo" or meta.get("status") != "completa":
            continue
        bins = defaultdict(list)
        for elapsed, ms in native_frames(folder / "frames.csv"):
            bins[int(elapsed)].append(ms)
        last_bin = max(bins)
        points = [(sec + 0.5, 1000 / statistics.mean(samples))
                  for sec, samples in bins.items() if sec < last_bin]
        curves.append((meta.get("legenda", meta["cenario"]), "lines", points))
    if len(curves) > 1:
        graph(gnuplot, PLOTS / "comparacao-benchmark-interno.svg",
              "2560×1080 | FPS em janelas de um segundo", [curves])


def street_comparison(gnuplot):
    rows = csv_rows(LOGS / "rua-mangohud.csv")
    if not rows:
        return
    fps = {(row["graficos"], row["densidade"]): int(row["fps"]) for row in rows}
    output = json.dumps(str(PLOTS / "comparacao-rua.svg"), ensure_ascii=False)
    script = [
        "$fps << EOD",
        *[f"{preset} {fps[preset, 'Alta']} {fps[preset, 'Baixa']}" for preset in ("Baixo", "Ultra")],
        "EOD",
        "set terminal svg size 680,390 dynamic font 'sans,12'",
        f"set output {output}",
        "set title 'Cyberpunk 2077 | mesma rua a 2560×1080'",
        "set ylabel 'FPS indicados no MangoHud'",
        "set yrange [0:115]",
        "set grid ytics",
        "set key outside top center horizontal",
        "set style data histograms",
        "set style histogram clustered gap 2",
        "set style fill solid 1 noborder",
        "plot $fps using 2:xtic(1) title 'Densidade alta' lc rgb '#7552a8', "
        "$fps using 3 title 'Densidade baixa' lc rgb '#0c807b', "
        "75 with lines dt 2 lc rgb '#555555' title '75 Hz'",
    ]
    subprocess.run([gnuplot], input="\n".join(script) + "\n", text=True, check=True)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("execucoes", type=Path, nargs="*")
    parser.add_argument("--trim", type=float, default=2, help="segundos descartados em cada borda")
    parser.add_argument("--gnuplot", default=shutil.which("gnuplot"))
    args = parser.parse_args()
    if not 0 <= args.trim < float("inf"):
        parser.error("--trim deve ser finito e não negativo.")
    folders = args.execucoes or sorted(path.parent for path in LOGS.glob("*/execucao.json"))
    PLOTS.mkdir(exist_ok=True)
    examples = []
    for folder in folders:
        try:
            result = analyze(folder, args.gnuplot, args.trim)
        except (ValueError, OSError, subprocess.CalledProcessError) as error:
            print(f"{folder.name}: {error}")
            continue
        if result:
            examples.append(result)
    if not examples:
        parser.exit(1, "Nenhuma execução completa e válida encontrada.\n")
    columns = list(dict.fromkeys(key for row in examples for key in row))
    write_csv(LOGS / "resumo.csv", [{key: row.get(key) for key in columns} for row in examples])
    if args.gnuplot:
        included = {row["execucao"] for row in examples}
        native_comparison([folder for folder in folders if folder.name in included], args.gnuplot)
        street_comparison(args.gnuplot)
    for row in examples:
        fps = row.get("fps_medio")
        print(f"{row['execucao']}: {fps:.2f} FPS médios" if fps else row["execucao"] + ": telemetria")
    if not args.gnuplot:
        print("Passe --gnuplot /caminho/gnuplot para gerar os gráficos.")


if __name__ == "__main__":
    main()
