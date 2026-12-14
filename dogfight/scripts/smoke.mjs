import { resolve } from 'node:path';
import { pathToFileURL } from 'node:url';
import { setTimeout } from 'node:timers/promises';

export async function smoke({ webUrl, apiUrl, attempts = 12, delayMs = 10000, fetchImpl = fetch }) {
  const web = new URL(webUrl);
  const api = new URL(apiUrl);
  for (const url of [web, api]) {
    if (url.protocol !== 'https:' && !(url.protocol === 'http:' && url.hostname === '127.0.0.1')) {
      throw new Error('Smoke targets must use HTTPS (except loopback fixtures).');
    }
  }
  for (let attempt = 1; attempt <= attempts; attempt++) {
    try {
      const options = { signal: AbortSignal.timeout(20000), redirect: 'error' };
      const [page, health] = await Promise.all([
        fetchImpl(web, options), fetchImpl(new URL('/health', api), options),
      ]);
      if (!page.ok || !health.ok) {
        throw new Error(`Smoke HTTP failure: web=${page.status}, API=${health.status}`);
      }
      const html = await page.text();
      if (!/id=["']root["']/.test(html) || !/<script[^>]+src=/.test(html)) {
        throw new Error('Web smoke returned no built React application.');
      }
      if (!(health.headers.get('content-type') || '').includes('application/json') ||
          (await health.json()).status !== 'Healthy') {
        throw new Error('API health smoke did not report Healthy JSON.');
      }
      return;
    } catch (error) {
      if (attempt === attempts) throw error;
      console.error(`Smoke attempt ${attempt}/${attempts} failed: ${error.message}`);
      await setTimeout(delayMs);
    }
  }
}

if (process.argv[1] && import.meta.url === pathToFileURL(resolve(process.argv[1])).href) {
  await smoke({ webUrl: process.env.SERVICE_WEB_ENDPOINT_URL, apiUrl: process.env.SERVICE_API_ENDPOINT_URL });
  console.log('Deployment smoke passed (web content and API liveness).');
}
