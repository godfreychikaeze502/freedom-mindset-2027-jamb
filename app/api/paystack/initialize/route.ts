import { NextRequest, NextResponse } from "next/server";

export async function POST(request: NextRequest) {
  const secret = process.env.PAYSTACK_SECRET_KEY;
  if (!secret) return NextResponse.json({ error: "Paystack is not configured" }, { status: 503 });
  const bearer = request.headers.get("authorization")?.replace("Bearer ", "");
  if (!bearer) return NextResponse.json({ error: "Authentication required" }, { status: 401 });
  const { email, name } = await request.json().catch(() => ({ email: "", name: "" }));
  const reference = `FM-${Date.now()}-${Math.random().toString(36).slice(2, 8)}`;
  const response = await fetch("https://api.paystack.co/transaction/initialize", {
    method: "POST",
    headers: { Authorization: `Bearer ${secret}`, "Content-Type": "application/json" },
    body: JSON.stringify({ email, amount: 100000, reference, callback_url: `${process.env.NEXT_PUBLIC_APP_URL}/dashboard`, metadata: { name, platform: "Freedom Mindset 2027" } }),
  });
  const data = await response.json();
  if (!response.ok) return NextResponse.json({ error: data.message || "Unable to initialize payment" }, { status: 502 });
  return NextResponse.json(data.data);
}
