"use server";
import {ownedArena,uuid} from "@/lib/owner-arena";
import {redirect,notFound} from "next/navigation";
import {revalidatePath} from "next/cache";
function done(arena:string,message:string,error=false):never{revalidatePath("/painel/meu-plano");redirect("/painel/meu-plano?"+new URLSearchParams({arena,[error?"erro":"mensagem"]:message}))}
export async function startTrial(arena:string){const {supabase}=await ownedArena(arena);const {error}=await supabase.rpc("start_arena_trial",{p_arena:arena});done(arena,error?"Não foi possível iniciar. O teste pode já ter sido utilizado.":"Teste Pro iniciado por 30 dias. Nenhuma cobrança será realizada.",!!error)}
export async function selectPlan(arena:string,price:string){const {supabase}=await ownedArena(arena);if(!uuid(price))notFound();const {error}=await supabase.rpc("select_arena_plan",{p_arena:arena,p_price:price});done(arena,error?"Não foi possível registrar a preferência.":"Preferência registrada. Não é uma contratação e não gera cobrança.",!!error)}
