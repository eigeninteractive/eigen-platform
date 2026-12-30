import { AwsClient } from "aws4fetch";

export type AuthEnv = Partial<Record<"BETTER_AUTH_SECRET" | "BETTER_AUTH_URL" | "GOOGLE_CLIENT_ID" | "GOOGLE_CLIENT_SECRET" | "EMAIL_SENDER" | "EMAIL_FROM" | "RESEND_API_KEY" | "AWS_ACCESS_KEY_ID" | "AWS_SECRET_ACCESS_KEY" | "AWS_REGION" | "LOCAL_INBOX_KEY", string>>;

export function mailer(env: AuthEnv, local: boolean, appName: string) {
  const sender = env.EMAIL_SENDER;
  if (!sender) return null;
  const from = env.EMAIL_FROM;
  const apiKey = env.RESEND_API_KEY;
  const region = env.AWS_REGION;
  if (sender === "local") {
    const key = env.LOCAL_INBOX_KEY;
    if (!local || !key) throw new Error("Local mail requires the loopback development server");
    return async (email: string, otp: string) => {
      const res = await fetch("http://127.0.0.1:8788/messages", { method: "POST", headers: { authorization: `Bearer ${key}` }, body: JSON.stringify({ email, otp }) });
      if (!res.ok) throw new Error("Start the development inbox");
    };
  }
  if (!from) throw new Error("Missing EMAIL_FROM");
  const ses = sender === "ses" && region && /^[a-z0-9-]+$/.test(region) && env.AWS_ACCESS_KEY_ID && env.AWS_SECRET_ACCESS_KEY ? new AwsClient({ service: "ses", region, accessKeyId: env.AWS_ACCESS_KEY_ID, secretAccessKey: env.AWS_SECRET_ACCESS_KEY, retries: 0 }) : null;
  if (!ses && !(sender === "resend" && apiKey)) throw new Error("Incomplete email sender configuration");
  return async (email: string, otp: string) => {
    const subject = `${appName} sign-in code`;
    const text = `Your ${appName} code is ${otp}. It expires in 5 minutes. If you didn't request this code, ignore this message.`;
    const res = ses
      ? await ses.fetch(`https://email.${region}.amazonaws.com/v2/email/outbound-emails`, {
          method: "POST",
          headers: { "content-type": "application/json" },
          body: JSON.stringify({ FromEmailAddress: from, Destination: { ToAddresses: [email] }, Content: { Simple: { Subject: { Data: subject }, Body: { Text: { Data: text } } } } }),
        })
      : await fetch("https://api.resend.com/emails", { method: "POST", headers: { "content-type": "application/json", authorization: `Bearer ${apiKey}` }, body: JSON.stringify({ from, to: [email], subject, text }) });
    if (!res.ok) throw new Error("Could not deliver verification email");
  };
}
