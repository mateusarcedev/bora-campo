"use server";
import {createClient} from "@/lib/supabase/server";
import {redirect,notFound} from "next/navigation";
import {revalidatePath} from "next/cache";
import {validDate} from "@/lib/agenda";
const uuid=(s:string)=>/^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/i.test(s);
export async function submitRequest(arena:string,slug:string,day:string,kind:string,target:string,form:FormData){
 if(!uuid(arena)||!/^([a-z0-9]+-)*[a-z0-9]+$/.test(slug)||!validDate(day))notFound();
 const path="/arena/"+slug,done=(message:string,error=false):never=>{revalidatePath(path);redirect(path+"?"+new URLSearchParams({dia:day,[error?"erro":"mensagem"]:message})+"#solicitar")};
 const supabase=await createClient(),{data:{user}}=await supabase.auth.getUser();
 if(!user)redirect("/entrar?next="+encodeURIComponent(path));
 if(!form.has("consent"))done("Autorize o compartilhamento do contato com a arena.",true);
 const name=String(form.get("name")??"").trim(),phone=String(form.get("phone")??"").replace(/\D/g,"");
 let start:string|null=null;
 if(kind==="reservation"){const parts=String(form.get("slot")??"").split("|");target=parts[0];start=parts[1]??null;if(!start||!Number.isFinite(Date.parse(start)))done("Escolha um horário disponível.",true)}
 else if(kind==="class"){kind=String(form.get("intent")??"enrollment");if(!["enrollment","trial","waitlist"].includes(kind))done("Escolha o tipo de solicitação.",true)}
 else notFound();
 if(!uuid(target)||name.length<2||name.length>120||!/^\d{10,13}$/.test(phone))done("Confira seu nome e telefone.",true);
 const {error}=await supabase.rpc("submit_arena_request",{p_arena:arena,p_kind:kind,p_target:target,p_start:start,p_name:name,p_phone:phone});
 if(error)done(error.code==="23505"?"Você já possui uma solicitação pendente para esta opção.":error.code==="42501"?"Confirme seu e-mail antes de solicitar.":error.message.includes("limit")?"Limite de solicitações atingido. Tente mais tarde.":"Não foi possível enviar. Confira a disponibilidade e tente novamente.",true);
 done("Solicitação enviada. A arena entrará em contato; nenhuma cobrança ou reserva automática foi realizada.");
}
