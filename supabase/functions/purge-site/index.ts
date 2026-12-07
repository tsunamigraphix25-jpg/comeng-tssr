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
  const userClient=createClient(url,anon,{global:{headers:{Authorization:auth}}});
  const {data:{user},error:userError}=await userClient.auth.getUser();
  if(userError||!user) return json({error:"Invalid session"},401);
  const admin=createClient(url,service);
  const {data:profile,error:profileError}=await admin.from("profiles").select("role,active").eq("id",user.id).single();
  if(profileError||!profile?.active||profile.role!=="master_admin") return json({error:"Only active Master Admins can permanently delete TSSRs"},403);
  const {site_id,confirmation_code}=await req.json();
  if(typeof site_id!=="string"||typeof confirmation_code!=="string") return json({error:"Site ID and confirmation code are required"},400);
  const {data:site,error:siteError}=await admin.from("sites").select("id,site_code,deleted_at").eq("id",site_id).single();
  if(siteError||!site||!site.deleted_at) return json({error:"Archive the site before permanently deleting it"},400);
  if(site.site_code.toUpperCase()!==confirmation_code.trim().toUpperCase()) return json({error:"The site code does not match"},400);
  const paths:string[]=[];
  async function walk(prefix:string){
   let offset=0;
   while(true){
    const {data,error}=await admin.storage.from("site-evidence").list(prefix,{limit:100,offset});
    if(error) throw error;
    if(!data?.length) break;
    for(const item of data){
     const path=prefix?prefix+"/"+item.name:item.name;
     if(item.id===null){await walk(path);}else{paths.push(path);}
    }
    if(data.length<100) break;
    offset+=100;
   }
  }
  await walk(site_id);
  for(let i=0;i<paths.length;i+=100){
   const {error}=await admin.storage.from("site-evidence").remove(paths.slice(i,i+100));
   if(error) throw error;
  }
  const {error:auditError}=await admin.from("audit_events").insert({site_id:null,actor_id:user.id,event_type:"site_permanently_deleted",details:{site_id:site.id,site_code:site.site_code,evidence_objects_deleted:paths.length,external_google_drive_workbook:"Not deleted by this action; handle according to project retention policy."}});
  if(auditError) throw auditError;
  const {error:deleteError}=await admin.from("sites").delete().eq("id",site_id);
  if(deleteError) throw deleteError;
  return json({success:true,deleted_files:paths.length});
 }catch(e){return json({error:e instanceof Error?e.message:"Unexpected deletion error"},500);}
});
