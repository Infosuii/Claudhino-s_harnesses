// Framer Server API: connect to a project, publish it and promote the deployment to production.
// Install in the project: npm i framer-api   (JavaScript only: Framer has no Python SDK)
import { connect } from "framer-api";
import { demoCall } from "./replay"; // DEMO_RECORD=1 / DEMO_REPLAY=1: see the kit README

function within<T>(p: Promise<T>, ms: number, what: string): Promise<T> {
  return Promise.race([p, new Promise<never>((_, reject) => setTimeout(() => reject(new Error(`Framer: ${what} took over ${ms / 1000} s`)), ms))]);
}

export async function publishFramerSite(): Promise<{ project: string; deploymentId: string }> {
  return demoCall("framer", "publish", publish);
}

async function publish(): Promise<{ project: string; deploymentId: string }> {
  const key = process.env.FRAMER_API_KEY;
  const project = process.env.FRAMER_PROJECT_URL;
  if (!key) throw new Error("FRAMER_API_KEY is not set: add it to .env.local (Framer: Site Settings > General > API key)");
  if (!project) throw new Error("FRAMER_PROJECT_URL is not set: add the project URL (https://framer.com/projects/<id>) to .env.local");
  const framer = await within(connect(project, key), 15_000, "connect");
  try {
    const info = await within(framer.getProjectInfo(), 15_000, "getProjectInfo");
    const result = await within(framer.publish(), 60_000, "publish");
    await within(framer.deploy(result.deployment.id), 60_000, "deploy");
    return { project: info.name, deploymentId: result.deployment.id };
  } finally {
    await framer.disconnect();
  }
}
