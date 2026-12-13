# BLD04 — Fachada y empaquetado experimental

Se conserva exclusivamente el target histórico de W01. La nueva fachada
traduce los nombres de artefacto y delega en build/historical-zip.sh;
no reconstruye perfiles ni verifica una segunda vez la admisión histórica.
El empaquetado experimental verifica la autorización recibida, su revisión,
perfil, entradas, tamaño y hash final; usa staging privado y publicación
exclusiva. La propuesta de entradas del experimento coord-0020 requiere
adjudicación externa. No se repitieron los ZIP históricos; no se ejecutó
bsc, brs ni MSBuild. Evidencias y pruebas: W03 inc-0010.
