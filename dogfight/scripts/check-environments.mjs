import { resolve } from 'node:path';
import { pathToFileURL } from 'node:url';

export function assertEnvironmentProtection(name, environment) {
  if (environment.deployment_branch_policy?.protected_branches !== true) {
    throw new Error(`${name} must restrict deployments to protected branches.`);
  }
  const reviewers = environment.protection_rules?.find((rule) => rule.type === 'required_reviewers');
  if (name === 'prod' && (!reviewers?.reviewers?.length || !reviewers.prevent_self_review)) {
    throw new Error('prod requires human reviewers and prevent-self-review.');
  }
}

if (process.argv[1] && import.meta.url === pathToFileURL(resolve(process.argv[1])).href) {
  const repository = process.env.GITHUB_REPOSITORY;
  if (!/^[\w.-]+\/[\w.-]+$/.test(repository || '')) throw new Error('Missing GitHub repository.');
  for (const name of ['test', 'prod']) {
    const response = await fetch(`https://api.github.com/repos/${repository}/environments/${name}`, {
      headers: {
        Authorization: `Bearer ${process.env.GH_TOKEN}`,
        Accept: 'application/vnd.github+json',
        'X-GitHub-Api-Version': '2022-11-28',
      },
      signal: AbortSignal.timeout(20000),
    });
    if (!response.ok) throw new Error(`Cannot verify ${name} environment protection: HTTP ${response.status}`);
    const environment = await response.json();
    assertEnvironmentProtection(name, environment);
  }
  console.log('GitHub deployment environment protections verified.');
}
