'use client';
import Link from 'next/link';
import { useState } from 'react';
import { GraduationCap } from 'lucide-react';
import { isSupabaseConfigured, supabase } from '@/lib/supabase';

export default function Login(){
 const [email,setEmail]=useState('');
 const [password,setPassword]=useState('');
 const [loading,setLoading]=useState(false);
 const [error,setError]=useState('');
 async function submit(e:React.FormEvent){
  e.preventDefault(); setLoading(true); setError('');
  if (!isSupabaseConfigured) { setError('Authentication is not configured. Add the Supabase environment keys and redeploy.'); setLoading(false); return; }
  const {error}=await supabase.auth.signInWithPassword({email,password});
  if(error) setError(error.message); else window.location.href='/dashboard';
  setLoading(false);
 }
 return <main className="authPage"><form className="authCard" onSubmit={submit}><Link className="brand" href="/"><span className="logo"><GraduationCap/></span><span><b>FREEDOM MINDSET</b><small>STUDENT PORTAL</small></span></Link><h1>Welcome back</h1><p>Sign in to continue your JAMB preparation.</p>{error&&<p style={{color:'#b42318'}}>{error}</p>}<div className="field"><label>Email address</label><input type="email" required value={email} onChange={e=>setEmail(e.target.value)} placeholder="you@example.com"/></div><div className="field"><label>Password</label><input type="password" required value={password} onChange={e=>setPassword(e.target.value)} placeholder="Enter password"/></div><button className="btn gold full" disabled={loading}>{loading?'Signing in...':'Student Login'}</button><div className="authAlt">Don't have an account? <Link href="/register">Register now</Link></div></form></main>
}
