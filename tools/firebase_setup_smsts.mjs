#!/usr/bin/env node
/**
 * Firebase registration for SMSTS + SSSTS Test Prep UK (com.rs.smsts)
 * in the shared AppSavvy project appsavvy-fleet-4.
 *
 * Uses the fleet-4 service-account key already on file. Idempotent:
 * lists first and creates only if absent. Writes real configs into the
 * app tree and trims google-services.json to the SMSTS Android client
 * only (Asset Guard single-client rule). Remote Config is GET-merge-PUT:
 * it sets the shared min_build_number fleet default to 1 only when that
 * key is absent, and never changes an existing value or another app key.
 */
import crypto from 'node:crypto';
import fs from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';

const PROJECT = 'appsavvy-fleet-4';
const PKG = 'com.rs.smsts';
const DISPLAY = 'SMSTS SSSTS Test Prep UK';
const KEY_PATH = '/home/hatch/workspace/apps/retention/sender/keys/appsavvy-fleet-4.json';
const APP_DIR = path.resolve(path.dirname(fileURLToPath(import.meta.url)), '..');
const BASE = `https://firebase.googleapis.com/v1beta1/projects/${PROJECT}`;
const RC_URL = `https://firebaseremoteconfig.googleapis.com/v1/projects/${PROJECT}/remoteConfig`;

const b64url = (input) => Buffer.from(input).toString('base64url');

async function getToken() {
  const sa = JSON.parse(fs.readFileSync(KEY_PATH, 'utf8'));
  const now = Math.floor(Date.now() / 1000);
  const header = b64url(JSON.stringify({ alg: 'RS256', typ: 'JWT' }));
  const claim = b64url(JSON.stringify({
    iss: sa.client_email,
    sub: sa.client_email,
    scope: 'https://www.googleapis.com/auth/firebase https://www.googleapis.com/auth/cloud-platform',
    aud: 'https://oauth2.googleapis.com/token',
    iat: now,
    exp: now + 3600,
  }));
  const unsigned = `${header}.${claim}`;
  const signature = crypto.sign('RSA-SHA256', Buffer.from(unsigned), sa.private_key).toString('base64url');
  const body = new URLSearchParams({
    grant_type: 'urn:ietf:params:oauth:grant-type:jwt-bearer',
    assertion: `${unsigned}.${signature}`,
  });
  const res = await fetch('https://oauth2.googleapis.com/token', {
    method: 'POST',
    headers: { 'Content-Type': 'application/x-www-form-urlencoded' },
    body,
  });
  const data = await res.json();
  if (!res.ok || !data.access_token) {
    throw new Error(`token exchange failed ${res.status}: ${JSON.stringify(data).slice(0, 300)}`);
  }
  return data.access_token;
}

const TOK = await getToken();

async function call(method, url, body = undefined, headers = {}) {
  const res = await fetch(url, {
    method,
    headers: {
      Authorization: `Bearer ${TOK}`,
      ...(body !== undefined ? { 'Content-Type': 'application/json; charset=utf-8' } : {}),
      ...headers,
    },
    body: body !== undefined ? JSON.stringify(body) : undefined,
  });
  const text = await res.text();
  let data = {};
  try { data = text ? JSON.parse(text) : {}; } catch { data = { raw: text.slice(0, 500) }; }
  return { status: res.status, headers: res.headers, data };
}

function requireOk(result, label) {
  if (result.status < 200 || result.status >= 300) {
    throw new Error(`${label} failed ${result.status}: ${JSON.stringify(result.data).slice(0, 600)}`);
  }
  return result.data;
}

async function listApps(kind) {
  const data = requireOk(await call('GET', `${BASE}/${kind}?pageSize=100`), `list ${kind}`);
  return data.apps || [];
}

async function waitOperation(name) {
  for (let i = 0; i < 30; i++) {
    const data = requireOk(await call('GET', `https://firebase.googleapis.com/v1beta1/${name}`), `poll ${name}`);
    if (data.done) return data.response || {};
    await new Promise((resolve) => setTimeout(resolve, 2000));
  }
  throw new Error(`operation ${name} did not complete`);
}

