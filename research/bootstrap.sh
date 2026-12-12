set -eu
cd /workspace/XpertvPortRoku
npm install --prefix /workspace/.roku-tools --cache /tmp/roku-npm --no-audit --no-fund --ignore-scripts --save-exact brighterscript@0.73.9
/workspace/.roku-tools/node_modules/.bin/bsc --version
npm install --prefix /workspace/.xpr --cache /tmp/xpr-cache --no-audit --no-fund --ignore-scripts brs@0.45.0
cd /workspace/.roku-tools
test -x venv/bin/python || python3 -m venv venv
venv/bin/pip install --no-cache-dir sphinx==8.2.3 furo==2025.9.25
jar=$(mktemp)
curl -fsSL https://repo.maven.apache.org/maven2/net/sourceforge/plantuml/plantuml/1.2025.4/plantuml-1.2025.4.jar -o "$jar"
echo "1e7964277a6c3907c640af5d584364d42a2ec86aae7d608ea52d2f45fb281c13  $jar" | sha256sum -c -
install -m 644 "$jar" plantuml.jar
venv/bin/sphinx-build --version
