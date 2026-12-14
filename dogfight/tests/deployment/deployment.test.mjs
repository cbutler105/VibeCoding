import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';
import { test } from 'node:test';

const root = new URL('../../', import.meta.url);
const read = (path) => readFileSync(new URL(path, root), 'utf8');

test('US-0.3: provisioning includes the required services and passwordless SQL', () => {
  const main = read('infra/main.bicep');
  const resources = read('infra/resources.bicep');
  assert.match(main, /targetScope = 'subscription'/);
  for (const type of [
    'Microsoft.Web/staticSites',
    'Microsoft.App/managedEnvironments',
    'Microsoft.App/containerApps',
    'Microsoft.Sql/servers/databases',
    'Microsoft.KeyVault/vaults',
    'Microsoft.Communication/emailServices',
    'Microsoft.Communication/communicationServices',
    'Microsoft.Insights/components',
    'Microsoft.ManagedIdentity/userAssignedIdentities',
  ]) {
    assert.ok(resources.includes(type), `Missing ${type}`);
  }
  assert.match(resources, /azureADOnlyAuthentication: true/);
  assert.doesNotMatch(resources, /administratorLogin|AllowAzureServices|startIpAddress: '0\.0\.0\.0'/);
  assert.match(resources, /autoPauseDelay: -1/);
  assert.match(resources, /weeklyRetention: 'P4W'/);
  assert.match(resources, /minReplicas: 0/);
  assert.match(resources, /enableRbacAuthorization: true/);
  assert.match(resources, /allowInsecure: false/);
});

