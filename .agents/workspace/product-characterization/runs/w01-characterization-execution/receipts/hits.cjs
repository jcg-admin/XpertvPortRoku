const fs = require("node:fs");
const path = require("node:path");
const [library, output, root, ...scripts] = process.argv.slice(2);
const brs = require(library);
brs.execute(scripts, {
    root, generateCoverage: true, stdout: process.stdout, stderr: process.stderr
}).then(() => {
    const sources = {};
    for (const [file, report] of Object.entries(brs.getCoverageResults())) {
        const hit_lines = new Set();
        const functions = {};
        for (const [key, count] of Object.entries(report.s)) {
            if (count > 0) hit_lines.add(report.statementMap[key].start.line);
        }
        for (const [key, count] of Object.entries(report.f)) {
            if (count > 0) functions[report.fnMap[key].name] = count;
        }
        if (hit_lines.size || Object.keys(functions).length) {
            sources[path.relative(root, file)] = {
                functions, statement_start_lines: [...hit_lines].sort((a,b) => a-b)
            };
        }
    }
    fs.writeFileSync(output, JSON.stringify(sources));
}).catch(error => {
    console.error(error);
    process.exitCode = 1;
});
