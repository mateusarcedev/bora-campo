import {notFound} from "next/navigation";
import {requireOwner} from "@/lib/auth";
export async function requirePlatformAdmin(){const {supabase,user}=await requireOwner();const {data,error}=await supabase.rpc("platform_role");if(error||!["super_admin","support_readonly"].includes(data))notFound();return {supabase,user,role:data as "super_admin"|"support_readonly"}}
