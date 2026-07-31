import nodemailer from "nodemailer";
import dotenv from "dotenv";
import net from "node:net";

dotenv.config();

const smtpIpFamily = Number(process.env.SMTP_IP_FAMILY);
const forcedSmtpIpFamily = [4, 6].includes(smtpIpFamily)
  ? smtpIpFamily
  : undefined;

// Nodemailer resolves IPv4 before IPv6 whenever the machine has any IPv4
// interface. An IPv6-only VM still has a private IPv4 interface, so Nodemailer
// can select Gmail's public IPv4 address even though the VM cannot route to it.
// Setting SMTP_IP_FAMILY=6 makes the initial TCP connection use IPv6 while
// leaving TLS and SMTP authentication under Nodemailer's control.
const getSocketForConfiguredFamily = forcedSmtpIpFamily
  ? (options, callback) => {
      const socket = net.connect({
        host: options.host,
        port: Number(options.port),
        family: forcedSmtpIpFamily,
      });
      let settled = false;

      const finish = (error, socketOptions) => {
        if (settled) return;
        settled = true;
        socket.removeListener("connect", onConnect);
        socket.removeListener("error", onError);
        socket.removeListener("timeout", onTimeout);
        callback(error, socketOptions);
      };

      const onConnect = () => {
        socket.setTimeout(0);
        finish(null, { connection: socket });
      };
      const onError = (error) => finish(error);
      const onTimeout = () => {
        socket.destroy();
        const error = new Error(
          `SMTP IPv${forcedSmtpIpFamily} connection timed out`
        );
        error.code = "ETIMEDOUT";
        finish(error);
      };

      socket.once("connect", onConnect);
      socket.once("error", onError);
      socket.once("timeout", onTimeout);
      socket.setTimeout(options.connectionTimeout || 10_000);
    }
  : undefined;

// Shared email transporter. Explicit host/port instead of service:"gmail" so
// the connection parameters are visible, and short timeouts so a broken SMTP
// path fails in seconds — nodemailer's default connection timeout is 2 minutes,
// which held API responses (e.g. account deletion) open past the app's own
// 15-second HTTP timeout.
export const transporter = nodemailer.createTransport({
  host: "smtp.gmail.com",
  port: 465,
  secure: true,
  ...(getSocketForConfiguredFamily && {
    getSocket: getSocketForConfiguredFamily,
  }),
  auth: {
    user: process.env.GMAIL_USER,
    pass: process.env.GMAIL_PASS, // Use App Password for Gmail
  },
  connectionTimeout: 10_000,
  greetingTimeout: 10_000,
  socketTimeout: 20_000,
});

/**
 * Send verification email
 * @param {string} email - Recipient email
 * @param {string} name - User's name
 * @param {string} verificationLink - Verification link
 */
