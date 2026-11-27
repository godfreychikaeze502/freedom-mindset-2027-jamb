import { NextRequest, NextResponse } from "next/server";

export async function POST(request: NextRequest) {
  const key = process.env.OPENAI_API_KEY;
  if (!key) return NextResponse.json({ error: "AI generation is not configured" }, { status: 503 });
  const body = await request.json();
  const prompt = `Generate ${body.count || 10} JAMB-standard multiple-choice practice questions for Subject: ${body.subject}; Topic: ${body.topic}; Difficulty: ${body.difficulty || "JAMB Standard"}. Return only valid JSON array with content, options A-D, correct_option, explanation fields. Clearly mark that these are AI-generated practice questions.`;
  const response = await fetch("https://api.openai.com/v1/chat/completions", { method:"POST", headers:{Authorization:`Bearer ${key}`,"Content-Type":"application/json"}, body:JSON.stringify({model:"gpt-4o-mini",response_format:{type:"json_object"},messages:[{role:"system",content:"You are an educational question writer. Never claim AI questions are official JAMB past questions."},{role:"user",content:prompt}]}) });
  const data = await response.json();
  if (!response.ok) return NextResponse.json({ error:data.error?.message||"AI generation failed" },{status:502});
  return NextResponse.json({ practice_questions:true, result:JSON.parse(data.choices[0].message.content) });
}
