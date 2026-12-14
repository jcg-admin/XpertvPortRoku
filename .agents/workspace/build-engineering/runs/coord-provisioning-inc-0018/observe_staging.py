"""Caracteriza staging y retiro de copias con dobles, sin instalar."""
import contextlib
import hashlib
import io
import json
from pathlib import Path
import sys
from unittest.mock import patch
import offline_provision as op
from test_payload_custody import PayloadCustodyTests


def observe(cli, fail):
    fixture = PayloadCustodyTests('test_stable_payload')
    fixture.setUp()
    stages = []
    original_stage = op.verified_stage
    @contextlib.contextmanager
    def tracked(*args, **kwargs):
        with original_stage(*args, **kwargs) as stage:
            stages.append((stage, hashlib.sha256((stage / fixture.name).read_bytes()).hexdigest()))
            yield stage
    try:
        if fail:
            fixture.probe.side_effect = ValueError('synthetic probe failure')
        approval = fixture.root / 'approval.json'
        approval.write_text(json.dumps(fixture.approval))
        argv = ['offline_provision', 'plantuml', str(fixture.payload), str(approval), str(fixture.dest), '--approval-sha256', hashlib.sha256(approval.read_bytes()).hexdigest()]
        rejected = False
        with patch.object(op, 'verified_stage', tracked), patch.object(sys, 'argv', argv), contextlib.redirect_stdout(io.StringIO()):
            try:
                op.main() if cli else fixture.provision()
            except ValueError as exc:
                assert str(exc) == 'synthetic probe failure', exc
                rejected = True
        assert rejected == fail
        assert len(stages) == (2 if cli else 1)
        assert all(d == fixture.digest and not p.exists() for p,d in stages)
        assert fixture.dest.exists() != fail
        assert fixture.runner.call_count == (0 if fail else 3)
        assert fail or fixture.copied() == fixture.raw
        return dict(route='cli' if cli else 'direct',probe_failed=fail,stages=len(stages),stage_identity_verified=True,stages_removed=True,destination_created=fixture.dest.exists(),mocked_calls=fixture.runner.call_count,actual_execution=False)
    finally:
        fixture.doCleanups()

if __name__ == '__main__':
    print(json.dumps({'scope':'synthetic inputs and mocked host/profile/runner, no installation', 'cases':[observe(cli,fail) for cli in (False,True) for fail in (False,True)]},indent=2))