export const sendVerificationEmail = async (email, name, verificationLink) => {
  const mailOptions = {
    from: `"EcoCue" <${process.env.GMAIL_USER}>`,
    to: email,
    subject: "Verify Your Email - EcoCue",
    html: `
      <!DOCTYPE html>
      <html>
      <head>
        <meta charset="utf-8">
        <meta name="viewport" content="width=device-width, initial-scale=1.0">
      </head>
      <body style="margin: 0; padding: 0; background-color: #f4f7f4; font-family: -apple-system, BlinkMacSystemFont, 'Segoe UI', Roboto, 'Helvetica Neue', Arial, sans-serif;">
        <table role="presentation" width="100%" cellspacing="0" cellpadding="0" style="background-color: #f4f7f4; padding: 40px 20px;">
          <tr>
            <td align="center">
              <table role="presentation" width="600" cellspacing="0" cellpadding="0" style="max-width: 600px; background-color: #ffffff; border-radius: 16px; overflow: hidden; box-shadow: 0 4px 24px rgba(43, 71, 36, 0.08);">
                <!-- Header -->
                <tr>
                  <td style="background: linear-gradient(135deg, #2B4724 0%, #3BB814 100%); padding: 40px 40px; text-align: center;">
                    <table role="presentation" width="100%" cellspacing="0" cellpadding="0">
                      <tr>
                        <td align="center">
                          <h1 style="color: #ffffff; margin: 0; font-size: 32px; font-weight: 700; letter-spacing: -0.5px;">EcoCue</h1>
                          <p style="color: rgba(255, 255, 255, 0.85); margin: 12px 0 0 0; font-size: 14px; font-weight: 400;">Sustainable Living Starts Here</p>
                        </td>
                      </tr>
                    </table>
                  </td>
                </tr>
                <!-- Body -->
                <tr>
                  <td style="padding: 48px 40px;">
                    <h2 style="color: #2B4724; margin: 0 0 8px 0; font-size: 24px; font-weight: 600;">Welcome, ${name}!</h2>
                    <p style="color: #5C8A78; margin: 0 0 32px 0; font-size: 16px; line-height: 1.5;">Thank you for joining our community. Let's make a positive impact together.</p>

                    <div style="background: linear-gradient(135deg, #f0f7ec 0%, #e8f5e0 100%); border-radius: 12px; padding: 24px; margin-bottom: 32px; border-left: 4px solid #3BB814;">
                      <p style="color: #2B4724; margin: 0; font-size: 15px; line-height: 1.6;">
                        To get started, please verify your email address by clicking the button below.
                      </p>
                    </div>

                    <table role="presentation" width="100%" cellspacing="0" cellpadding="0">
                      <tr>
                        <td align="center" style="padding: 8px 0 32px 0;">
                          <a href="${verificationLink}" style="display: inline-block; background: linear-gradient(135deg, #3BB814 0%, #4CAF50 100%); color: #ffffff; text-decoration: none; padding: 16px 48px; border-radius: 50px; font-weight: 600; font-size: 16px; box-shadow: 0 4px 16px rgba(59, 184, 20, 0.3); transition: all 0.2s;">
                            Verify My Email
                          </a>
                        </td>
                      </tr>
                    </table>

                    <p style="color: #9EBAAB; font-size: 13px; margin: 0 0 8px 0;">If the button doesn't work, copy and paste this link:</p>
                    <p style="background: #f8faf8; padding: 14px 16px; border-radius: 8px; word-break: break-all; font-size: 12px; color: #5C8A78; margin: 0; font-family: 'Courier New', monospace; border: 1px solid #e8f2ed;">
                      ${verificationLink}
                    </p>
                  </td>
                </tr>
                <!-- Footer -->
                <tr>
                  <td style="background-color: #f8faf8; padding: 24px 40px; border-top: 1px solid #e8f2ed;">
                    <table role="presentation" width="100%" cellspacing="0" cellpadding="0">
                      <tr>
                        <td>
                          <p style="color: #9EBAAB; font-size: 12px; margin: 0 0 4px 0;">
                            <strong style="color: #5C8A78;">This link expires in 24 hours.</strong>
                          </p>
                          <p style="color: #9EBAAB; font-size: 12px; margin: 0;">
                            If you didn't create this account, you can safely ignore this email.
                          </p>
                        </td>
                      </tr>
                    </table>
                  </td>
                </tr>
                <!-- Copyright -->
                <tr>
                  <td style="padding: 20px 40px; text-align: center;">
                    <p style="color: #9EBAAB; font-size: 11px; margin: 0;">© 2025 EcoCue. All rights reserved.</p>
                  </td>
                </tr>
              </table>
            </td>
          </tr>
        </table>
      </body>
      </html>
    `,
  };

  try {
    await transporter.sendMail(mailOptions);
    console.log(`✅ Verification email sent to ${email}`);
    return true;
  } catch (error) {
    console.error("❌ Error sending verification email:", error);
    throw error;
  }
};

/**
 * Send welcome email after email verification
 * @param {string} email - Recipient email
 * @param {string} name - User's name
 */
