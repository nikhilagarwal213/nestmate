/* NestMate backend connection (Supabase). Loads the signed-in user and the shared data before the app starts. */
window.NMSB={url:"https://pgkuzbrcsuwbdffpzopy.supabase.co",key:"sb_publishable_p1IsGWBXCtFtFtXG1d2xpQ_e9nu30B0"};
NMSB.assemble=function(local){const SB=NMSB,o={};for(const k in local)if(!SB.SHARED.includes(k))o[k]=local[k];o.pk=1;o.rvs=o.rvs||1;o.saved=o.saved||[];o.cmp=o.cmp||[];o.area=o.area||"";o.me=o.me||"Student (you)";o.state=o.state||"";o.city=o.city||"";
 const g={};for(const key in SB.rows){const i=key.indexOf("|"),c=key.slice(0,i),id=key.slice(i+1);if(!SB.SHARED.includes(c))continue;(g[c]=g[c]||[]).push([id,JSON.parse(SB.rows[key])])}
 SB.SHARED.forEach(c=>{const L=g[c]||[];if(SB.ARR.includes(c)){const a=L.map(x=>x[1]);a.sort((x,y)=>(+x.id||0)-(+y.id||0));if(c=="ann")a.reverse();o[c]=a}else if(SB.OBJ.includes(c)){const m={};L.forEach(([id,v])=>m[id]=v);o[c]=m}else{const r=L.find(x=>x[0]=="_");if(r)o[c]=r[1];else if(["delp","delr","log"].includes(c))o[c]=[]}});
 if(window.__NM_USER__&&window.__NM_USER__.role=="student")o.me=window.__NM_USER__.name+" (you)";
 return o};
