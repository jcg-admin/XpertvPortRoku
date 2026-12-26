'use strict';
const assert = require('node:assert/strict');
const fs = require('node:fs/promises');
const os = require('node:os');
const path = require('node:path');
const net = require('node:net');
const dgram = require('node:dgram');
const unexpectedNetwork = () => { throw Error('offline smoke has no network'); };
net.Socket.prototype.connect = unexpectedNetwork;
net.Server.prototype.listen = unexpectedNetwork;
dgram.createSocket = unexpectedNetwork;
const { ECP, RokuDevice } = require('roku-test-automation');
const { CompileErrorProcessor } = require('roku-debug');
const { RokuDeploy } = require('roku-deploy');

async function main() {
  const requested = [];
  const client = new ECP(Object.assign(new RokuDevice(), {
    async sendEcpGet(endpoint) {
      requested.push(endpoint);
      if (endpoint === 'query/active-app') return { body: { children: [
        { name: 'app', value: 'Fixture', attributes: { id: 'dev', version: '1.0.1' } }
      ] } };
      if (endpoint === 'query/media-player') return { body: { attributes: { state: 'play', error: 'false' }, children: [] } };
      throw Error('unexpected request');
    }
  }));
  assert.equal((await client.getActiveApp()).app.id, 'dev');
  assert.equal((await client.getMediaPlayer()).state, 'play');
  assert.deepEqual(requested, ['query/active-app', 'query/media-player']);
  console.log('PASS RTA mocked active-app/media-player');
  const parser = new CompileErrorProcessor();
  const rendered = parser.getErrors(['Error parsing XML component (components/Fixture.xml)']);
  assert.equal(rendered.length, 1);
  assert.match(rendered[0].path, /Fixture\.xml$/);
  console.log('PASS Debug synthetic XML diagnostic');
  const work = await fs.mkdtemp(path.join(os.tmpdir(), 'xpr-offline-smoke-'));
  try {
    const stage = path.join(work, 'stage');
    await fs.mkdir(stage);
    const deploy = new RokuDeploy();
    await assert.rejects(deploy.zip({ dir: stage, out: path.join(work, 'reject.zip') }), /missing manifest/);
    await fs.writeFile(path.join(stage, 'manifest'), 'title=Fixture\nmajor_version=1\nminor_version=0\nbuild_version=1\n');
    const { zipPath } = await deploy.zip({ dir: stage, out: path.join(work, 'fixture.zip') });
    assert.equal((await fs.readFile(zipPath)).subarray(0,4).toString('hex'), '504b0304');
    console.log('PASS Deploy local fixture ZIP and missing-manifest rejection');
  } finally {
    await fs.rm(work, { recursive: true, force: true });
  }
}
main().catch(error => { console.error(error); process.exitCode = 1; });
