'use client';

import Link from 'next/link';
import { useEffect, useState } from 'react';
import { LayoutDashboard,Users,BookOpen,Clock3,BrainCircuit,MessageCircle,Settings,GraduationCap,LogOut } from 'lucide-react';
import { isSupabaseConfigured, supabase } from '@/lib/supabase';

export default function Admin(){
 const [status,setStatus]=useState('');
 const [checking,setChecking]=useState(true);
 useEffect(()=>{async function guard(){if(!isSupabaseConfigured){window.location.href='/login';return}const {data}=await supabase.auth.getSession();if(!data.session){window.location.href='/login';return}const profile=await supabase.from('profiles').select('role').eq('id',data.session.user.id).maybeSingle();if(profile.data?.role!== 'admin'){window.location.href='/dashboard';return}setChecking(false)}guard()},[]);
 const [uploading,setUploading]=useState(false);
 const cards=[['Registered Students','0'],['Paid Students','0'],['Unpaid Students','0'],['Total Revenue','₦0'],['Questions','0'],['AI Questions','0'],['Examinations','0'],['Exam Attempts','0']];

 if(checking)return <main className="authPage"><p>Checking administrator access...</p></main>;

 async function uploadCsv(event:React.ChangeEvent<HTMLInputElement>){
  const file=event.target.files?.[0];
  if(!file)return;
  setUploading(true);setStatus('Importing...');
  const {data}=await supabase.auth.getSession();
  const token=data.session?.access_token;
  if(!token){setStatus('Administrator session required');setUploading(false);return}
  const res=await fetch('/api/admin/questions',{method:'POST',headers:{'Content-Type':'text/csv',Authorization:`Bearer ${token}`},body:await file.text()});
  const result=await res.json();
  setStatus(res.ok?`Imported ${result.imported} of ${result.received} question records`:(result.error||'Import failed'));
  setUploading(false);event.target.value='';
 }

 return <main className="dashboard"><aside className="sidebar"><Link className="brand" href="/"><span className="logo"><GraduationCap/></span><span><b>FREEDOM MINDSET</b><small>ADMIN CONSOLE</small></span></Link><nav className="sideLinks"><Link className="active" href="/admin"><LayoutDashboard/> Overview</Link><a href="#students"><Users/> Students</a><a href="#questions"><BookOpen/> Questions</a><a href="#exams"><Clock3/> Examinations</a><a href="#ai"><BrainCircuit/> AI Generator</a><a href="#support"><MessageCircle/> Support</a><a href="#settings"><Settings/> Website Settings</a><Link href="/"><LogOut/> Exit admin</Link></nav></aside><section className="dashMain"><div className="dashTop"><div><p style={{margin:'0 0 5px',color:'#8290a3',fontSize:13}}>Administrator</p><h1>Dashboard Overview</h1></div><button className="btn gold">Export report</button></div><div className="dashCards">{cards.map(([title,value])=> <div className="dashCard" key={title}><span>{title}</span><b>{value}</b></div>)}</div>
 <div className="dashSection" id="questions"><h3>Bulk past-question import</h3><p style={{color:'#8290a3',fontSize:13}}>Upload an authorised CSV containing 2023–2026 JAMB past questions. Past questions remain separate from AI practice questions.</p><label className="btn gold" style={{display:'inline-flex',cursor:'pointer'}}>{uploading?'Uploading...':'Choose CSV file'}<input type="file" accept=".csv,text/csv" onChange={uploadCsv} disabled={uploading} style={{display:'none'}}/></label>{status&&<p style={{fontWeight:800}}>{status}</p>}</div>
 <div className="dashSection"><h3 id="students">Student management</h3><table className="table"><thead><tr><th>Student</th><th>Phone</th><th>Payment</th><th>Status</th><th>Action</th></tr></thead><tbody><tr><td colSpan={5} style={{textAlign:'center',color:'#8290a3'}}>No registered students yet</td></tr></tbody></table></div></section></main>}
