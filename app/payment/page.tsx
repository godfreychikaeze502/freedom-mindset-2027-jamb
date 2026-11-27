'use client';

import { useState } from 'react';
import Link from 'next/link';
import { isSupabaseConfigured, supabase } from '@/lib/supabase';

export default function Payment(){
 const [loading,setLoading]=useState(false);

 async function pay(){
  setLoading(true);
  if(!isSupabaseConfigured){alert('Payment setup is not configured yet');setLoading(false);return}
  const {data}=await supabase.auth.getSession();
  const session=data.session;
  if(!session){window.location.href='/login';return}
  const user=await supabase.auth.getUser();
  const email=user.data.user?.email||session.user.email;
  const name=user.data.user?.user_metadata?.full_name||'';
  const res=await fetch('/api/paystack/initialize',{method:'POST',headers:{'Content-Type':'application/json',Authorization:`Bearer ${session.access_token}`},body:JSON.stringify({email,name})});
  const dataResult=await res.json();
  if(dataResult.authorization_url)window.location.href=dataResult.authorization_url;
  else alert(dataResult.error||'Payment setup is not configured yet');
  setLoading(false);
 }

 return <main className="authPage"><div className="paymentCard"><Link href="/dashboard" style={{color:'#1649c7',fontWeight:800}}>← Back to dashboard</Link><h1>Activate full access</h1><p>Pay once to unlock past questions, CBT exams and all premium learning materials.</p><div className="payAmount"><small>One-time access fee</small><b>₦1,000</b></div><div style={{border:'1px solid #dce4ef',borderRadius:12,padding:20,marginBottom:16}}><h3 style={{marginTop:0,color:'#0b1f4d'}}>Direct bank transfer</h3><p style={{margin:'6px 0',fontSize:14}}><strong>Bank:</strong> OPAY</p><p style={{margin:'6px 0',fontSize:14}}><strong>Account number:</strong> 8162960528</p><p style={{margin:'14px 0 0',fontSize:12,color:'#8290a3'}}>After transfer, keep your bank confirmation and contact support to verify the payment. Payment screenshots do not activate access automatically.</p></div><button onClick={pay} className="btn gold full" disabled={loading}>{loading?'Preparing secure payment...':'Pay ₦1,000 with Paystack'}</button><p style={{textAlign:'center',fontSize:12,color:'#8290a3'}}>Online payments are securely processed and automatically verified by Paystack.</p></div></main>;
}
