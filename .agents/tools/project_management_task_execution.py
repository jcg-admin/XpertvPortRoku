"""Concilia visibilidad efectiva sin adjudicar registros históricos."""

from collections import Counter, defaultdict
import re

import project_management_reconciliation as audit
from project_management_runtime_moves import (
    CATALOG_CONTEXT_RECEIPT, CATALOG_PLAYBACK_RECEIPT, DIRECT_PLAY_RECEIPT, LOCAL_CONTINUITY_RECEIPT,
    MENUS_RECOVERY_RECEIPT, PARALLEL_CONTINUITY_RECEIPT, PAUSE_CONTINUITY_RECEIPT,
    GRID_CODEC_TIMER_RECEIPT, VALUE_SPRINT_RECEIPT, NEXT_BOUNDARIES_RECEIPT, CURRENT_SCOPE_RECEIPT, BOUNDED_COMPLETION_RECEIPT, PARALLEL_C06_RECEIPT, PUBLICATION_CONTINUITY_RECEIPT, REFERENCE_CUSTODY_RECEIPT, INTEGRAL_BACKLOG_RECEIPT, SELECTION_BOUNDARIES_RECEIPT, MODULAR_PLAYBACK_RECEIPT, SEARCH_OVERLAY_RECEIPT, VOD_CAPABILITY_PRESENTATION_RECEIPT, ATTEMPTS_AND_MEDIA_PATH_RECEIPT, RESPONSIBILITY_SPLIT_RECEIPT, P0_PLAYBACK_PORTAL_RECEIPT, PLAYBACK_BOUNDARIES_RECEIPT, PLAYER_COMPOSITION_RECEIPT, PORTAL_ROUTING_RECEIPT, SEARCH_NATIVE_RECEIPT, SEMANTIC_WAVE_RECEIPT,
)

C06 = "XPR-TSK-ASIS-C06-01"
DISPOSITION = {
    "accepted": ("cerrada en su alcance", "ninguna nueva ejecución registrada"),
    "review": ("pendiente de revisión", "sin ejecución nueva verificada"),
    "reviewed_residuals": ("abierta con residuales", "sin ejecución nueva verificada"),
    "lab_work_verified": ("modelo verificado; pendiente residual", "laboratorio histórico verificado"),
    "documentary_qualification": ("documental; operación reservada", "sin ejecución reservada"),
    "in_progress": ("abierta; sin ejecución actual demostrada", "sin ejecución nueva verificada"),
    "blocked": ("espera dependencia o puerta", "sin ejecución nueva verificada"),
}
HEADERS = (
    "Effective disposition", "Work at cutoff", "Verified progress at cutoff",
    "Evidence Git revision", "Pending at cutoff", "Blocker at cutoff", "Next expected increment",
)


