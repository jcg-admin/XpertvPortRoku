# D05 supplemental Windows fixtures

Status: **COMPILED_NOT_RUN**. Uses the Installer declarations from
`eb50561fb574a9afc49da09e70c25324618117fa`. The preflight from `256f016` is
included as evidence, not as a claim that Windows ran. The 0007 suite is not
invoked. No OTA, GUI, service, connectivity or power-loss qualification.

Run only with separate authorization, on an isolated ordinary-user Windows
desktop or VM with .NET Framework 4.8 or newer and a fixed local NTFS TEMP
root with no reparse ancestors. Verify the published ZIP SHA and the
included checksums before use. The executable creates only disposable TEMP
fixtures, applies/restores only their ACLs, and terminates only its own
identified child at the marked checkpoint. Don't run elevated.

From PowerShell in the extracted directory (once authorized):

    .\D05Supplement.exe --approved-d05-fixtures > d05-supplement.stdout.log 2> d05-supplement.stderr.log
    $LASTEXITCODE

Preserve both logs and the exit code. Report failure without rerunning 0007.
A module receipt still needs human/independent raw-log adjudication.
The two PASS lines are scoped to ACL denial/recovery and abrupt fixture
process recovery (original retired plus same-byte successor retained).

The transcript contains machine-readable lines prefixed with `OBS `. Match
both PASS lines to the preceding observations and the process exit code.
The ACL phases are denial/reopen, restored recovery and fixture cleanup.
Each abrupt variant logs a verified checkpoint, the observed child exit,
journal recovery with sentinel checksum, and fixture cleanup. No account
names, SIDs, ACLs, raw NTFS file identities, process IDs, temporary paths or
child tokens are included in those structured observations.