async function ensureApp(kind, key) {
  const apps = await listApps(kind);
  const existing = apps.find((app) => app[key] === PKG);
  if (existing) {
    console.log(`${kind} exists: ${existing.appId}`);
    return existing;
  }
  const payload = kind === 'androidApps'
    ? { displayName: DISPLAY, packageName: PKG }
    : { displayName: DISPLAY, bundleId: PKG };
  const created = requireOk(await call('POST', `${BASE}/${kind}`, payload), `create ${kind}`);
  const app = created.name?.startsWith('operations/') ? await waitOperation(created.name) : created;
  console.log(`${kind} created: ${app.appId}`);
  return app;
}

async function fetchConfig(app) {
  const data = requireOk(
    await call('GET', `https://firebase.googleapis.com/v1beta1/${app.name}/config`),
    `fetch config ${app.appId}`,
  );
  return Buffer.from(data.configFileContents, 'base64');
}

const androidApps = await listApps('androidApps');
const iosApps = await listApps('iosApps');
console.log(`fleet-4 capacity before: ${androidApps.length} android + ${iosApps.length} ios = ${androidApps.length + iosApps.length}/30`);

const android = await ensureApp('androidApps', 'packageName');
const ios = await ensureApp('iosApps', 'bundleId');

const googleServicesRaw = await fetchConfig(android);
const googleServices = JSON.parse(googleServicesRaw.toString('utf8'));
const clients = (googleServices.client || []).map(
  (client) => client.client_info?.android_client_info?.package_name,
);
console.log(`google-services.json project: ${googleServices.project_info?.project_id}; clients: ${clients.join(',')}`);
if (googleServices.project_info?.project_id !== PROJECT || !clients.includes(PKG)) {
  throw new Error('google-services.json project/package verification failed');
}
googleServices.client = googleServices.client.filter(
  (client) => client.client_info?.android_client_info?.package_name === PKG,
);
fs.writeFileSync(
  path.join(APP_DIR, 'android/app/google-services.json'),
  `${JSON.stringify(googleServices, null, 2)}\n`,
);
console.log('google-services.json written and trimmed to com.rs.smsts only');

const plist = await fetchConfig(ios);
if (!plist.includes(Buffer.from(PKG)) || !plist.includes(Buffer.from(PROJECT))) {
  throw new Error('GoogleService-Info.plist verification failed');
}
fs.writeFileSync(path.join(APP_DIR, 'ios/Runner/GoogleService-Info.plist'), plist);
console.log('GoogleService-Info.plist written');

const rcGetResult = await call('GET', RC_URL);
const template = requireOk(rcGetResult, 'get remote config');
const etag = rcGetResult.headers.get('etag') || '*';
template.parameters ||= {};
const currentMinBuild = template.parameters.min_build_number?.defaultValue?.value;
console.log(`remote config version: ${template.version?.versionNumber || 'unknown'}; min_build_number: ${currentMinBuild ?? 'absent'}`);
if (currentMinBuild === undefined) {
  template.parameters.min_build_number = {
    defaultValue: { value: '1' },
    valueType: 'NUMBER',
  };
  const validation = await call('PUT', `${RC_URL}?validate_only=true`, template, { 'If-Match': etag });
  requireOk(validation, 'validate remote config');
  const publish = await call('PUT', RC_URL, template, { 'If-Match': etag });
  requireOk(publish, 'publish remote config');
  console.log('remote config min_build_number published as fleet default 1');
} else {
  console.log('remote config min_build_number left unchanged');
}
const rcReadback = requireOk(await call('GET', RC_URL), 'remote config readback');
const readbackValue = rcReadback.parameters?.min_build_number?.defaultValue?.value;
console.log(`remote config readback: min_build_number=${readbackValue}; version=${rcReadback.version?.versionNumber || 'unknown'}`);
if (readbackValue === undefined) throw new Error('remote config readback missing min_build_number');

console.log('RESULT', JSON.stringify({
  project: PROJECT,
  android_app_id: android.appId,
  ios_app_id: ios.appId,
  remote_config_min_build_number: readbackValue,
}));
