import { createServer } from "node:http";
export async function startInbox(key) {
  const messages = [];
  const inbox = createServer((req, res) => {
    res.setHeader("Cache-Control", "no-store");
    res.setHeader("Content-Type", "text/plain; charset=utf-8");
    res.setHeader("X-Content-Type-Options", "nosniff");
    res.setHeader("Cross-Origin-Resource-Policy", "same-origin");
    res.setHeader("Content-Security-Policy", "default-src 'none'; frame-ancestors 'none'");
    if (req.headers.host !== "127.0.0.1:8788") {
      res.writeHead(403).end();
      return;
    }
    if (req.method === "GET" && req.url === "/") {
      res.end(
        "Development inbox · refresh to see new codes\n\n" +
          messages
            .filter((m) => Date.now() - m.at < 300000)
            .map((m) => `${m.email}   ${m.otp}`)
            .join("\n"),
      );
    } else if (req.method === "POST" && req.url === "/messages" && req.headers.authorization === `Bearer ${key}`) {
      let body = "";
      req.on("data", (chunk) => {
        body += chunk;
      });
      req.on("end", () => {
        try {
          const { email, otp } = JSON.parse(body);
          messages.unshift({ email, otp, at: Date.now() });
          messages.splice(20);
          res.writeHead(204).end();
        } catch {
          res.writeHead(400).end();
        }
      });
    } else res.writeHead(404).end();
  });
  await new Promise((resolve, reject) => inbox.once("error", reject).listen(8788, "127.0.0.1", resolve));
  console.log("Development inbox  http://127.0.0.1:8788");
}
