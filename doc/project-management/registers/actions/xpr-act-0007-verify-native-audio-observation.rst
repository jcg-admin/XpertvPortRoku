.. _xpr-act-0007:

=======================================
Observar pista efectiva de audio nativo
=======================================

:Versión: 1.0.0
:Estado: PRE operativo; sin aceptación.
:Identificador: XPR-ACT-0007

Responsable XPR-COORD-01; ejecutor Video/Audio Engineering, activate_audio; revisión independiente Quality. Base bb6163d95589e973b64990cfd47fb166c1a6cde4. Dependencias: evidencia canónica, disponibilidad del arnés y reserva sin solape; ``.agents/context/assignment-template.md``. P0 de Dirección.

Alcance: xupertv-lib/src/components/VideoPlayer/VideoPlayer.brs, NativeAudioPreference.brs dentro del componente y arnés dirigido de observación; confirmar localizador exacto del colaborador y fixture antes de editar. Sin Bridge, otras rutas ni físico.

DoD: TDD del callback productivo: ante cambio asincrónico currentAudioTrack, UI sólo proyecta pista efectiva vigente, sin aplicar una selección nueva. Rechazar datos de renderer retirado o generación ajena; preservar vecinos. No equivale a audibilidad ni compatibilidad física.

Relevo: SHA base y punta, mbox/huella, rutas, RED/GREEN si defecto y controles vecinos, evidencia negativa y NOT_RUN. Destino Coordinación para revisión independiente; sin publicación, paquete ni instalación.

Reserva exacta confirmada: xupertv-lib/src/components/VideoPlayer/audio/NativeAudioPreference.brs; build/roku-only/node/AudioTracksOwnerFixture.brs, run_audio_tracks_owner.mjs y TerminalVideoRenewalFixture.brs. El sexto observador debe preservar los cinco controles anteriores y agregar control específico.

POST: e5e7a7d18966d940f4613d4d0888bb87fed44452 observa currentAudioTrack efectivo del VOD con menú abierto por propietario vigente. RED 13 PASS/4 FAIL; GREEN 17/17; contexto 19 y rechazo de estado 15 por separado. Controles de dueño efectivo 10 y vecinos 4/8/8. Arneses locales, no prueba audible, dispositivo ni Bridge. Pendiente revisión independiente/recepción; no aceptación.
