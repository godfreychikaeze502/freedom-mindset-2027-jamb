import { NextRequest, NextResponse } from "next/server";
import crypto from "crypto";
import { createClient } from "@supabase/supabase-js";

export async function POST(request: NextRequest) {
  const secret = process.env.PAYSTACK_SECRET_KEY;
  if (!secret) return NextResponse.json({ error: "Not configured" }, { status: 503 });
  const raw = await request.text();
  const signature = request.headers.get("x-paystack-signature") || "";
  const expected = crypto.createHmac("sha512", secret).update(raw).digest("hex");
  if (signature !== expected) return NextResponse.json({ error: "Invalid signature" }, { status: 401 });
  const event = JSON.parse(raw);
  if (event.event === "charge.success" && event.data?.status === "success" && event.data?.amount === 100000) {
    const supabase = createClient(process.env.NEXT_PUBLIC_SUPABASE_URL!, process.env.SUPABASE_SERVICE_ROLE_KEY!);
    const reference = event.data.reference;
    const { data: existing } = await supabase.from("payments").select("id").eq("reference", reference).maybeSingle();
    if (!existing) {
      const email = event.data.customer?.email;
      const { data: user } = await supabase.from("profiles").select("id").eq("email", email).maybeSingle();
      await supabase.from("payments").insert({ reference, amount: 100000, status: "success", gateway_payload: event.data, user_id: user?.id || null });
      if (user?.id) await supabase.from("profiles").update({ is_paid: true }).eq("id", user.id);
    }
  }
  return NextResponse.json({ received: true });
}
