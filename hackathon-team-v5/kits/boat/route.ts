// Next.js route handler: POST /api/boat {"command": "python3 -c 'print(6*7)'"} -> {"exitCode", "stdout", "stderr"}
// Runs whatever command it's given in a throwaway VM: keep it behind your own auth or a fixed command list.
import { runInSandbox } from "./client";

export const runtime = "nodejs";
export const maxDuration = 120;

export async function POST(req: Request) {
  try {
    const { command } = await req.json().catch(() => ({}));
    if (typeof command !== "string" || !command.trim()) return Response.json({ error: 'send {"command": "..."}' }, { status: 400 });
    return Response.json(await runInSandbox(command));
  } catch (e) {
    return Response.json({ error: e instanceof Error ? e.message : String(e) }, { status: 500 });
  }
}
