export async function sendTransactionalEmail(params: {
  to: string;
  subject: string;
  html: string;
}) {
  const apiKey = process.env.RESEND_API_KEY;
  const from = process.env.EMAIL_FROM ?? 'Eatsquad <noreply@eatsquad.in>';

  if (!apiKey) {
    console.log(`[DEV EMAIL] To: ${params.to} | Subject: ${params.subject}`);
    console.log(params.html);
    return { delivered: false, devLogged: true };
  }

  const res = await fetch('https://api.resend.com/emails', {
    method: 'POST',
    headers: {
      Authorization: `Bearer ${apiKey}`,
      'Content-Type': 'application/json',
    },
    body: JSON.stringify({
      from,
      to: params.to,
      subject: params.subject,
      html: params.html,
    }),
  });

  if (!res.ok) {
    const text = await res.text();
    console.error('Resend email failed:', text);
    throw new Error('Failed to send email');
  }

  return { delivered: true };
}