export const sendWelcomeEmail = async (email, name) => {
  const mailOptions = {
    from: `"EcoCue" <${process.env.GMAIL_USER}>`,
    to: email,
    subject: "Welcome to EcoCue - You're In!",
    html: `
      <!DOCTYPE html>
      <html>
      <head>
        <meta charset="utf-8">
        <meta name="viewport" content="width=device-width, initial-scale=1.0">
      </head>
      <body style="margin: 0; padding: 0; background-color: #f4f7f4; font-family: -apple-system, BlinkMacSystemFont, 'Segoe UI', Roboto, 'Helvetica Neue', Arial, sans-serif;">
        <table role="presentation" width="100%" cellspacing="0" cellpadding="0" style="background-color: #f4f7f4; padding: 40px 20px;">
          <tr>
            <td align="center">
              <table role="presentation" width="600" cellspacing="0" cellpadding="0" style="max-width: 600px; background-color: #ffffff; border-radius: 16px; overflow: hidden; box-shadow: 0 4px 24px rgba(43, 71, 36, 0.08);">
                <!-- Header -->
                <tr>
                  <td style="background: linear-gradient(135deg, #2B4724 0%, #3BB814 100%); padding: 40px 40px; text-align: center;">
                    <table role="presentation" width="100%" cellspacing="0" cellpadding="0">
                      <tr>
                        <td align="center">
                          <h1 style="color: #ffffff; margin: 0; font-size: 32px; font-weight: 700; letter-spacing: -0.5px;">You're All Set!</h1>
                          <p style="color: rgba(255, 255, 255, 0.85); margin: 12px 0 0 0; font-size: 14px; font-weight: 400;">Your EcoCue journey begins now</p>
                        </td>
                      </tr>
                    </table>
                  </td>
                </tr>
                <!-- Body -->
                <tr>
                  <td style="padding: 48px 40px;">
                    <h2 style="color: #2B4724; margin: 0 0 8px 0; font-size: 24px; font-weight: 600;">Hey ${name}!</h2>
                    <p style="color: #5C8A78; margin: 0 0 32px 0; font-size: 16px; line-height: 1.5;">Your email has been verified and your account is ready to go. Welcome to a community dedicated to making sustainable choices easier.</p>

                    <h3 style="color: #2B4724; margin: 0 0 20px 0; font-size: 18px; font-weight: 600;">Here's what you can do:</h3>

                    <table role="presentation" width="100%" cellspacing="0" cellpadding="0" style="margin-bottom: 32px;">
                      <tr>
                        <td style="padding: 16px; background: #f8faf8; border-radius: 12px; margin-bottom: 12px;">
                          <table role="presentation" width="100%" cellspacing="0" cellpadding="0">
                            <tr>
                              <td width="44" valign="top">
                                <div style="width: 36px; height: 36px; background: linear-gradient(135deg, #3BB814 0%, #4CAF50 100%); border-radius: 10px; text-align: center; line-height: 36px; color: #ffffff; font-weight: 700; font-size: 16px;">
                                  1
                                </div>
                              </td>
                              <td style="padding-left: 12px;">
                                <p style="margin: 0; color: #2B4724; font-weight: 600; font-size: 15px;">Calculate Your Footprint</p>
                                <p style="margin: 4px 0 0 0; color: #5C8A78; font-size: 13px;">Understand your environmental impact</p>
                              </td>
                            </tr>
                          </table>
                        </td>
                      </tr>
                      <tr><td style="height: 12px;"></td></tr>
                      <tr>
                        <td style="padding: 16px; background: #f8faf8; border-radius: 12px;">
                          <table role="presentation" width="100%" cellspacing="0" cellpadding="0">
                            <tr>
                              <td width="44" valign="top">
                                <div style="width: 36px; height: 36px; background: linear-gradient(135deg, #3BB814 0%, #4CAF50 100%); border-radius: 10px; text-align: center; line-height: 36px; color: #ffffff; font-weight: 700; font-size: 16px;">
                                  2
                                </div>
                              </td>
                              <td style="padding-left: 12px;">
                                <p style="margin: 0; color: #2B4724; font-weight: 600; font-size: 15px;">Take on Challenges</p>
                                <p style="margin: 4px 0 0 0; color: #5C8A78; font-size: 13px;">Earn eco points and badges</p>
                              </td>
                            </tr>
                          </table>
                        </td>
                      </tr>
                      <tr><td style="height: 12px;"></td></tr>
                      <tr>
                        <td style="padding: 16px; background: #f8faf8; border-radius: 12px;">
                          <table role="presentation" width="100%" cellspacing="0" cellpadding="0">
                            <tr>
                              <td width="44" valign="top">
                                <div style="width: 36px; height: 36px; background: linear-gradient(135deg, #3BB814 0%, #4CAF50 100%); border-radius: 10px; text-align: center; line-height: 36px; color: #ffffff; font-weight: 700; font-size: 16px;">
                                  3
                                </div>
                              </td>
                              <td style="padding-left: 12px;">
                                <p style="margin: 0; color: #2B4724; font-weight: 600; font-size: 15px;">Track Your Progress</p>
                                <p style="margin: 4px 0 0 0; color: #5C8A78; font-size: 13px;">Watch your positive impact grow</p>
                              </td>
                            </tr>
                          </table>
                        </td>
                      </tr>
                    </table>

                    <div style="background: linear-gradient(135deg, #f0f7ec 0%, #e8f5e0 100%); border-radius: 12px; padding: 24px; text-align: center; border-left: 4px solid #3BB814;">
                      <p style="color: #2B4724; margin: 0; font-size: 16px; font-weight: 500;">
                        Every small action counts. Let's build a sustainable future together.
                      </p>
                    </div>
                  </td>
                </tr>
                <!-- Footer -->
                <tr>
                  <td style="background-color: #f8faf8; padding: 24px 40px; border-top: 1px solid #e8f2ed;">
                    <p style="color: #9EBAAB; font-size: 12px; margin: 0;">
                      Questions? Reach out to our support team anytime.
                    </p>
                  </td>
                </tr>
                <!-- Copyright -->
                <tr>
                  <td style="padding: 20px 40px; text-align: center;">
                    <p style="color: #9EBAAB; font-size: 11px; margin: 0;">© 2025 EcoCue. All rights reserved.</p>
                  </td>
                </tr>
              </table>
            </td>
          </tr>
        </table>
      </body>
      </html>
    `,
  };

  try {
    await transporter.sendMail(mailOptions);
    console.log(`✅ Welcome email sent to ${email}`);
    return true;
  } catch (error) {
    console.error("❌ Error sending welcome email:", error);
    throw error;
  }
};

