#!/usr/bin/env python3
# SPDX-License-Identifier: GPL-2.0-or-later
"""Run the upstream standalone host harnesses without compiling desktop Kodi."""
import argparse
import ast
import json
import os
from pathlib import Path
import signal
import subprocess
import sys
import time

ROOT = Path(__file__).resolve().parents[2]
# This harness intentionally requires the original supplied movie and subtitle,
# not generated substitute frames. Keep it visible rather than claiming a pass.
EXTERNAL_FIXTURES = {
    "test-subtitle-real-video.py": "Original 9 MKV and matching SRT are not in the repository.",
}


def registered_options(path):
    """Discover literal argparse options without executing the test or its imports."""
    flags = set()
    for node in ast.walk(ast.parse(path.read_text(encoding="utf-8"), filename=str(path))):
        if not (isinstance(node, ast.Call) and isinstance(node.func, ast.Attribute)
                and node.func.attr == "add_argument"):
            continue
        flags.update(arg.value for arg in node.args
                     if isinstance(arg, ast.Constant) and isinstance(arg.value, str)
                     and arg.value.startswith("--"))
    return flags


def command(path, output):
    options = registered_options(path)
    args = [sys.executable, str(path)]
    if "--negative-controls" in options:
        args.append("--negative-controls")
    for option, variable in (
        ("--ass-include", "ASS_INCLUDE"),
        ("--ass-library", "ASS_LIBRARY"),
        ("--ffmpeg-include", "FFMPEG_INCLUDE"),
        ("--fmt-include", "CE_FMT_INCLUDE"),
        ("--ffmpeg-source", "P3I_FFMPEG_SOURCE"),
        ("--kernel-root", "P3I_KERNEL_ROOT"),
        ("--libbluray-include", "P3I_BLURAY_INCLUDE"),
        ("--schema-builder", "JSON_SCHEMA_BUILDER"),
    ):
        if option in options and os.environ.get(variable):
            args.extend([option, os.environ[variable]])
    if "--kernel-source" in options and os.environ.get("P3I_KERNEL_ROOT"):
        kernel = Path(os.environ["P3I_KERNEL_ROOT"])
        if path.name == "test-active-area-l5-override.py":
            kernel /= "drivers/amlogic/media/enhancement/amdolby_vision/amdolby_vision.c"
        args.extend(["--kernel-source", str(kernel)])
    if "--dependency-include" in options and os.environ.get("CE_FMT_INCLUDE"):
        args.extend(["--dependency-include", os.environ["CE_FMT_INCLUDE"],
                     "--dependency-include", "/usr/include"])
    # Keep the generated fixtures outside the repository and isolated per test.
    if path.name in {"test-active-area-l5-override.py", "test-aml-texture-upload-priority.py",
                     "test-texture-upload-cancellation.py"}:
        args.extend(["--output", str(output / (path.stem + "-details"))])
    return args


def run_test(path, output):
    log = output / (path.stem + ".log")
    args = command(path, output)
    started = time.monotonic()
    with log.open("w", encoding="utf-8") as stream:
        stream.write("Command: " + repr(args) + "\n")
        stream.flush()
        proc = subprocess.Popen(args, cwd=ROOT, stdout=stream, stderr=subprocess.STDOUT,
                                start_new_session=True)
        try:
            code = proc.wait(timeout=600)
            status = "passed" if code == 0 else "failed"
        except subprocess.TimeoutExpired:
            os.killpg(proc.pid, signal.SIGKILL)
            proc.wait()
            code, status = None, "timeout"
    if status != "passed":
        print(log.read_text(encoding="utf-8", errors="replace")[-10000:], flush=True)
    return {"test": path.name, "status": status, "returncode": code,
            "seconds": round(time.monotonic() - started, 2),
            "negative_controls": "--negative-controls" in args, "log": log.name}


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--shard", type=int, required=True)
    parser.add_argument("--shards", type=int, required=True)
    parser.add_argument("--output", type=Path, required=True)
    args = parser.parse_args()
    if not 0 <= args.shard < args.shards:
        parser.error("Invalid shard index")
    args.output.mkdir(parents=True, exist_ok=True)
    tests = sorted((ROOT / "tools").glob("test-*.py"))
    if not tests:
        raise RuntimeError("No upstream test scripts discovered")
    selected = tests[args.shard::args.shards]
    results = []
    for path in selected:
        print("Running " + path.name, flush=True)
        if path.name in EXTERNAL_FIXTURES:
            result = {"test": path.name, "status": "external fixture required",
                      "reason": EXTERNAL_FIXTURES[path.name]}
        else:
            try:
                result = run_test(path, args.output)
            except Exception as exc:
                result = {"test": path.name, "status": "failed", "reason": repr(exc)}
        results.append(result)
        print(path.name + ": " + result["status"], flush=True)
        # Write after each script so even a cancelled run has partial results.
        (args.output / "results.json").write_text(json.dumps(results, indent=2) + "\n")
    counts = {status: sum(r["status"] == status for r in results)
              for status in ("passed", "failed", "timeout", "external fixture required")}
    summary = ["## P3i regression shard " + str(args.shard), "",
               "Discovered " + str(len(tests)) + " scripts; assigned " + str(len(selected)) + ".",
               "", "| Status | Count |", "| --- | ---: |"]
    summary.extend("| " + status + " | " + str(count) + " |" for status, count in counts.items())
    summary += ["", "| Script | Result | Negative controls |", "| --- | --- | --- |"]
    for r in results:
        summary.append("| " + r["test"] + " | " + r["status"] +
                       (": " + r["reason"].replace("|", "/").replace("\n", " ") if "reason" in r else "") +
                       " | " + ("yes" if r.get("negative_controls") else "—") + " |")
    report = "\n".join(summary) + "\n"
    (args.output / "summary.md").write_text(report)
    if os.environ.get("GITHUB_STEP_SUMMARY"):
        with open(os.environ["GITHUB_STEP_SUMMARY"], "a", encoding="utf-8") as stream:
            stream.write(report)
    return int(counts["failed"] > 0 or counts["timeout"] > 0)


if __name__ == "__main__":
    sys.exit(main())
