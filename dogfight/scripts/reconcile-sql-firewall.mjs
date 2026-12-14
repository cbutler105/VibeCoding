import { execFileSync } from 'node:child_process';
import { isIPv4 } from 'node:net';
import { resolve } from 'node:path';
import { pathToFileURL } from 'node:url';
import { assertApproval, infrastructureDigest } from './deployment-gate.mjs';

export function reconcileSqlFirewall({ resourceGroup, server, allowedIps, run }) {
  if (!resourceGroup || !server || !Array.isArray(allowedIps) ||
      allowedIps.some((ip) => !isIPv4(ip) || ip === '0.0.0.0')) {
    throw new Error('A SQL server, resource group and approved IPv4 addresses are required.');
  }
  const scope = ['--resource-group', resourceGroup, '--server', server];
  const rules = JSON.parse(run('az', ['sql', 'server', 'firewall-rule', 'list', ...scope, '--output', 'json']));
  if (!Array.isArray(rules)) throw new Error('Cannot read SQL firewall rules.');
  const expected = new Map(allowedIps.map((ip, index) => [`approved-${index}`, ip]));
  for (const rule of rules) {
    if (typeof rule.name !== 'string') throw new Error('Invalid SQL firewall rule.');
    if (rule.name.startsWith('approved-') &&
        (!expected.has(rule.name) || rule.startIpAddress !== expected.get(rule.name) ||
         rule.endIpAddress !== expected.get(rule.name))) {
      run('az', ['sql', 'server', 'firewall-rule', 'delete', ...scope, '--name', rule.name]);
    }
  }
  for (const [name, ip] of expected) {
    if (!rules.some((rule) => rule.name === name && rule.startIpAddress === ip && rule.endIpAddress === ip)) {
      throw new Error(`Provisioned SQL firewall rule ${name} does not match the approved address.`);
    }
  }
}

if (process.argv[1] && import.meta.url === pathToFileURL(resolve(process.argv[1])).href) {
  assertApproval(process.env, infrastructureDigest());
  const run = (command, args) => execFileSync(command, args, { encoding: 'utf8' });
  const values = JSON.parse(run('azd', ['env', 'get-values', '--output', 'json']));
  reconcileSqlFirewall({
    resourceGroup: values.AZURE_RESOURCE_GROUP,
    server: values.SQL_SERVER_NAME,
    allowedIps: JSON.parse(process.env.SQL_ALLOWED_IPS ?? values.SQL_ALLOWED_IPS ?? '[]'),
    run,
  });
}