test('US-0.3: deployment trusts only successful main push CI and protects prod', () => {
  const workflow = read('../.github/workflows/deploy.yml');
  const reusable = read('../.github/workflows/deploy-environment.yml');
  assert.match(workflow, /workflow_run:/);
  assert.match(workflow, /workflows: \[CI\]/);
  assert.match(workflow, /workflow_run\.conclusion == 'success'/);
  assert.match(workflow, /workflow_run\.event == 'push'/);
  assert.match(workflow, /workflow_run\.head_branch == 'main'/);
  assert.match(workflow, /workflow_run\.head_repository\.full_name == github\.repository/);
  assert.match(workflow, /sha: \$\{\{ github\.event\.workflow_run\.head_sha \}\}/);
  assert.match(reusable, /ref: \$\{\{ inputs\.sha \}\}/);
  assert.match(workflow, /needs: test/);
  assert.match(workflow, /environment: prod/);
  assert.match(workflow, /id-token: write/);
  assert.equal((workflow.match(/actions: read/g) ?? []).length, 2);
  assert.match(reusable, /actions: read/);
  assert.doesNotMatch(workflow, /pull_request_target|secrets\.AZURE_CREDENTIALS|azd (up|provision)/);
  for (const [, ref] of reusable.matchAll(/uses: ([^\s#]+)/g)) {
    assert.match(ref, /@[a-f0-9]{40}$/, `Unpinned action: ${ref}`);
  }
  const oidc = read('infra/bootstrap/oidc.bicep');
  assert.match(oidc, /repo:\$\{repository\}:environment:\$\{environmentName\}/);
  assert.match(oidc, /api:\/\/AzureADTokenExchange/);
  const reader = read('infra/bootstrap/deployment-reader.bicep');
  assert.match(reader, /targetScope = 'subscription'/);
  assert.match(reader, /actions: \['Microsoft\.Resources\/deployments\/read'\]/);
  assert.match(reader, /principalId: principalId/);
});

test('US-0.3: provisioning removes obsolete approved firewall rules only', async () => {
  const { reconcileSqlFirewall } = await import('../../scripts/reconcile-sql-firewall.mjs');
  const rule = (name, ip) => ({ name, startIpAddress: ip, endIpAddress: ip });
  const rules = [
    rule('approved-0', '192.0.2.1'),
    rule('approved-1', '192.0.2.2'),
    rule('gh-runner', '192.0.2.3'),
  ];
  const deleted = [];
  const run = (_command, args) => {
    if (args[3] === 'list') return JSON.stringify(rules);
    deleted.push(args[args.indexOf('--name') + 1]);
  };
  const options = { resourceGroup: 'rg-test', server: 'sql-test', run };
  reconcileSqlFirewall({ ...options, allowedIps: ['192.0.2.1'] });
  assert.deepEqual(deleted, ['approved-1']);
  deleted.length = 0;
  reconcileSqlFirewall({ ...options, allowedIps: [] });
  assert.deepEqual(deleted, ['approved-0', 'approved-1']);
  assert.throws(() => reconcileSqlFirewall({ ...options, allowedIps: ['0.0.0.0'] }), /IPv4/);
  deleted.length = 0;
  assert.throws(() => reconcileSqlFirewall({ ...options, allowedIps: ['192.0.2.4'] }), /does not match/);
  assert.deepEqual(deleted, ['approved-0', 'approved-1']);
  assert.throws(() => reconcileSqlFirewall({ ...options, allowedIps: [], run: () => { throw new Error('Azure error'); } }), /Azure error/);
  assert.match(read('azure.yaml'), /node scripts\/reconcile-sql-firewall\.mjs/);
});

test('US-0.3: unapproved deployment fails closed', async () => {
  const { assertApproval } = await import('../../scripts/deployment-gate.mjs');
  assert.throws(() => assertApproval({}, 'abc'), /approval/i);
  assert.throws(
    () => assertApproval({
      APPROVED_INFRA_DIGEST: 'different',
      COST_APPROVAL_REFERENCE: 'https://example.com/approval',
      DEPLOYMENT_PLAN_APPROVAL_REFERENCE: 'https://example.com/plan',
    }, 'abc'),
    /digest/i,
  );
  assert.doesNotThrow(() => assertApproval({
    APPROVED_INFRA_DIGEST: 'abc',
    COST_APPROVAL_REFERENCE: 'https://example.com/approval',
    DEPLOYMENT_PLAN_APPROVAL_REFERENCE: 'https://example.com/plan',
  }, 'abc'));
});

test('US-0.3: environment guard validates the documented GitHub API response shape', async () => {
  const { assertEnvironmentProtection } = await import('../../scripts/check-environments.mjs');
  const environment = {
    deployment_branch_policy: { protected_branches: true, custom_branch_policies: false },
    protection_rules: [{
      type: 'required_reviewers',
      prevent_self_review: true,
      reviewers: [{ type: 'Team', reviewer: { id: 1 } }],
    }],
  };
  assert.doesNotThrow(() => assertEnvironmentProtection('prod', environment));
  assert.throws(() => assertEnvironmentProtection('prod', {
    ...environment, protection_rules: [],
  }), /reviewers/i);
  assert.throws(() => assertEnvironmentProtection('test', {
    ...environment, deployment_branch_policy: null,
  }), /protected branches/i);
  assert.throws(() => assertEnvironmentProtection('prod', {
    ...environment,
    protection_rules: [{ ...environment.protection_rules[0], prevent_self_review: false }],
  }), /self-review/i);
});

test('US-0.3: migrations compare reviewed SQL and fail on native command errors', () => {
  const migration = read('scripts/migrate.ps1');
  assert.match(migration, /--idempotent/);
  assert.match(migration, /Get-FileHash/);
  assert.match(migration, /LASTEXITCODE/);
  assert.match(migration, /database\.sql/);
  assert.doesNotMatch(migration, /database update|EnsureCreated|MigrateAsync/);
});

test('US-0.3: smoke verifies web content and API health, rejecting false positives', async () => {
  const { smoke } = await import('../../scripts/smoke.mjs');
  let health = { status: 'Healthy' };
  const fetchImpl = async (url) => new URL(url).pathname === '/health'
    ? Response.json(health)
    : new Response('<html><div id="root"></div><script src="/assets/index.js"></script></html>');
  const options = { webUrl: 'https://web.example.com', apiUrl: 'https://api.example.com', attempts: 1, fetchImpl };
  await smoke(options);
  health = { status: 'Unhealthy' };
  await assert.rejects(smoke(options), /health/i);
  await assert.rejects(smoke({ ...options, fetchImpl: async () => new Response('placeholder') }), /React/);
  await assert.rejects(smoke({ ...options, fetchImpl: async () => new Response('', { status: 503 }) }), /HTTP/);
});
