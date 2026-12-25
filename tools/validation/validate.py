#!/usr/bin/env python3
"""Godot local validation. Run once at a time against this workspace."""

import argparse
import os
from pathlib import Path
import re
import subprocess
import tempfile

ROOT = Path(__file__).resolve().parents[2]
DEFAULT_GODOT = "/home/otavio/Downloads/Apps/Godot_v4.7.2-stable_linux.x86_64"


def run(command, timeout=120):
    # Even the initial --auto-arena check writes a probe through main.gd.
    # Isolate every runtime check, including tests that instantiate Main,
    # while keeping editor/export template discovery on the normal profile.
    with tempfile.TemporaryDirectory(prefix="ruptura-validation-") as profile:
        environment = os.environ.copy()
        if "--script" in command or "--quit-after" in command:
            environment["XDG_DATA_HOME"] = profile
        result = subprocess.run(command, cwd=ROOT, env=environment, text=True,
                                stdout=subprocess.PIPE, stderr=subprocess.STDOUT,
                                check=False, timeout=timeout)
    print(result.stdout, end="", flush=True)
    if result.returncode or re.search(r"(?:SCRIPT ERROR:|ERROR:|Parse Error:)", result.stdout):
        raise SystemExit(result.returncode or 1)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("action", choices=("import", "check", "export-linux"))
    parser.add_argument("--output", type=Path, default=ROOT / "builds/linux/ruptura.x86_64")
    args = parser.parse_args()
    godot = os.environ.get("GODOT_BIN", DEFAULT_GODOT)
    try:
        version = subprocess.check_output([godot, "--version"], text=True, timeout=15).strip()
        if not version.startswith("4.7.2.stable."):
            raise SystemExit(f"Engine incorreta: {version}; esperado 4.7.2.stable.")
        if not (ROOT / "project.godot").is_file():
            raise SystemExit("project.godot ainda não foi integrado.")
        # Review PNGs and frame CSVs are local artifacts, never game resources.
        # In particular, Godot otherwise tries to import benchmark CSVs as translations.
        report_directory = ROOT / "reports"
        report_directory.mkdir(exist_ok=True)
        (report_directory / ".gdignore").touch(exist_ok=True)
        command = [godot, "--headless", "--path", str(ROOT)]
        if args.action in ("import", "check"):
            run(command + ["--editor", "--import"])
        if args.action == "check":
            run(command + ["--quit-after", "120", "--", "--auto-arena"])
            run(command + ["--script", "res://tests/player_smoke.gd"])
            run(command + ["--script", "res://tests/main_smoke.gd"])
            for test in ("weapons", "enemies", "props", "save", "player_combat", "navigation", "encounter", "mission_save", "sectors", "boss", "aim_assist", "mission_flow", "controller_aim", "difficulty", "corridor", "projectiles", "vitals", "animation"):
                run(command + ["--script", f"res://tests/{test}_smoke.gd"])
            run(command + ["--script", "res://tools/validation/check_run_flow.gd"])
        elif args.action == "export-linux":
            # The engine reports absent/mismatched templates; never download implicitly.
            args.output.parent.mkdir(parents=True, exist_ok=True)
            run(command + ["--export-release", "Linux", str(args.output.resolve())], timeout=180)
            args.output.chmod(args.output.stat().st_mode | 0o111)
    except (OSError, subprocess.SubprocessError) as error:
        raise SystemExit(str(error)) from error


if __name__ == "__main__":
    main()
