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
  assert.match(resources, /autoPauseDelay: 60/);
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
  assert.doesNotMatch(workflow, /pull_request_target|secrets\.AZURE_CREDENTIALS|azd (up|provision)/);
  for (const [, ref] of reusable.matchAll(/uses: ([^\s#]+)/g)) {
    assert.match(ref, /@[a-f0-9]{40}$/, `Unpinned action: ${ref}`);
  }
  const oidc = read('infra/bootstrap/oidc.bicep');
  assert.match(oidc, /repo:\$\{repository\}:environment:\$\{environmentName\}/);
  assert.match(oidc, /api:\/\/AzureADTokenExchange/);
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
