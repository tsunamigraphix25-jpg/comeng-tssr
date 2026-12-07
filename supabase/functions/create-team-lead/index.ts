import { createClient } from "https://esm.sh/@supabase/supabase-js@2";
const cors={ "Access-Control-Allow-Origin":"*", "Access-Control-Allow-Headers":"authorization, x-client-info, apikey, content-type", "Access-Control-Allow-Methods":"POST, OPTIONS" };
Deno.serve(async(req)=>{
 if(req.method==="OPTIONS") return new Response("ok",{headers:cors});
 const json=(body:unknown,status=200)=>new Response(JSON.stringify(body),{status,headers:{...cors,"Content-Type":"application/json"}});
 try{
  if(req.method!=="POST") return json({error:"Method not allowed"},405);
  const auth=req.headers.get("Authorization");
  if(!auth?.startsWith("Bearer ")) return json({error:"Authentication required"},401);
  const url=Deno.env.get("SUPABASE_URL")!, anon=Deno.env.get("SUPABASE_ANON_KEY")!, service=Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!;
  const caller=createClient(url,anon,{global:{headers:{Authorization:auth}}});
  const {data:{user},error:userError}=await caller.auth.getUser();
  if(userError||!user) return json({error:"Invalid session"},401);
  const admin=createClient(url,service);
  const {data:master,error:masterError}=await admin.from("profiles").select("role,active").eq("id",user.id).single();
  if(masterError||!master?.active||master.role!=="master_admin") return json({error:"Only active Master Admins can create Team Lead accounts"},403);
  const body=await req.json();
  const full_name=typeof body.full_name==="string"?body.full_name.trim():"";
  const email=typeof body.email==="string"?body.email.trim().toLowerCase():"";
  const password=typeof body.password==="string"?body.password:"";
  const team_id=typeof body.team_id==="string"?body.team_id:"";
  if(full_name.length<2||full_name.length>120) return json({error:"Enter a valid full name"},400);
  if(!/^[^\s@]+@[^\s@]+\.[^\s@]+$/.test(email)||email.length>254) return json({error:"Enter a valid email address"},400);
  if(password.length<12||password.length>128) return json({error:"Password must be between 12 and 128 characters"},400);
  if(!team_id) return json({error:"Select an existing team"},400);
  const {data:team,error:teamError}=await admin.from("teams").select("id,active").eq("id",team_id).single();
  if(teamError||!team?.active) return json({error:"The selected team does not exist or is inactive"},400);
  const {data:existing}=await admin.from("profiles").select("id").ilike("email",email).maybeSingle();
  if(existing) return json({error:"A profile already exists for this email address"},409);
  const {data:created,error:createError}=await admin.auth.admin.createUser({email,password,email_confirm:true,user_metadata:{full_name}});
  if(createError||!created.user) return json({error:createError?.message||"Could not create Auth account"},400);
  const {error:profileError}=await admin.from("profiles").insert({id:created.user.id,full_name,email,role:"team_lead",team_id,active:true});
  if(profileError){await admin.auth.admin.deleteUser(created.user.id);return json({error:"Profile setup failed; Auth account rolled back. "+profileError.message},500);}
  await admin.from("audit_events").insert({actor_id:user.id,event_type:"team_lead_created",details:{team_lead_id:created.user.id,email,team_id}});
  return json({success:true,message:"Team Lead account created. Give the login credentials to the Team Lead securely.",user_id:created.user.id});
 }catch(e){return json({error:e instanceof Error?e.message:"Unexpected server error"},500);}
});
