"""Genera el inventario de responsabilidades sin modificar fuentes ni despachos."""

import argparse
import csv
import json
from pathlib import Path



def portfolio(model):
    """Clasifica la próxima lectura o adjudicación, no autoriza nueva ejecución."""
    sheets = model["sheets"]
    rows = []
    direct_source = "doc/project-management/planning/backlog/direct-obligations.json"
    actions_root = "doc/project-management/registers/actions/"
    for record in sheets["Action Register"]["rows"]:
        ident, _, topic, state, owner, pbi, criterion, action, source = record
        if source == direct_source and ident.startswith("XPR-COORD-OBL-") and record[1] is not None:
            kind = "direct_obligation"
        elif source == f"{actions_root}{ident}.rst" and record[1] is None:
            kind = "historical_action"
        else:
            raise ValueError(f"Unrecognized action authority: {ident}")
        rows.append([kind, ident, topic, state, owner, pbi, None,
                     criterion, action, source])
    for task in sheets["Task Board"]["rows"]:
        ident, topic, pbi = task[:3]
        state = task[25] if len(task) > 25 else task[5]
        action = {
            "review": "Cotejar evidencia existente; decidir alcance y límite sin reactivar el despacho.",
            "refinement": "Verificar autoridad, entradas y DoR antes de cualquier nueva ejecución.",
            "in_progress": "Separar el criterio pendiente de la porción ya verificada; resolver dependencia.",
            "blocked": "Conservar impedimento; no impulsar tareas dependientes sin resolverlo.",
            "reviewed_residuals": task[19],
            "lab_work_verified": task[19],
            "documentary_qualification": task[19],
            "blocked_dependency": task[19],
            "qualification": task[19],
            "ready": "Ejecutar únicamente dentro del alcance y preparación adjudicados.",
            "accepted": "Conservar el alcance de aceptación y comprobar integración separada.",
        }.get(state, "Conservar estado y comprobar autoridad antes de actuar.")
        rows.append(["retained_task", ident, topic, state, task[3], pbi, task[16],
                     task[15], action, task[21]])
    return rows


def main():
    """Exporta un CSV verificable derivado del mismo corte del libro."""
    parser = argparse.ArgumentParser()
    parser.add_argument("model", type=Path)
    parser.add_argument("output", type=Path)
    args = parser.parse_args()
    rows = portfolio(json.loads(args.model.read_text(encoding="utf-8")))
    if len({r[1] for r in rows}) != len(rows):
        raise ValueError("Duplicate portfolio entry")
    with args.output.open("w", encoding="utf-8-sig", newline="") as stream:
        writer = csv.writer(stream)
        writer.writerow(["Record type", "Identity", "Topic", "State", "Coordinator", "PBI",
                         "Dependencies", "Expected result", "Next decision", "Source"])
        writer.writerows(rows)


if __name__ == "__main__":
    main()
