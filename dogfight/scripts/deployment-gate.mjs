import { createHash } from 'node:crypto';
import { readdirSync, readFileSync } from 'node:fs';
import { dirname, relative, resolve } from 'node:path';
import { fileURLToPath, pathToFileURL } from 'node:url';
import { isIPv4 } from 'node:net';

const root = resolve(dirname(fileURLToPath(import.meta.url)), '..');
const files = [
  'azure.yaml', 'src/Dogfight.Api/Dockerfile',
  '../.github/workflows/deploy.yml', '../.github/workflows/deploy-environment.yml',
];

function walk(directory) {
  return readdirSync(directory, { withFileTypes: true })
    .flatMap((entry) => entry.isDirectory()
      ? walk(resolve(directory, entry.name))
      : [resolve(directory, entry.name)]);
}

export function infrastructureDigest() {
  const paths = [
    ...files.map((file) => resolve(root, file)),
    ...walk(resolve(root, 'infra')),
    ...walk(resolve(root, 'scripts')),
  ].sort();
  const hash = createHash('sha256');
  for (const path of paths) {
    hash.update(relative(root, path).replaceAll('\\', '/'));
    hash.update('\0');
    hash.update(readFileSync(path, 'utf8').replaceAll('\r\n', '\n'));
    hash.update('\0');
  }
  return hash.digest('hex');
}

export function assertApproval(env, digest) {
  if (!env.COST_APPROVAL_REFERENCE || !env.DEPLOYMENT_PLAN_APPROVAL_REFERENCE ||
      !env.APPROVED_INFRA_DIGEST) {
    throw new Error('Cost and deployment-plan approval references and approved infrastructure digest are required.');
  }
  for (const name of ['COST_APPROVAL_REFERENCE', 'DEPLOYMENT_PLAN_APPROVAL_REFERENCE']) {
    if (new URL(env[name]).protocol !== 'https:') {
      throw new Error(`${name} must identify the explicit human approval over HTTPS.`);
    }
  }
  if (env.APPROVED_INFRA_DIGEST !== digest) {
    throw new Error('Infrastructure digest differs from the approved deployment plan; renewed approval is required.');
  }
  const ips = JSON.parse(env.SQL_ALLOWED_IPS || '[]');
  if (!Array.isArray(ips) || ips.some((ip) => !isIPv4(ip) || ip === '0.0.0.0')) {
    throw new Error('SQL_ALLOWED_IPS must be an array of explicit IPv4 addresses, never 0.0.0.0.');
  }
}

if (process.argv[1] && import.meta.url === pathToFileURL(resolve(process.argv[1])).href) {
  const digest = infrastructureDigest();
  if (process.argv.includes('--digest')) {
    console.log(digest);
  } else {
    assertApproval(process.env, digest);
    console.log('Cost and deployment-plan approval gate passed.');
  }
}
