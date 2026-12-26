"""Ejecuta la matriz de desarrollo únicamente desde una LAN autorizada."""
import argparse
from datetime import datetime, timezone
from getpass import getpass
import json
import os
from pathlib import Path
import sys
import time
import warnings

from campaign import app_matches, emit, load_plan, qualify, wait_for
from catalog import MATRIX, REQUIREMENT, TASK
from ecp import Ecp, local_port, local_target
from installer import install
from provenance import NativeError, ROOT, identify
from telemetry import Console


def main():
    cli = argparse.ArgumentParser(description=__doc__)
    cli.add_argument("mode", choices=("verify", "check", "run", "monitor"))
    cli.add_argument("--archive", required=True, type=Path)
    cli.add_argument("--version", default="2.0.52")
    cli.add_argument("--seconds", type=int, default=300)
    cli.add_argument("--git-root", default=ROOT, type=Path)
    cli.add_argument("--plan", type=Path)
    cli.add_argument("--case", action="append", choices=sorted(MATRIX))
    cli.add_argument("--out", type=Path)
    cli.add_argument("--console-only", action="store_true",
                     help="En monitor, escucha BrightScript sin consultar ECP")
    cli.add_argument("--observe-slot", action="store_true",
                     help="En monitor, consulta si ECP lista el slot dev, sin interactuar")
    cli.add_argument("--install", action="store_true",
                     help="Solicita confirmación local y contraseña antes del único POST")
    cli.add_argument("--allow-replace", action="store_true")
    cli.add_argument("--attest-installed", action="store_true",
                     help="El operador confirma que instaló exactamente el ZIP verificado")
    cli.add_argument("--interactive", action="store_true",
                     help="Pregunta por punto inicial y observaciones sin guardar texto libre")
    args = cli.parse_args()
    if args.console_only and (args.mode != "monitor" or args.observe_slot):
        cli.error("--console-only requiere monitor y excluye --observe-slot")
    if args.observe_slot and args.mode != "monitor":
        cli.error("--observe-slot requiere monitor")
    if args.install and (args.mode != "run" or not args.allow_replace or args.attest_installed):
        cli.error("--install requiere run y --allow-replace; no combine con --attest-installed")
    if args.allow_replace and not args.install:
        cli.error("--allow-replace sólo aplica con --install")
    if args.mode in {"run", "monitor"} and args.out is None:
        cli.error("run y monitor requieren --out con un directorio nuevo")
    if not 1 <= args.seconds <= 3600:
        cli.error("--seconds debe estar entre 1 y 3600")
    if args.mode == "run" and not (args.install or args.attest_installed):
        cli.error("run requiere --attest-installed o --install --allow-replace")
    if args.out is not None and args.out.exists():
        cli.error("el directorio de salida ya existe")
    report = {
        "schema": "xpr_roku_native_v1", "mode": args.mode,
        "utc": datetime.now(timezone.utc).strftime("%Y-%m-%dT%H:%M:%SZ"),
        "requirement": REQUIREMENT, "task": TASK, "physical_acceptance": "not_adjudicated",
        "services": {}, "setup_reason": None, "install": "not_requested",
        "installed_identity": "not_established", "setup_console": [], "cases": [],
    }
    try:
        artifact, raw = identify(args.archive, args.version, args.git_root)
        report["artifact"] = artifact
        if args.mode == "verify":
            print(json.dumps(artifact, indent=2))
            return 0
        plan = load_plan(args.plan) if args.plan else {}
        host = local_target(os.environ.get("XPR_ROKU_IP", ""))
        ecp = None if args.console_only else Ecp(host)
        if not args.console_only:
            report["services"] = {"ecp_8060": local_port(host, 8060),
                                  "installer_80": local_port(host, 80)}
            # El mismo 8085 admite una sola conexión: no abrir una sonda
            # previa cuando va a iniciar el lector de consola.
            if args.mode == "check":
                report["services"]["console_8085"] = local_port(host, 8085)
        if args.mode == "monitor":
            from monitor import capture_disposition, follow
            with Console(host) as console:
                report["monitor"] = follow(ecp, console, args.version, args.seconds,
                                           observe_slot=args.observe_slot)
                report["services"]["console_connected"] = console.connected.is_set()
                report["services"]["console_disconnected"] = console.lost
                report["services"]["console_8085"] = report["services"]["console_connected"]
                report["services"]["console_connect_issue"] = console.connect_issue
            reason, code = capture_disposition(report["monitor"], report["services"])
            report["monitor"]["capture_reason"] = reason
            report["monitor"]["capture_status"] = "observed" if code == 0 else "REVIEW"
            if code == 2:
                report["setup_reason"] = reason
            emit(args.out, report)
            if code:
                print(f"Monitor sin evidencia suficiente: {reason}", file=sys.stderr)
            return code
        if not report["services"]["ecp_8060"]:
            raise NativeError("ecp_port_unavailable")
        report["services"]["ecp_query"] = True
        try:
            report["foreground"] = ecp.active()
        except NativeError:
            report["services"]["ecp_query"] = False
            raise
        if args.mode == "check":
            print(json.dumps(report, indent=2))
            return 0
        cases = list(dict.fromkeys(args.case or list(MATRIX)))
        with Console(host) as console:
            startup_start = time.monotonic()
            if args.install:
                if not sys.stdin.isatty():
                    raise NativeError("installer_requires_local_terminal")
                occupied = ecp.has_development_slot()
                text = "El slot dev está ocupado" if occupied else "El slot dev parece vacío"
                if input(f"{text}. Autoriza instalar o reemplazar este ZIP escribiendo INSTALAR: ").strip() != "INSTALAR":
                    raise NativeError("install_not_confirmed")
                waiting_start = time.monotonic()
                wait_for(lambda: local_port(host, 80), bool, timeout=12)
                with warnings.catch_warnings():
                    warnings.simplefilter("error")
                    try:
                        password = getpass("Contraseña local de desarrollo Roku (no visible): ")
                    except (Warning, EOFError):
                        raise NativeError("password_prompt_unavailable") from None
                try:
                    result = install(host, raw, password, replace=True)
                finally:
                    del password
                report["install"] = result
                report["setup_console"] = console.since(waiting_start)
                if result != "installed":
                    raise NativeError("installer_" + result)
                report["installed_identity"] = "verified_zip_sent_installer_confirmed_version_pending"
            else:
                report["installed_identity"] = "operator_attested_version_pending"
            now = ecp.active()
            # La instalación puede haber abierto la app ya. No se repite el POST de instalación.
            if not (args.install and app_matches(now, args.version)):
                ecp.launch()
            wait_for(ecp.active, lambda active: app_matches(active, args.version))
            report["installed_identity"] = ("installer_confirmed_and_ecp_version" if args.install
                                            else "operator_attested_and_ecp_version")
            for case in cases:
                report["cases"].append(qualify(case, plan.get(case), ecp, console, args.version,
                                               interactive=args.interactive))
            report["setup_console"] = console.since(startup_start)
            report["services"]["console_connected"] = console.connected.is_set()
            report["services"]["console_disconnected"] = console.lost
            report["services"]["console_8085"] = report["services"]["console_connected"]
            report["services"]["console_connect_issue"] = console.connect_issue
    except NativeError as exc:
        report["setup_reason"] = str(exc)
    except (KeyboardInterrupt, EOFError):
        report["setup_reason"] = "operator_stopped"
    if args.mode == "run" and report["setup_reason"] is not None:
        done = {row["case"] for row in report["cases"]}
        for case in dict.fromkeys(args.case or MATRIX):
            if case not in done:
                report["cases"].append({"case": case, "requirement": REQUIREMENT, "task": TASK,
                                        "status": "NOT_RUN", "reason": "setup_not_completed",
                                        "observed": {}, "console": [], "human": {}})
    if args.out:
        try:
            emit(args.out, report)
        except OSError:
            print("No se pudo escribir el expediente en un directorio nuevo.", file=sys.stderr)
            return 2
    else:
        print(json.dumps(report, indent=2, ensure_ascii=False))
    if report["setup_reason"] is not None:
        return 2
    if any(row["status"] == "FAIL" for row in report["cases"]):
        return 1
    if any(row["status"] in {"REVIEW", "NOT_RUN"} for row in report["cases"]):
        return 3
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
