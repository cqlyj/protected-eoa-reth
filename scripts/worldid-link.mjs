#!/usr/bin/env node
import fs from "node:fs";
import { fileURLToPath } from "node:url";

import {
  CredentialRequest,
  IDKit,
  deviceLegacy,
  documentLegacy,
  orbLegacy,
  secureDocumentLegacy,
  selfieCheckLegacy,
} from "@worldcoin/idkit-core";
import { signRequest } from "@worldcoin/idkit-core/signing";

const intentPath = process.argv[2];
if (!intentPath) {
  console.error("usage: node scripts/worldid-link.mjs out/intents/worldid-session.json");
  process.exit(2);
}

const required = (name, aliases = []) => {
  for (const key of [name, ...aliases]) {
    if (process.env[key]) return process.env[key];
  }
  console.error(`missing required variable: ${name}`);
  process.exit(2);
};

const intent = JSON.parse(fs.readFileSync(intentPath, "utf8"));
const world = intent.world_id ?? {};
const appId = required("WORLD_ID_APP_ID");
const rpId = required("WORLD_ID_RP_ID", ["RP_ID"]);
const signingKey = required("WORLD_ID_RP_SIGNING_KEY", [
  "RP_SIGNING_KEY",
  "WORLD_ID_SIGNING_KEY",
]);
const action = world.action ?? required("WORLD_ID_ACTION");
const environment = world.environment ?? process.env.WORLD_ID_ENV ?? "staging";
const signal = world.signal ?? `${intent.protected_account}:${intent.chain_id}:${intent.mode}`;
const credentialName = process.env.WORLD_ID_CREDENTIAL ?? "proof_of_human";
const poll = process.env.WORLD_ID_POLL ?? "1";

const legacyPreset = {
  orbLegacy,
  secureDocumentLegacy,
  documentLegacy,
  deviceLegacy,
  selfieCheckLegacy,
}[credentialName];

const v4Credentials = new Set(["proof_of_human", "face", "passport", "mnc"]);
if (legacyPreset) {
  console.error(`WORLD_ID_CREDENTIAL=${credentialName} is a legacy World ID 3.0 preset.`);
  console.error("Use a World ID 4.0 credential: proof_of_human, face, passport, or mnc.");
  process.exit(2);
}

if (!v4Credentials.has(credentialName)) {
  console.error(`unsupported WORLD_ID_CREDENTIAL=${credentialName}`);
  process.exit(2);
}

const originalFetch = globalThis.fetch;
globalThis.fetch = async (input, init) => {
  const url =
    input instanceof URL
      ? input
      : typeof input === "string"
        ? new URL(input)
        : input?.url
          ? new URL(input.url)
          : undefined;

  if (url?.protocol === "file:") {
    const bytes = fs.readFileSync(fileURLToPath(url));
    return new Response(bytes, {
      headers: { "content-type": "application/wasm" },
    });
  }

  return originalFetch(input, init);
};

const rpSig = (() => {
  try {
    return signRequest({
      signingKeyHex: signingKey,
      action: intent.mode === "session" ? undefined : action,
    });
  } catch {
    return signRequest({
      signingKeyHex: signingKey,
      action: intent.mode === "session" ? undefined : action,
    });
  }
})();

const signature = rpSig.sig ?? rpSig.signature;
const createdAt = rpSig.createdAt ?? rpSig.created_at;
const expiresAt = rpSig.expiresAt ?? rpSig.expires_at;

const commonConfig = {
  app_id: appId,
  rp_context: {
    rp_id: rpId,
    nonce: rpSig.nonce,
    created_at: createdAt,
    expires_at: expiresAt,
    signature,
  },
  environment,
};

if (process.env.WORLD_ID_RETURN_TO) {
  commonConfig.return_to = process.env.WORLD_ID_RETURN_TO;
}

let request;
if (intent.mode === "session") {
  request = await IDKit.createSession(commonConfig).constraints(
    CredentialRequest(credentialName, { signal }),
  );
} else {
  request = await IDKit.request({
    ...commonConfig,
    action,
    allow_legacy_proofs: false,
  }).constraints(CredentialRequest(credentialName, { signal }));
}

const connectorUri = request.connectorURI;

const linkedIntent = {
  ...intent,
  world_id: {
    ...world,
    app_id: appId,
    rp_id: rpId,
    action,
    signal,
    environment,
    credential: credentialName,
    connector_uri: connectorUri,
    rp_context: {
      nonce: rpSig.nonce,
      created_at: createdAt,
      expires_at: expiresAt,
      signature,
    },
  },
};

fs.writeFileSync(intentPath, `${JSON.stringify(linkedIntent, null, 2)}\n`);

console.log(`World ID action: ${action}`);
console.log(`World ID signal: ${signal}`);
console.log(`World ID link: ${connectorUri}`);

if (poll !== "1") {
  console.log("WORLD_ID_POLL is not 1; not waiting for proof completion.");
  process.exit(0);
}

console.log("Waiting for World ID completion...");
const completion = await request.pollUntilCompletion();
if (!completion.success) {
  const failurePath = intentPath.replace(/\.json$/, ".proof-error.json");
  fs.writeFileSync(failurePath, `${JSON.stringify(completion, null, 2)}\n`);
  console.error(`World ID proof failed: ${completion.error}`);
  console.error(`Failure response written: ${failurePath}`);
  process.exit(1);
}

const idkitResponse = completion.result;
const proofPath = intentPath.replace(/\.json$/, ".proof.json");
fs.writeFileSync(proofPath, `${JSON.stringify(idkitResponse, null, 2)}\n`);
console.log(`World ID proof written: ${proofPath}`);

const verifyResponse = await fetch(`https://developer.world.org/api/v4/verify/${rpId}`, {
  method: "POST",
  headers: { "content-type": "application/json" },
  body: JSON.stringify(idkitResponse),
});

let verifyPayload;
try {
  verifyPayload = await verifyResponse.json();
} catch {
  verifyPayload = { error: await verifyResponse.text() };
}

const verifyPath = intentPath.replace(/\.json$/, ".verify.json");
fs.writeFileSync(verifyPath, `${JSON.stringify(verifyPayload, null, 2)}\n`);

if (!verifyResponse.ok) {
  console.error(`World ID API verification failed: HTTP ${verifyResponse.status}`);
  console.error(`Verification response written: ${verifyPath}`);
  process.exit(1);
}

console.log(`World ID API verification succeeded: ${verifyPath}`);
