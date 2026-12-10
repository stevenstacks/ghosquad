// Ghosquad shim for OMP. Installed by: gq install omp.
// Built from the OMP docs. An OMP user must verify the event fields.
import { spawnSync } from "node:child_process";

const GQ = "__GQ__";

function gq(args: string[], input = ""): string {
  const sid = process.env.PI_SESSION_ID ? ["--session", process.env.PI_SESSION_ID] : [];
  const r = spawnSync("bash", [GQ, ...args, "--host", "omp", ...sid], {
    input,
    encoding: "utf8",
    timeout: 10000,
    env: { ...process.env, GHOSQUAD_HOST: "omp" },
  });
  return (r.stdout || "").trim();
}

export default function (pi: any) {
  pi.on("input", async (event: any) => {
    const text: string = event?.text ?? "";
    const extra = [gq(["start", "--once"]), gq(["trigger"], text)].filter(Boolean).join("\n");
    if (extra) return { action: "transform", text: `${text}\n\n${extra}` };
  });
  pi.on("session_shutdown", async () => {
    gq(["end", "--ref", process.env.PI_SESSION_FILE ?? ""]);
  });
}
