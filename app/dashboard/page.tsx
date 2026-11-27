'use client';

import Link from 'next/link';
import { useEffect, useState } from 'react';
import { LayoutDashboard,BookOpen,Clock3,BrainCircuit,Bookmark,MessageCircle,LogOut,GraduationCap } from 'lucide-react';
import { isSupabaseConfigured, supabase } from '@/lib/supabase';

export default function Dashboard(){
 const [name,setName]=useState('Student');
 const [paid,setPaid]=useState(false);
 const [checking,setChecking]=useState(true);

 useEffect(()=>{async function guard(){if(!isSupabaseConfigured){window.location.href='/login';return}const {data}=await supabase.auth.getSession();if(!data.session){window.location.href='/login';return}const user=data.session.user;setName(user.user_metadata?.full_name||user.email?.split('@')[0]||'Student');const profile=await supabase.from('profiles').select('is_paid').eq('id',user.id).maybeSingle();setPaid(profile.data?.is_paid===true);setChecking(false)}guard()},[]);

 async function logout(){await supabase.auth.signOut();window.location.href='/login'}
 if(checking)return <main className="authPage"><p>Checking your account...</p></main>;

 return <main className="dashboard"><aside className="sidebar"><Link className="brand" href="/"><span className="logo"><GraduationCap/></span><span><b>FREEDOM MINDSET</b><small>STUDENT PORTAL</small></span></Link><nav className="sideLinks"><Link className="active" href="/dashboard"><LayoutDashboard/> Overview</Link><Link href="/questions"><BookOpen/> Past Questions</Link><a href="#"><Clock3/> CBT Exams</a><a href="#"><BrainCircuit/> AI Practice</a><a href="#"><Bookmark/> Bookmarks</a><a href="#"><MessageCircle/> Support</a><button onClick={logout} style={{border:0,color:'inherit',background:'transparent',textAlign:'left',padding:'12px',cursor:'pointer'}}><LogOut/> Logout</button></nav></aside><section className="dashMain"><div className="dashTop"><div><p style={{margin:'0 0 5px',color:'#8290a3',fontSize:13}}>JAMB 2027 Preparation</p><h1>Welcome back, {name} 👋</h1></div><span className={paid?'badge success':'badge'}>{paid?'Payment confirmed':'Payment pending'}</span></div><div className="dashCards"><div className="dashCard"><span>Questions Attempted</span><b>0</b></div><div className="dashCard"><span>Exams Completed</span><b>0</b></div><div className="dashCard"><span>Average Score</span><b>0%</b></div><div className="dashCard"><span>Learning Progress</span><b>0%</b></div></div><div className="dashSection"><h3>Get started</h3><div className="actionGrid"><Link href={paid?'\/questions':'\/payment'}><BookOpen/> Past Questions</Link><Link href={paid?'#':'\/payment'}><Clock3/> Start CBT Exam</Link><Link href={paid?'#':'\/payment'}><BrainCircuit/> AI Practice</Link><Link href={paid?'#':'\/payment'}><Bookmark/> My Bookmarks</Link></div></div><div className="dashSection"><h3>Recent results</h3><table className="table"><thead><tr><th>Examination</th><th>Date</th><th>Score</th><th>Status</th></tr></thead><tbody><tr><td>UTME Mock Examination</td><td>—</td><td>—</td><td><span className="badge">No attempts yet</span></td></tr></tbody></table></div></section></main>;
}
