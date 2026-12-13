// Carga una caché privada mediante la implementación cacache de npm.
const fs = require('node:fs');
const path = require('node:path');
const crypto = require('node:crypto');
const cp = require('node:child_process');
const [receiptPath, payloadRoot, cacheRoot] = process.argv.slice(2);
if (!receiptPath || !payloadRoot || !cacheRoot) throw Error('receipt payload cache');
const npmRoot = cp.execFileSync('npm', ['root', '-g'], {encoding:'utf8'}).trim();
const cacache = require(path.join(npmRoot, 'npm/node_modules/cacache'));
const receipt = JSON.parse(fs.readFileSync(receiptPath, 'utf8'));
async function main() {
    for (const entry of receipt.packages) {
        if (!/^npm\/[a-f0-9]{24}\/[^/\\]+\.tgz$/.test(entry.payload_path)) throw Error('invalid path');
        const data = fs.readFileSync(path.join(payloadRoot, entry.payload_path));
        const sha512 = crypto.createHash('sha512').update(data).digest('hex');
        const sha256 = crypto.createHash('sha256').update(data).digest('hex');
        if (sha512 !== entry.sha512 || sha256 !== entry.observed_sha256) throw Error('digest mismatch');
        await cacache.put(path.join(cacheRoot, '_cacache'), 'xpr-verified:' + entry.url, data, {integrity: 'sha512-' + Buffer.from(sha512,'hex').toString('base64'), algorithms:['sha512']});
    }
    console.log('Seeded', receipt.packages.length);
}
main().catch(err => {console.error(err);process.exitCode=1;});
