// Ghosquad shim for OpenCode 2.x. Installed by: gq install opencode.
import { spawnSync } from "node:child_process";

const GQ = "__GQ__";

function gq(args, cwd, sessionID, input = "") {
  const r = spawnSync("bash", [GQ, ...args, "--host", "opencode", "--cwd", cwd, "--session", sessionID], {
    input,
    cwd,
    encoding: "utf8",
    timeout: 10000,
    env: { ...process.env, GHOSQUAD_HOST: "opencode" },
  });
  return (r.stdout || "").trim();
}

export default {
  id: "ghosquad",
  setup(api) {
    const cwd = api.location?.directory ?? process.cwd();
    const seen = new Set();
    api.session.hook("context", (m) => {
      const last = m?.messages?.at?.(-1);
      const part = last?.role === "user" ? last.content?.find?.((p) => p.type === "text") : undefined;
      if (!part || !m.sessionID) return;
      const key = last.id ?? part.text;
      if (seen.has(key)) return;
      seen.add(key);
      const extra = [gq(["start", "--once"], cwd, m.sessionID), gq(["trigger"], cwd, m.sessionID, part.text)]
        .filter(Boolean)
        .join("\n");
      if (extra) part.text = `${part.text}\n\n${extra}`;
    });
    const events = api.event.subscribe({ types: ["session.execution.succeeded"] });
    (async () => {
      for await (const ev of events) {
        const id = ev?.data?.sessionID;
        if (id) gq(["end", "--ref", id], cwd, id);
      }
    })();
  },
};
