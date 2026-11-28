"use server";
import {createClient} from "@/lib/supabase/server";
import {redirect,notFound} from "next/navigation";
export async function cancelRequest(id:string){if(!/^[0-9a-f-]{36}$/i.test(id))notFound();const supabase=await createClient();const {data:{user}}=await supabase.auth.getUser();if(!user)redirect("/entrar?next=%2Fsolicitacoes");const {error}=await supabase.rpc("resolve_arena_request",{p_request:id,p_decision:"cancelled"});redirect("/solicitacoes?"+new URLSearchParams({[error?"erro":"mensagem"]:error?"Não foi possível cancelar.":"Solicitação cancelada."}))}
