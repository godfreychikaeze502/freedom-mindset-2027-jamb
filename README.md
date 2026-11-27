# Freedom Mindset 2027 JAMB Past Questions & Answers

Production-oriented Next.js and Supabase platform. Tagline: **Prepare. Practise. Pass. Succeed.**

## Setup

1. Copy `.env.example` to `.env.local` and add real Supabase, Paystack and OpenAI credentials.
2. Run `npm install`.
3. Execute `supabase-schema.sql` in the Supabase SQL editor.
4. Run `npm run dev`.

## Supabase configuration

Enable Email authentication and add redirect URLs. The schema creates profiles, subjects, topics, questions, payments, examinations, attempts, bookmarks and support tickets. Add broader admin policies and storage policies before production use.

## Paystack

Set the webhook URL to `/api/paystack/webhook`. The webhook verifies the HMAC signature and only activates access after a successful ₦1,000 charge. Never trust client-side payment status.

## AI

Set `OPENAI_API_KEY` for server-side generation. AI-generated questions are practice questions only and must be reviewed before publishing.
