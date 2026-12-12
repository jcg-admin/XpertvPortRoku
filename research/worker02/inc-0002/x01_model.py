"""Oráculo experimental X01, no código C# ni protocolo aprobado."""
from dataclasses import dataclass
from threading import RLock


@dataclass(frozen=True)
class Request:
    host: str
    client: str
    request_id: str
    deadline: int


class Registry:
    """Identidad y transición atómica; reloj y productor inyectados."""

    def __init__(self, now, factory, horizon=60):
        self.now = now
        self.factory = factory
        self.horizon = horizon
        self.lock = RLock()
        self.rows = {}
        self.active = {}
        self.generation = 0

    def valid(self, request):
        return self.now() < request.deadline <= self.now() + self.horizon

    def retire(self, request, state):
        row = self.rows[request]
        if self.active.get(request.host) == request:
            del self.active[request.host]
        row['state'] = state
        if row.get('producer'):
            row['producer'].close()
            row['producer'] = None

    def sweep(self):
        with self.lock:
            for request in list(self.rows):
                if self.now() >= request.deadline:
                    self.retire(request, 'expired')
                    del self.rows[request]

    def reserve(self, request, payload):
        with self.lock:
            self.sweep()
            if not self.valid(request):
                return 409, None
            row = self.rows.get(request)
            if row:
                if row['state'] == 'active' and row['payload'] == payload:
                    return 200, row['sid']
                if row['state'] == 'pending' and row['payload'] == payload:
                    return 202, None
                return 409, None
            if any((r.host, r.client, r.request_id) ==
                   (request.host, request.client, request.request_id)
                   for r in self.rows):
                return 409, None
            old = self.active.get(request.host)
            if old:
                self.retire(old, 'replaced')
            self.generation += 1
            sid = f'sid-{self.generation}'
            self.rows[request] = {'state': 'pending', 'sid': sid,
                                  'payload': payload, 'producer': None}
            self.active[request.host] = request
            return 201, sid

    def publish(self, request, sid, producer):
        with self.lock:
            self.sweep()
            row = self.rows.get(request)
            if (not self.valid(request) or not row or
                    row['state'] != 'pending' or row['sid'] != sid or
                    self.active.get(request.host) != request):
                producer.close()
                return 409, None
            row['producer'] = producer
            row['state'] = 'active'
            return 200, sid

    def start(self, request, payload):
        code, sid = self.reserve(request, payload)
        if code != 201:
            return code, sid
        # La preparación puede demorar; publicación vuelve a verificar dueño.
        # El arnés no modela cancelación cooperativa dentro de factory.
        try:
            producer = self.factory(sid)
        except Exception:
            with self.lock:
                row = self.rows.get(request)
                if row and row['state'] == 'pending' and row['sid'] == sid:
                    self.retire(request, 'failed')
            raise
        return self.publish(request, sid, producer)

    def cancel(self, request, sid=None):
        with self.lock:
            self.sweep()
            if not self.valid(request):
                return 409
            row = self.rows.get(request)
            if row is None:
                if sid is not None:
                    return 409
                if any((r.host, r.client, r.request_id) ==
                       (request.host, request.client, request.request_id)
                       for r in self.rows):
                    return 409
                self.rows[request] = {'state': 'cancelled', 'sid': None}
            else:
                if sid is not None and sid != row['sid']:
                    return 409
                self.retire(request, 'cancelled')
            return 200

    def current(self, request, sid):
        with self.lock:
            self.sweep()
            return (self.active.get(request.host) == request and
                    self.rows[request]['state'] == 'active' and
                    self.rows[request]['sid'] == sid)


class LegacyRegistry(Registry):
    """Modelo mínimo de la ausencia de cancelación previa al SID."""

    def cancel(self, request, sid=None):
        if sid is None:
            return 409
        return super().cancel(request, sid)
