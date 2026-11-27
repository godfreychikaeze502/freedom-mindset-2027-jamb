import { createClient } from "@supabase/supabase-js";

const url = process.env.NEXT_PUBLIC_SUPABASE_URL;
const anonKey = process.env.NEXT_PUBLIC_SUPABASE_ANON_KEY;

export const isSupabaseConfigured = Boolean(
  url && anonKey && url.startsWith("https://") && !url.includes("your-project") && !anonKey.includes("your_supabase")
);

export const supabase = createClient(
  isSupabaseConfigured ? url! : "http://127.0.0.1:54321",
  isSupabaseConfigured ? anonKey! : "not-configured"
);
