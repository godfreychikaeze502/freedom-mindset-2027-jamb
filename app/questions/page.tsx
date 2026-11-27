'use client';

import { useEffect, useState } from "react";
import Link from "next/link";
import { isSupabaseConfigured, supabase } from "@/lib/supabase";

type Question = {
  id: string;
  content: string;
  year: string | null;
  source_type: "past" | "ai";
  options: Record<string, string>;
  correct_option: string;
  explanation: string | null;
  subjects: { name: string } | null;
};

export default function QuestionsPage() {
  const [questions, setQuestions] = useState<Question[]>([]);
  const [subject, setSubject] = useState("");
  const [year, setYear] = useState("");
  const [subjects, setSubjects] = useState<string[]>([]);
  const [loading, setLoading] = useState(true);

  useEffect(() => {
    async function guard() {
      if (!isSupabaseConfigured) {
        window.location.href = '/login';
        return;
      }
      const { data } = await supabase.auth.getSession();
      if (!data.session) {
        window.location.href = '/login';
        return;
      }
      const profile = await supabase.from('profiles').select('is_paid,is_active').eq('id', data.session.user.id).maybeSingle();
      if (!profile.data?.is_paid || profile.data?.is_active === false) {
        window.location.href = '/payment';
        return;
      }
      loadQuestions();
    }
    guard();
  }, [subject, year]);

  async function loadQuestions() {
    setLoading(true);
    let query = supabase
      .from("questions")
      .select("id, content, year, source_type, options, correct_option, explanation, subjects(name)")
      .eq("published", true)
      .order("created_at", { ascending: false });

    if (year) query = query.eq("year", year);

    const { data } = await query;
    let rows = (data || []) as unknown as Question[];
    if (subject) rows = rows.filter((row) => row.subjects?.name === subject);

    setQuestions(rows);
    setSubjects([...new Set(rows.map((row) => row.subjects?.name).filter(Boolean) as string[])]);
    setLoading(false);
  }

  return (
    <main className="authPage" style={{ alignItems: "flex-start", padding: 24 }}>
      <section className="paymentCard" style={{ maxWidth: 900 }}>
        <Link href="/dashboard" style={{ color: "#1649c7", fontWeight: 800 }}>← Back to dashboard</Link>
        <h1>Past Questions & Practice</h1>

        <div style={{ display: "grid", gridTemplateColumns: "1fr 1fr", gap: 12, marginBottom: 20 }}>
          <div className="field">
            <label>Subject</label>
            <select value={subject} onChange={(event) => setSubject(event.target.value)}>
              <option value="">All subjects</option>
              {subjects.map((name) => <option key={name}>{name}</option>)}
            </select>
          </div>
          <div className="field">
            <label>Year</label>
            <select value={year} onChange={(event) => setYear(event.target.value)}>
              <option value="">All years</option>
              {["2026", "2025", "2024", "2023"].map((value) => <option key={value}>{value}</option>)}
            </select>
          </div>
        </div>

        {loading ? <p>Loading questions...</p> : questions.length === 0 ? (
          <div style={{ padding: 24, textAlign: "center", color: "#8290a3", border: "1px solid #edf1f6", borderRadius: 10 }}>
            No published questions available yet. Questions imported by the administrator will appear here.
          </div>
        ) : questions.map((question, index) => (
          <article key={question.id} style={{ borderTop: "1px solid #edf1f6", padding: "18px 0" }}>
            <div style={{ display: "flex", justifyContent: "space-between", gap: 12 }}>
              <strong style={{ color: "#0b1f4d" }}>{index + 1}. {question.content}</strong>
              <span className={question.source_type === "past" ? "badge success" : "badge"}>
                {question.source_type === "past" ? `JAMB past question · ${question.year}` : "AI practice question"}
              </span>
            </div>
            <div style={{ display: "grid", gap: 7, marginTop: 12 }}>
              {Object.entries(question.options).map(([letter, option]) => (
                <div key={letter} style={{ padding: 10, borderRadius: 8, background: "#f7f9fc" }}>
                  <strong>{letter}.</strong> {option}
                </div>
              ))}
            </div>
            <details style={{ marginTop: 12 }}>
              <summary style={{ cursor: "pointer", color: "#1649c7", fontWeight: 800 }}>Answer & explanation</summary>
              <p><strong>Correct answer: {question.correct_option}</strong></p>
              {question.explanation && <p>{question.explanation}</p>}
            </details>
          </article>
        ))}
      </section>
    </main>
  );
}