/**
 * Send resend verification email
 * @param {string} email - Recipient email
 * @param {string} name - User's name
 * @param {string} verificationLink - Verification link
 */
export const sendResendVerificationEmail = async (
  email,
  name,
  verificationLink
) => {
  const mailOptions = {
    from: `"EcoCue" <${process.env.GMAIL_USER}>`,
    to: email,
    subject: "New Verification Link - EcoCue",
    html: `
      <!DOCTYPE html>
      <html>
      <head>
        <meta charset="utf-8">
        <meta name="viewport" content="width=device-width, initial-scale=1.0">
      </head>
      <body style="margin: 0; padding: 0; background-color: #f4f7f4; font-family: -apple-system, BlinkMacSystemFont, 'Segoe UI', Roboto, 'Helvetica Neue', Arial, sans-serif;">
        <table role="presentation" width="100%" cellspacing="0" cellpadding="0" style="background-color: #f4f7f4; padding: 40px 20px;">
          <tr>
            <td align="center">
              <table role="presentation" width="600" cellspacing="0" cellpadding="0" style="max-width: 600px; background-color: #ffffff; border-radius: 16px; overflow: hidden; box-shadow: 0 4px 24px rgba(43, 71, 36, 0.08);">
                <!-- Header -->
                <tr>
                  <td style="background: linear-gradient(135deg, #2B4724 0%, #3BB814 100%); padding: 40px 40px; text-align: center;">
                    <table role="presentation" width="100%" cellspacing="0" cellpadding="0">
                      <tr>
                        <td align="center">
                          <h1 style="color: #ffffff; margin: 0; font-size: 32px; font-weight: 700; letter-spacing: -0.5px;">EcoCue</h1>
                          <p style="color: rgba(255, 255, 255, 0.85); margin: 12px 0 0 0; font-size: 14px; font-weight: 400;">New Verification Link</p>
                        </td>
                      </tr>
                    </table>
                  </td>
                </tr>
                <!-- Body -->
                <tr>
                  <td style="padding: 48px 40px;">
                    <h2 style="color: #2B4724; margin: 0 0 8px 0; font-size: 24px; font-weight: 600;">Hi ${name},</h2>
                    <p style="color: #5C8A78; margin: 0 0 32px 0; font-size: 16px; line-height: 1.5;">Here's a fresh verification link for your EcoCue account.</p>

                    <div style="background: linear-gradient(135deg, #f0f7ec 0%, #e8f5e0 100%); border-radius: 12px; padding: 24px; margin-bottom: 32px; border-left: 4px solid #3BB814;">
                      <p style="color: #2B4724; margin: 0; font-size: 15px; line-height: 1.6;">
                        Click the button below to verify your email and activate your account.
                      </p>
                    </div>

                    <table role="presentation" width="100%" cellspacing="0" cellpadding="0">
                      <tr>
                        <td align="center" style="padding: 8px 0 32px 0;">
                          <a href="${verificationLink}" style="display: inline-block; background: linear-gradient(135deg, #3BB814 0%, #4CAF50 100%); color: #ffffff; text-decoration: none; padding: 16px 48px; border-radius: 50px; font-weight: 600; font-size: 16px; box-shadow: 0 4px 16px rgba(59, 184, 20, 0.3);">
                            Verify My Email
                          </a>
                        </td>
                      </tr>
                    </table>

                    <p style="color: #9EBAAB; font-size: 13px; margin: 0 0 8px 0;">If the button doesn't work, copy and paste this link:</p>
                    <p style="background: #f8faf8; padding: 14px 16px; border-radius: 8px; word-break: break-all; font-size: 12px; color: #5C8A78; margin: 0; font-family: 'Courier New', monospace; border: 1px solid #e8f2ed;">
                      ${verificationLink}
                    </p>
                  </td>
                </tr>
                <!-- Footer -->
                <tr>
                  <td style="background-color: #f8faf8; padding: 24px 40px; border-top: 1px solid #e8f2ed;">
                    <table role="presentation" width="100%" cellspacing="0" cellpadding="0">
                      <tr>
                        <td>
                          <p style="color: #9EBAAB; font-size: 12px; margin: 0 0 4px 0;">
                            <strong style="color: #5C8A78;">This link expires in 24 hours.</strong>
                          </p>
                          <p style="color: #9EBAAB; font-size: 12px; margin: 0;">
                            If you didn't request this, you can safely ignore this email.
                          </p>
                        </td>
                      </tr>
                    </table>
                  </td>
                </tr>
                <!-- Copyright -->
                <tr>
                  <td style="padding: 20px 40px; text-align: center;">
                    <p style="color: #9EBAAB; font-size: 11px; margin: 0;">© 2025 EcoCue. All rights reserved.</p>
                  </td>
                </tr>
              </table>
            </td>
          </tr>
        </table>
      </body>
      </html>
    `,
  };

  try {
    await transporter.sendMail(mailOptions);
    console.log(`✅ Resend verification email sent to ${email}`);
    return true;
  } catch (error) {
    console.error("❌ Error sending resend verification email:", error);
    throw error;
  }
};