def apply(root, sheets, summary):
    """Amplía Task Board; conserva estado original, aceptación y propietarios."""
    if not (root / PORTAL_ROUTING_RECEIPT).is_file():
        return
    portal = audit.read(root, PORTAL_ROUTING_RECEIPT)
    catalog = (audit.read(root, CATALOG_PLAYBACK_RECEIPT)
               if (root / CATALOG_PLAYBACK_RECEIPT).is_file() else None)
    native = (audit.read(root, SEARCH_NATIVE_RECEIPT)
              if (root / SEARCH_NATIVE_RECEIPT).is_file() else None)
    direct_play = (audit.read(root, DIRECT_PLAY_RECEIPT)
                   if (root / DIRECT_PLAY_RECEIPT).is_file() else None)
    continuity = (audit.read(root, LOCAL_CONTINUITY_RECEIPT)
                  if (root / LOCAL_CONTINUITY_RECEIPT).is_file() else None)
    pause = (audit.read(root, PAUSE_CONTINUITY_RECEIPT)
             if (root / PAUSE_CONTINUITY_RECEIPT).is_file() else None)
    parallel = (audit.read(root, PARALLEL_CONTINUITY_RECEIPT)
                if (root / PARALLEL_CONTINUITY_RECEIPT).is_file() else None)
    recovery = (audit.read(root, MENUS_RECOVERY_RECEIPT)
                if (root / MENUS_RECOVERY_RECEIPT).is_file() else None)
    catalog_context = (audit.read(root, CATALOG_CONTEXT_RECEIPT)
                       if (root / CATALOG_CONTEXT_RECEIPT).is_file() else None)
    semantic = (audit.read(root, SEMANTIC_WAVE_RECEIPT)
                if (root / SEMANTIC_WAVE_RECEIPT).is_file() else None)
    player = (audit.read(root, PLAYER_COMPOSITION_RECEIPT)
              if (root / PLAYER_COMPOSITION_RECEIPT).is_file() else None)
    boundary = (audit.read(root, PLAYBACK_BOUNDARIES_RECEIPT)
                if (root / PLAYBACK_BOUNDARIES_RECEIPT).is_file() else None)
    p0 = (audit.read(root, P0_PLAYBACK_PORTAL_RECEIPT)
          if (root / P0_PLAYBACK_PORTAL_RECEIPT).is_file() else None)
    split = (audit.read(root, RESPONSIBILITY_SPLIT_RECEIPT)
             if (root / RESPONSIBILITY_SPLIT_RECEIPT).is_file() else None)
    route = (audit.read(root, ATTEMPTS_AND_MEDIA_PATH_RECEIPT)
             if (root / ATTEMPTS_AND_MEDIA_PATH_RECEIPT).is_file() else None)
    capability = (audit.read(root, VOD_CAPABILITY_PRESENTATION_RECEIPT)
                  if (root / VOD_CAPABILITY_PRESENTATION_RECEIPT).is_file() else None)
    search_overlay = (audit.read(root, SEARCH_OVERLAY_RECEIPT)
                      if (root / SEARCH_OVERLAY_RECEIPT).is_file() else None)
    modular_playback = (audit.read(root, MODULAR_PLAYBACK_RECEIPT)
                        if (root / MODULAR_PLAYBACK_RECEIPT).is_file() else None)
    selection_boundaries = (audit.read(root, SELECTION_BOUNDARIES_RECEIPT)
                            if (root / SELECTION_BOUNDARIES_RECEIPT).is_file() else None)
    integral_backlog = (audit.read(root, INTEGRAL_BACKLOG_RECEIPT)
                        if (root / INTEGRAL_BACKLOG_RECEIPT).is_file() else None)
    reference_custody = (audit.read(root, REFERENCE_CUSTODY_RECEIPT)
                         if (root / REFERENCE_CUSTODY_RECEIPT).is_file() else None)
    publication_continuity = (audit.read(root, PUBLICATION_CONTINUITY_RECEIPT)
                              if (root / PUBLICATION_CONTINUITY_RECEIPT).is_file() else None)
    parallel_c06 = (audit.read(root, PARALLEL_C06_RECEIPT)
                    if (root / PARALLEL_C06_RECEIPT).is_file() else None)
    bounded_completion = (audit.read(root, BOUNDED_COMPLETION_RECEIPT)
                          if (root / BOUNDED_COMPLETION_RECEIPT).is_file() else None)
    current_scope = (audit.read(root, CURRENT_SCOPE_RECEIPT)
                     if (root / CURRENT_SCOPE_RECEIPT).is_file() else None)
    next_boundaries = (audit.read(root, NEXT_BOUNDARIES_RECEIPT)
                       if (root / NEXT_BOUNDARIES_RECEIPT).is_file() else None)
    value_sprint = (audit.read(root, VALUE_SPRINT_RECEIPT)
                    if (root / VALUE_SPRINT_RECEIPT).is_file() else None)
    grid_codec_timer = (audit.read(root, GRID_CODEC_TIMER_RECEIPT)
                        if (root / GRID_CODEC_TIMER_RECEIPT).is_file() else None)
    board = sheets["Task Board"]
    indices = {header: i for i, header in enumerate(board["headers"])}
    execution = {row[0]: row for row in sheets["Execution Register"]["rows"]}
    history = audit.git(root, "log", "--format=%H", "HEAD").decode().splitlines()
    rank = {revision: i for i, revision in enumerate(history)}
    evidence = defaultdict(list)
    for row in sheets["Evidence Register"]["rows"]:
        if row[6] in rank and re.fullmatch(r"[0-9a-f]{40}", row[6]) and row[8] == "verified_bytes":
            evidence[row[0]].append(row)
    dispositions = Counter()
    for row in board["rows"]:
        def value(header):
            return row[indices[header]]

        ident = value("Task ID")
        state = value("Current operational state")
        disposition, active = DISPOSITION.get(state, ("abierta; estado sin inferir", "sin ejecución nueva verificada"))
        authority = value("Completion authority")
        commits = sorted(evidence[ident], key=lambda item: rank[item[6]])
        latest = commits[0] if commits else None
        revision = authority if authority in rank else latest[6] if latest else None
        if authority in rank:
            progress = "Decisión de alcance registrada; consultar aceptación y criterio de terminación."
        elif latest:
            progress = "Bytes verificados: " + str(latest[1]) + "; no equivale a veredicto."
        else:
            progress = "Sin avance individual verificable adicional en este corte."
        pending = value("Pending criteria or limits") or execution[ident][5] or value("Residual obligations")
        blocker = value("Verified impediment") or value("Reported blockers")
        if state == "blocked" and not blocker:
            blocker = value("Dependencies") or "Dependencia sin resolución registrada."
        following = value("Next action")
        if state == "accepted":
            following = "Ningún incremento para el alcance aceptado; conservar reservas de producto."
        if ident == C06:
            disposition = "ingeniería local verificada; cualificación pendiente"
            active = "Portal, caché/Favoritos y Ajustes: verificación local terminada en este corte."
            revision = portal["source_revision"]
            progress = (f"{len(portal['scopes'])} ciclos TDD vinculados; 12 dominios inventariados "
                        "sin habilitar por defecto los dos candidatos; 56 rutas Python.")
            pending = ("No se ha comprobado disponibilidad real de PortalCore o contenido. "
                       "Siguen pendientes el catálogo completo y la cualificación Roku.")
            blocker = ("Quality Gate para cualificación o nuevo artefacto físico; "
                       "no bloquea ingeniería local autorizada.")
            following = ("Controlar paginación/reintentos sin duplicados y estados separados del "
                         "reproductor; migrar el siguiente auxiliar preservando sus resultados.")
            if catalog:
                revision = catalog["source_revision"]
                active = "Catálogo, Video, Portal y prueba de autonomía: verificación local terminada."
                progress = (f"{len(catalog['scopes'])} ciclos TDD de navegación y propiedad; "
                            f"{catalog['remaining_python']} rutas Python restantes.")
                following = ("Validar menú y foco, y contrastar recuperación Live/VOD ante interrupciones "
                             "con casos locales, sin cualificación física.")
            if native:
                revision = native["source_revision"]
                active = "Búsqueda, episodios, reproducción y revisión Git verificadas localmente."
                progress = (f"{len(native['scopes'])} ciclos TDD del corte; 12 entradas PortalCore "
                            f"sin cambio de cualificación; {native['remaining_python']} rutas Python.")
                following = ("Continuar navegación y reproducción, revisar selección de pistas "
                             "y verificar Git nativo en Windows sólo con entorno disponible.")
            if direct_play:
                revision = direct_play["source_revision"]
                active = "DirectPlay y propiedad de solicitudes verificados localmente."
                progress = ("Separación MP4/TS/HLS, cambios de fuente y pistas; cuatro transportes "
                            f"AVC/AAC sintéticos corroborados en HTTP local; "
                            f"{direct_play['remaining_python']} rutas Python.")
                pending = ("faltan decodificación y continuidad en Roku físico, "
                           "contenido real autorizado y autonomía integral.")
                following = ("Contrastar una fuente compatible y una incompatible con sus pistas "
                             "declaradas; continuar TDD local sin liberar paquete.")
            if continuity:
                revision = continuity["source_revision"]
                active = "Borrado local, foco y transporte de Video verificados."
                progress = (f"{len(continuity['scopes'])} comportamientos verificados; "
                            f"inventario vigente: {summary['roku_legacy_python_paths']} rutas Python.")
            if pause:
                revision = pause["source_revision"]
                active = "Notificaciones tardías y ejecutores verificados en laboratorio."
                progress = (f"{len(pause['scopes'])} comportamientos verificados en el corte; "
                            f"inventario vigente: {summary['roku_legacy_python_paths']} rutas Python.")
            if parallel:
                revision = parallel["source_revision"]
                active = "Video, subtítulos, Ajustes y temporizador de Portal verificados en laboratorio."
                progress = (f"{len(parallel['scopes'])} comportamientos verificados en el corte; "
                            f"inventario vigente: {summary['roku_legacy_python_paths']} rutas Python.")
            if recovery:
                revision = recovery["source_revision"]
                active = "Plazo de buffering, aviso VOD y rearme del Portal verificados localmente."
                progress = (f"{summary['roku_local_continuity_tdd']} comportamientos locales "
                            f"conciliados en los cortes de continuidad; inventario vigente: "
                            f"{summary['roku_legacy_python_paths']} rutas Python.")
            if catalog_context:
                revision = catalog_context["source_revision"]
                active = "Seguimiento de catálogo, reproducción y traslado de ejecutores verificado localmente."
                progress = (f"{len(catalog_context['scopes'])} comportamientos del corte; "
                            f"inventario vigente: {summary['roku_legacy_python_paths']} rutas Python.")
            if semantic:
                revision = semantic["source_revision"]
                active = "Refactor semántico y catálogo VOD caracterizados en laboratorio."
                progress = (f"{len(semantic['scopes'])} correcciones TDD; "
                            f"{len(semantic['characterizations'])} refactors caracterizados; "
                            f"inventario vigente: {summary['roku_legacy_python_paths']} rutas Python.")
            if player:
                revision = player["source_revision"]
                active = "Reproducción, caché VOD, reloj y navegación verificados localmente."
                progress = (f"{len(player['scopes'])} correcciones con casos RED/GREEN, "
                            f"un aborto reproducido y corregido y "
                            f"{len(player['characterizations'])} refactors caracterizados; "
                            f"{summary['roku_legacy_python_paths']} rutas Python restantes.")
                following = ("Contrastar procedencia del códec por fuente y continuar "
                             "la separación de responsabilidades. Sin liberar paquete.")
            if boundary:
                revision = boundary["source_revision"]
                active = "Observador de audio, proxy interno y composición del reloj verificados localmente."
                progress = ("Formato desconocido no conserva datos anteriores; "
                            "seis controles equivalentes del proxy; "
                            f"{summary['roku_legacy_python_paths']} rutas Python restantes.")
            if p0:
                revision = p0["source_revision"]
                active = "Transporte Portal, DirectPlay VOD y presentación de temporadas verificados localmente."
                progress = ("Dos correcciones cronológicas y una extracción caracterizada; "
                            "conserva los 362 controles de regresión sin sumar casos dirigidos.")
            if split:
                revision = split["source_revision"]
                active = "Separaciones de Portal, audio, ficha VOD y Ajustes verificadas localmente."
                progress = (f"{len(split['characterizations'])} alcances caracterizados antes y después; "
                            "sin sumar aprobaciones físicas ni casos a la campaña de 362.")
            if route:
                revision = route["source_revision"]
                active = "Formato DirectPlay, presupuesto Portal y navegación verificados localmente."
                progress = (f"{len(route['scopes'])} correcciones RED/GREEN, "
                            f"{len(route['characterizations'])} extracciones equivalentes; "
                            "cualificación física pendiente.")
            if capability:
                revision = capability["source_revision"]
                active = "Fallback VOD, entrada Portal y presentación verificadas localmente."
                progress = (f"{len(capability['scopes'])} corrección RED/GREEN, "
                            f"{len(capability['characterizations'])} extracciones equivalentes; "
                            "cualificación física pendiente.")
            if search_overlay:
                revision = search_overlay["source_revision"]
                active = "Búsqueda, Vivo, controles de reproducción y Portal verificados localmente."
                progress = (f"{len(search_overlay['scopes'])} correcciones RED/GREEN y una extracción equivalente; "
                            "cualificación física pendiente.")
            if modular_playback:
                revision = modular_playback["source_revision"]
                active = "Recuperación y selección de fuentes con pruebas locales dirigidas."
                progress = (f"{len(modular_playback['scopes'])} correcciones RED/GREEN; "
                            "pruebas físicas todavía no ejecutadas.")
            if selection_boundaries:
                revision = selection_boundaries["source_revision"]
                active = "Selección, guía Vivo y recuperación verificadas en el entorno local."
                progress = ("Evidencia dirigida separada del transporte y de la prueba física; "
                            "sin aceptación nativa.")
            if integral_backlog:
                revision = integral_backlog["source_revision"]
                active = "Rangos HLS, política de audio TS y caché verificados localmente."
                progress = ("Backlog modular conciliado; sin aceptación nativa ni documental automática.")
            if reference_custody:
                revision = reference_custody["source_revision"]
                active = "Ventana HLS y propietario del diagnóstico verificados localmente."
                progress = ("Referencias recuperadas sin dependencia productiva; "
                            "cualificación física pendiente.")
            if publication_continuity:
                revision = publication_continuity["source_revision"]
                active = "Preferencia VOD y presentación de conectividad extraídas."
                progress = "Dos alcances equivalentes; cualificación física separada."
            if parallel_c06:
                revision = parallel_c06["source_revision"]
                active = "Transición Live/VOD, cancelación TS y modularización local."
                progress = "Dos regresiones TDD y tres caracterizaciones equivalentes; Roku físico pendiente."
            if bounded_completion:
                revision = bounded_completion["source_revision"]
                active = "Correcciones dirigidas de VOD, EOF y caché; navegación caracterizada."
                progress = "Criterios locales verificados; no se cierran los incrementos padre."
            if current_scope:
                revision = current_scope["source_revision"]
                active = "Correcciones locales de VOD, TS, subtítulos y catálogo; extracción en Ajustes."
                progress = "Cinco ciclos TDD, una caracterización equivalente y fMP4 sintético; sin Roku físico."
            if next_boundaries:
                revision = next_boundaries["source_revision"]
                active = "Controles de HLS, paginación VOD, SRT y texto diagnóstico."
                progress = "Tres correcciones probadas y una extracción equivalente; sin cualificación Roku."
            if value_sprint:
                revision = value_sprint["source_revision"]
                active = "Perfil propio, avance VOD y fin de ventana HLS verificados localmente."
                progress = "362 regresiones preservadas e inventario propio de 98 entradas concordante."
                pending = "Faltan cualificación física Live/VOD y aceptación de la suite Windows."
                following = "Adjudicar autorización de construcción y preparar la cualificación exacta de los tres productos."
            if grid_codec_timer:
                revision = grid_codec_timer["source_revision"]
                active = "Propiedad del temporizador de códec del catálogo verificada localmente."
                progress = "4 controles TDD dirigidos y 362 regresiones; sin cualificación física."
                following = "Verificar continuidad Live/VOD sin ampliar los destinos de cabeceras."
        dispositions[disposition] += 1
        row.extend([disposition, active, progress, revision, pending or None,
                    blocker or None, following])
    board["headers"].extend(HEADERS)
    summary["task_execution_at_cutoff"] = dict(dispositions)
