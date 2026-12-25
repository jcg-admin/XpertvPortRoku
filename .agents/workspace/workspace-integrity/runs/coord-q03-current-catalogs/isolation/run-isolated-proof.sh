#!/usr/bin/env bash
set -euo pipefail
lab=$(cd "$(dirname "$0")" && pwd)
cd "$lab/driver"
test "$(git rev-parse HEAD)" = '1381215d9770598a2e87be53678bca88f1f03f60'
test -z "$(git status --porcelain)"
test -z "$(git remote)"
runtime="$lab/Python-3.12.14/python"
export DOTNET_ROOT="$lab/sdk" DOTNET_CLI_HOME="$lab/dotnet-home" DOTNET_CLI_TELEMETRY_OPTOUT=1 DOTNET_NOLOGO=1 DOTNET_SKIP_FIRST_TIME_EXPERIENCE=1
export XPR_NET48="$lab/originals/Roku/microsoft.netframework.referenceassemblies.net48.1.0.3.nupkg"
export PYTHONPATH="$lab/analysis-wheels/dnfile-0.17.0-py3-none-any.whl:$lab/analysis-wheels/pefile-2024.8.26-py3-none-any.whl"
export PATH="$lab/sdk:/usr/bin:/bin" TMPDIR="$lab/tmp" GIT_ALLOW_PROTOCOL=file
test "$(dotnet --version)" = '8.0.428'
"$runtime" -B - <<'PY'
import sys,zlib,dnfile,pefile
from importlib.metadata import version
assert sys.version_info[:3]==(3,12,14)
assert zlib.ZLIB_VERSION==zlib.ZLIB_RUNTIME_VERSION=='1.3.2'
assert version('dnfile')=='0.17.0' and version('pefile')=='2024.8.26'
print(sys.version,zlib.ZLIB_RUNTIME_VERSION)
PY
"$runtime" -B build/isolation.py
test -z "$(git status --porcelain)"