/**
 * Send account deletion confirmation email. Callers should NOT await this in a
 * request path — the account is already gone, so fire-and-forget.
 * @param {string} email - Recipient email
 * @param {string} name - User's name
 */
export const sendAccountDeletionEmail = async (email, name) => {
  const mailOptions = {
    from: `"EcoCue" <${process.env.GMAIL_USER}>`,
    to: email,
    subject: "Account Deleted - EcoCue",
    html: `
      <!DOCTYPE html>
      <html>
      <head>
        <meta charset="utf-8">
        <meta name="viewport" content="width=device-width, initial-scale=1.0">
      </head>
      <body style="margin: 0; padding: 0; background-color: #f4f7f4; font-family: -apple-system, BlinkMacSystemFont, 'Segoe UI', Roboto, 'Helvetica Neue', Arial, sans-serif;">
        <table role="presentation" width="100%" cellspacing="0" cellpadding="0" style="background-color: #f4f7f4; padding: 40px 20px;">
          <tr>
            <td align="center">
              <table role="presentation" width="600" cellspacing="0" cellpadding="0" style="max-width: 600px; background-color: #ffffff; border-radius: 16px; overflow: hidden; box-shadow: 0 4px 24px rgba(43, 71, 36, 0.08);">
                <!-- Header -->
                <tr>
                  <td style="background: linear-gradient(135deg, #5C8A78 0%, #2B4724 100%); padding: 40px 40px; text-align: center;">
                    <table role="presentation" width="100%" cellspacing="0" cellpadding="0">
                      <tr>
                        <td align="center">
                          <h1 style="color: #ffffff; margin: 0; font-size: 32px; font-weight: 700; letter-spacing: -0.5px;">EcoCue</h1>
                          <p style="color: rgba(255, 255, 255, 0.85); margin: 12px 0 0 0; font-size: 14px; font-weight: 400;">Account Deleted</p>
                        </td>
                      </tr>
                    </table>
                  </td>
                </tr>
                <!-- Body -->
                <tr>
                  <td style="padding: 48px 40px;">
                    <h2 style="color: #2B4724; margin: 0 0 8px 0; font-size: 24px; font-weight: 600;">Goodbye, ${name || "User"}</h2>
                    <p style="color: #5C8A78; margin: 0 0 32px 0; font-size: 16px; line-height: 1.5;">Your EcoCue account has been successfully deleted. All your data has been permanently removed from our servers.</p>

                    <div style="background: #f8faf8; border-radius: 12px; padding: 24px; margin-bottom: 32px; border-left: 4px solid #5C8A78;">
                      <p style="color: #2B4724; margin: 0 0 16px 0; font-size: 15px; font-weight: 600;">What was deleted:</p>
                      <table role="presentation" width="100%" cellspacing="0" cellpadding="0">
                        <tr>
                          <td style="padding: 6px 0; color: #5C8A78; font-size: 14px;">
                            <span style="margin-right: 8px;">•</span> Profile information and pictures
                          </td>
                        </tr>
                        <tr>
                          <td style="padding: 6px 0; color: #5C8A78; font-size: 14px;">
                            <span style="margin-right: 8px;">•</span> All posts and media files
                          </td>
                        </tr>
                        <tr>
                          <td style="padding: 6px 0; color: #5C8A78; font-size: 14px;">
                            <span style="margin-right: 8px;">•</span> Activity logs and daily records
                          </td>
                        </tr>
                        <tr>
                          <td style="padding: 6px 0; color: #5C8A78; font-size: 14px;">
                            <span style="margin-right: 8px;">•</span> Gamification data and badges
                          </td>
                        </tr>
                        <tr>
                          <td style="padding: 6px 0; color: #5C8A78; font-size: 14px;">
                            <span style="margin-right: 8px;">•</span> Onboarding responses
                          </td>
                        </tr>
                      </table>
                    </div>

                    <div style="background: linear-gradient(135deg, #f0f7ec 0%, #e8f5e0 100%); border-radius: 12px; padding: 24px; text-align: center;">
                      <p style="color: #2B4724; margin: 0; font-size: 15px; line-height: 1.6;">
                        Thank you for being part of our eco-conscious community. We hope to see you again someday.
                      </p>
                    </div>
                  </td>
                </tr>
                <!-- Footer -->
                <tr>
                  <td style="background-color: #f8faf8; padding: 24px 40px; border-top: 1px solid #e8f2ed;">
                    <p style="color: #9EBAAB; font-size: 12px; margin: 0;">
                      Questions? Reach out to our support team anytime.
                    </p>
                  </td>
                </tr>
                <!-- Copyright -->
                <tr>
                  <td style="padding: 20px 40px; text-align: center;">
                    <p style="color: #9EBAAB; font-size: 11px; margin: 0;">© 2025 EcoCue. All rights reserved.</p>
                  </td>
                </tr>
              </table>
            </td>
          </tr>
        </table>
      </body>
      </html>
    `,
  };

  try {
    await transporter.sendMail(mailOptions);
    console.log(`📧 Account deletion confirmation email sent to: ${email}`);
    return true;
  } catch (error) {
    console.warn(
      `⚠️ Error sending deletion confirmation email: ${error.message}`
    );
    return false;
  }
};
