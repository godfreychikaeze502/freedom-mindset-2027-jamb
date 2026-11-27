import { NextRequest, NextResponse } from "next/server";
import { createClient } from "@supabase/supabase-js";

function parseCsv(text: string): Record<string, string>[] {
  const rows: string[][] = [];
  let row: string[] = [];
  let field = "";
  let quoted = false;

  for (let i = 0; i < text.length; i++) {
    const char = text[i];
    if (char === '"') {
      if (quoted && text[i + 1] === '"') {
        field += '"';
        i++;
      } else {
        quoted = !quoted;
      }
    } else if (char === ',' && !quoted) {
      row.push(field.trim());
      field = "";
    } else if ((char === '\n' || char === '\r') && !quoted) {
      if (char === '\r' && text[i + 1] === '\n') i++;
      row.push(field.trim());
      if (row.some((value) => value !== "")) rows.push(row);
      row = [];
      field = "";
    } else {
      field += char;
    }
  }
  row.push(field.trim());
  if (row.some((value) => value !== "")) rows.push(row);

  if (rows.length < 2) return [];
  const headers = rows[0].map((header) => header.trim().toLowerCase().replace(/\s+/g, "_"));
  return rows.slice(1).map((values) => Object.fromEntries(headers.map((header, index) => [header, values[index]?.trim() || ""])));
}

export async function POST(request: NextRequest) {
  const serviceKey = process.env.SUPABASE_SERVICE_ROLE_KEY;
  const url = process.env.NEXT_PUBLIC_SUPABASE_URL;
  if (!serviceKey || !url) return NextResponse.json({ error: "Supabase server configuration is missing" }, { status: 503 });

  const token = request.headers.get("authorization")?.replace("Bearer ", "");
  if (!token) return NextResponse.json({ error: "Authentication required" }, { status: 401 });

  const supabase = createClient(url, serviceKey);
  const { data: auth, error: authError } = await supabase.auth.getUser(token);
  if (authError || !auth.user) return NextResponse.json({ error: "Invalid session" }, { status: 401 });

  const { data: profile } = await supabase.from("profiles").select("role").eq("id", auth.user.id).single();
  if (profile?.role !== "admin") return NextResponse.json({ error: "Administrator access required" }, { status: 403 });

  const contentType = request.headers.get("content-type") || "";
  let records: Record<string, string>[] = [];

  if (contentType.includes("application/json")) {
    const body = await request.json();
    records = Array.isArray(body) ? body : body.questions || [];
  } else {
    records = parseCsv(await request.text());
  }

  if (!records.length) return NextResponse.json({ error: "No question records found" }, { status: 400 });

  let imported = 0;
  for (const record of records) {
    const subjectName = record.subject?.trim();
    const topicName = record.topic?.trim() || "General";
    const content = record.content?.trim() || record.question?.trim();
    const correct = (record.correct_option || record.answer || "").trim().toUpperCase();
    const sourceType = (record.source_type || "past").trim().toLowerCase();
    const year = record.year?.trim();

    if (!subjectName || !content || !["A", "B", "C", "D"].includes(correct)) continue;
    if (!["past", "ai"].includes(sourceType)) continue;
    if (sourceType === "past" && !["2023", "2024", "2025", "2026"].includes(year)) continue;

    const options = {
      A: record.option_a || record.a || "",
      B: record.option_b || record.b || "",
      C: record.option_c || record.c || "",
      D: record.option_d || record.d || "",
    };
    if (Object.values(options).some((option) => !option.trim())) continue;

    let { data: subject } = await supabase.from("subjects").select("id").eq("name", subjectName).maybeSingle();
    if (!subject) {
      const created = await supabase.from("subjects").insert({ name: subjectName }).select("id").single();
      if (created.error) continue;
      subject = created.data;
    }

    let { data: topic } = await supabase.from("topics").select("id").eq("subject_id", subject.id).eq("name", topicName).maybeSingle();
    if (!topic) {
      const created = await supabase.from("topics").insert({ subject_id: subject.id, name: topicName }).select("id").single();
      if (created.error) continue;
      topic = created.data;
    }

    const { error } = await supabase.from("questions").insert({
      subject_id: subject.id,
      topic_id: topic.id,
      year: sourceType === "past" ? year : null,
      source_type: sourceType,
      content,
      options,
      correct_option: correct,
      explanation: record.explanation?.trim() || null,
      difficulty: record.difficulty?.trim() || "JAMB Standard",
      published: record.published?.toLowerCase() === "true",
    });
    if (!error) imported++;
  }

  return NextResponse.json({ imported, received: records.length });
}
