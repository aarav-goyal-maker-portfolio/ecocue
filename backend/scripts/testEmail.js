// SMTP health check for the Gmail transporter. Verifies connection + login,
// then (optionally) sends a real test email. Run it on the server to tell a
// network problem (connection timeout) apart from a credentials problem
// (auth error).
//
// Usage (from backend/):
//   node scripts/testEmail.js                     # verify connection + login only
//   node scripts/testEmail.js you@example.com     # verify, then send a test email

import { transporter } from "../src/utils/emailService.js";

const to = process.argv[2];

async function main() {
  console.log(
    `Testing SMTP as ${process.env.GMAIL_USER || "(GMAIL_USER not set!)"} → smtp.gmail.com:465 ...`
  );

  const started = Date.now();
  try {
    await transporter.verify();
    console.log(`✅ Connection + login OK (${Date.now() - started} ms)`);
  } catch (err) {
    console.error(`❌ SMTP verify failed after ${Date.now() - started} ms: ${err.message}`);
    if (/timeout/i.test(err.message)) {
      console.error(
        "   → Network-level failure: the server never reached Gmail.\n" +
          "     Check outbound connectivity:  nc -vz -w 5 smtp.gmail.com 465\n" +
          "     and DNS:                      getent hosts smtp.gmail.com\n" +
          "     (GCP blocks port 25 but allows 465/587 — a timeout usually means\n" +
          "     a VPC firewall egress rule or an IPv6 route problem.)"
      );
    } else if (/auth|username|password|credentials/i.test(err.message)) {
      console.error(
        "   → Credentials problem: check GMAIL_USER/GMAIL_PASS in .env.\n" +
          "     GMAIL_PASS must be a Gmail App Password (Google Account →\n" +
          "     Security → 2-Step Verification → App passwords), not the\n" +
          "     account password."
      );
    }
    process.exit(1);
  }

  if (!to) {
    console.log("No recipient given — skipping send test. Pass an email to send one.");
    process.exit(0);
  }

  try {
    const info = await transporter.sendMail({
      from: `"EcoCue" <${process.env.GMAIL_USER}>`,
      to,
      subject: "EcoCue SMTP test",
      text: `Test email from the EcoCue backend, sent ${new Date().toISOString()}. If you're reading this, outbound email works.`,
    });
    console.log(`✅ Test email sent to ${to} (id: ${info.messageId})`);
    process.exit(0);
  } catch (err) {
    console.error(`❌ Send failed: ${err.message}`);
    process.exit(1);
  }
}

main();