NMSB.rowsOf=function(P){const SB=NMSB,R={};SB.SHARED.forEach(c=>{const v=P[c];if(v==null)return;if(SB.ARR.includes(c))v.forEach(x=>{if(x&&x.id!=null)R[c+"|"+x.id]=JSON.stringify(x)});else if(SB.OBJ.includes(c))Object.keys(v).forEach(k=>R[c+"|"+k]=JSON.stringify(v[k]));else R[c+"|_"]=JSON.stringify(v)});return R};
NMSB.token=async function(){const SB=NMSB;let s=SB.ses;if(!s)return null;if(s.expires_at*1000<Date.now()+60000){const r=await fetch(SB.url+"/auth/v1/token?grant_type=refresh_token",{method:"POST",headers:{apikey:SB.key,"Content-Type":"application/json"},body:JSON.stringify({refresh_token:s.refresh_token})});if(!r.ok){SB.drop();return null}SB.keep(await r.json());s=SB.ses}return s.access_token};
NMSB.api=async function(m,path,body,extra){const SB=NMSB,t=await SB.token();const r=await fetch(SB.url+path,{method:m,headers:Object.assign({apikey:SB.key,Authorization:"Bearer "+(t||SB.key),"Content-Type":"application/json"},extra||{}),body:body?JSON.stringify(body):undefined});const tx=await r.text();let j=null;try{j=tx?JSON.parse(tx):null}catch(e){}if(!r.ok)throw Object.assign(new Error((j&&(j.msg||j.message||j.error_description))||("Error "+r.status)),{status:r.status});return j};
NMSB.busy=0;NMSB.lastLocal=0;
NMSB.ADMIN=["set","ann","blk","cats","team"];
NMSB.push=async function(P){const SB=NMSB;SB.lastLocal=Date.now();if(!SB.ses){return "anon"}
 const R=SB.rowsOf(P),up=[],del={};if(!SB.admin)for(const k in R){const c=k.slice(0,k.indexOf("|"));if(SB.ADMIN.includes(c))delete R[k]}for(const k in R)if(SB.rows[k]!==R[k]){const i=k.indexOf("|");up.push({collection:k.slice(0,i),id:k.slice(i+1),data:JSON.parse(R[k])})}
 for(const k in SB.rows){const i=k.indexOf("|"),c=k.slice(0,i);if(!SB.admin&&SB.ADMIN.includes(c))continue;if(SB.SHARED.includes(c)&&!(k in R)&&!(["delp","delr","log"].includes(c))){(del[c]=del[c]||[]).push(k.slice(i+1))}}
 if(!up.length&&!Object.keys(del).length)return "same";
 SB.busy++;try{
  if(up.length)await SB.api("POST","/rest/v1/records?on_conflict=collection,id",up,{Prefer:"resolution=merge-duplicates,return=minimal"});
  for(const c in del)await SB.api("DELETE","/rest/v1/records?collection=eq."+c+"&id=in.("+del[c].map(x=>'"'+String(x).replace(/"/g,'')+'"').join(",")+")",null,{Prefer:"return=minimal"});
  up.forEach(r=>SB.rows[r.collection+"|"+r.id]=JSON.stringify(r.data));for(const c in del)del[c].forEach(id=>delete SB.rows[c+"|"+id]);
  return "ok"}finally{SB.busy--}};
NMSB.pull=async function(){const SB=NMSB;const rows=await SB.api("GET","/rest/v1/records?select=collection,id,data&order=collection,id&limit=5000");const n={};rows.forEach(r=>n[r.collection+"|"+r.id]=JSON.stringify(r.data));
 let ch=Object.keys(n).length!=Object.keys(SB.rows).length;if(!ch)for(const k in n)if(SB.rows[k]!==n[k]){ch=true;break}
 if(ch){SB.rows=n;if(rows.some(r=>r.collection=="meta"))window.__NM_FRESH__=false}return ch};
NMSB.signIn=async function(email,password){const SB=NMSB;const s=await SB.api("POST","/auth/v1/token?grant_type=password",{email,password});SB.keep(s);return SB.profile()};
NMSB.signUp=async function(name,email,password,role){const SB=NMSB;const r=await SB.api("POST","/auth/v1/signup",{email,password,data:{name,role}});if(r&&r.access_token){SB.keep(r);return SB.profile()}const s=await SB.api("POST","/auth/v1/token?grant_type=password",{email,password});SB.keep(s);return SB.profile()};
NMSB.otpSend=function(email,data){return NMSB.api("POST","/auth/v1/otp",Object.assign({email,create_user:!!data},data?{data}:{}))};
NMSB.otpCheck=async function(email,token){NMSB.keep(await NMSB.api("POST","/auth/v1/verify",{type:"email",email,token}));return NMSB.profile()};
NMSB.profile=async function(){const SB=NMSB;const p=(await SB.api("GET","/rest/v1/profiles?select=*&id=eq."+SB.ses.user.id))[0];if(!p)throw new Error("Profile not found");SB.admin=p.role=="admin";return{name:p.name||p.email,email:p.email,role:p.role,uid:p.id,oid:"u_"+p.id.slice(0,8)}};
NMSB.signOut=function(){const SB=NMSB;const s=SB.ses;SB.drop();SB.admin=false;if(s)fetch(SB.url+"/auth/v1/logout",{method:"POST",headers:{apikey:SB.key,Authorization:"Bearer "+s.access_token}}).catch(()=>{})};

(function(){
const SB=window.NMSB;
const SHARED=SB.SHARED=["pgs","reviews","delp","delr","bookings","cp","msgs","cm","liv","log","ann","set","blk","cats","team"];
const ARR=SB.ARR=["pgs","reviews","bookings","cp","msgs","cm","ann"],OBJ=SB.OBJ=["liv"];
function xhr(m,path,body,tok){const x=new XMLHttpRequest();x.open(m,SB.url+path,false);x.setRequestHeader("apikey",SB.key);x.setRequestHeader("Authorization","Bearer "+(tok||SB.key));x.setRequestHeader("Content-Type","application/json");x.send(body?JSON.stringify(body):null);if(x.status>=300)throw new Error(x.status+" "+x.responseText);return x.responseText?JSON.parse(x.responseText):null}
SB.xhr=xhr;
SB.keep=s=>{s.expires_at=s.expires_at||Math.floor(Date.now()/1000)+(s.expires_in||3600);SB.ses=s;try{localStorage.setItem("nm_sb",JSON.stringify(s))}catch(e){}};
SB.drop=()=>{SB.ses=null;try{localStorage.removeItem("nm_sb")}catch(e){}};
/* Demo logins: no password and no server. Everything stays in this browser under its own key. */
const dh=(location.hash.match(/^#demo-(student|owner|admin)$/)||[])[1];
if(dh){try{localStorage.setItem("nm_demo",dh)}catch(e){}SB.demo=dh;history.replaceState(null,"","#"+dh)}else{try{SB.demo=localStorage.getItem("nm_demo")||""}catch(e){SB.demo=""}}
if(!["student","owner","admin"].includes(SB.demo))SB.demo="";
if(SB.demo){SB.ok=false;const N={student:"Demo Student",owner:"Demo Owner",admin:"Demo Admin"};window.__NM_USER__={name:N[SB.demo],email:SB.demo+"@demo.nestmate",role:SB.demo,uid:"demo-"+SB.demo,oid:SB.demo=="owner"?"o1":"demo"};
 try{const d=JSON.parse(localStorage.getItem("nm_demo_data")||"null");if(d){(d.cm||[]).forEach(c=>{if(c.media)c.media=c.media.filter(m=>!String(m.u).startsWith("blob:"))});window.__NM_STATE__=d}}catch(e){}
 if(!window.__NM_STATE__)window.__NM_FRESH__=true;return}
let ses=null;try{ses=JSON.parse(localStorage.getItem("nm_sb")||"null")}catch(e){}
SB.ok=true;
try{
 if(ses&&ses.expires_at*1000<Date.now()+60000){try{SB.keep(xhr("POST","/auth/v1/token?grant_type=refresh_token",{refresh_token:ses.refresh_token}));ses=SB.ses}catch(e){SB.drop();ses=null}}else if(ses)SB.ses=ses;
 if(ses){try{const p=xhr("GET","/rest/v1/profiles?select=*&id=eq."+ses.user.id,null,ses.access_token)[0];if(p){window.__NM_USER__={name:p.name||p.email,email:p.email,role:p.role,uid:p.id,oid:"u_"+p.id.slice(0,8)};SB.admin=p.role=="admin"}}catch(e){}}
 let rows=[],from=0;for(;;){const x=new XMLHttpRequest();x.open("GET",SB.url+"/rest/v1/records?select=collection,id,data&order=collection,id",false);x.setRequestHeader("apikey",SB.key);x.setRequestHeader("Authorization","Bearer "+(ses?ses.access_token:SB.key));x.setRequestHeader("Range",from+"-"+(from+999));x.send();if(x.status>=300)throw new Error(x.status);const r=JSON.parse(x.responseText);rows=rows.concat(r);if(r.length<1000)break;from+=1000}
 SB.rows={};rows.forEach(r=>SB.rows[r.collection+"|"+r.id]=JSON.stringify(r.data));
 if(!rows.some(r=>r.collection=="meta"))window.__NM_FRESH__=true;
 else{let local={};try{local=JSON.parse(localStorage.getItem("nmb")||"null")||{}}catch(e){}
  window.__NM_STATE__=SB.assemble(local)}
}catch(e){SB.ok=false;console.warn("NestMate server unreachable",e)}
})();
