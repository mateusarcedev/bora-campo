import {redirect} from "next/navigation";
import {createClient} from "@/lib/supabase/server";
export const APP_ORIGIN="https://app.boracampo.xyz";
export async function requireOwner(){
 const supabase=await createClient();
 const {data:{user},error}=await supabase.auth.getUser();
 if(error||!user) redirect("/entrar");
 return {supabase,user};
}
