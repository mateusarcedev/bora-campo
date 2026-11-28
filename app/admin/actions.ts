"use server";
import {requirePlatformAdmin} from "@/lib/platform-admin";
import {redirect,notFound} from "next/navigation";
import {revalidatePath} from "next/cache";
export async function saveSupportNote(arena:string,form:FormData){const {supabase,role}=await requirePlatformAdmin();if(role!=="super_admin"||!/^[0-9a-f-]{36}$/i.test(arena))notFound();const note=String(form.get("note")??"").trim();const {error}=note.length<5||note.length>500?{error:true}:await supabase.rpc("platform_support_note",{p_arena:arena,p_note:note});revalidatePath("/admin");redirect("/admin?"+new URLSearchParams({[error?"erro":"mensagem"]:error?"Não foi possível registrar a nota.":"Nota de suporte registrada."})+"#arenas")}
