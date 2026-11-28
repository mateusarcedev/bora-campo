import type {Metadata} from "next";
import type {ReactNode} from "react";
import Link from "next/link";
import {Brand,Icon} from "@/components/ui";
import {AccountMenu} from "@/components/account-menu";
import {requireOwner} from "@/lib/auth";
import {AdminNav} from "@/components/admin-nav";
import {WorkspaceIdentity} from "@/components/workspace-ui";
export const metadata:Metadata={robots:{index:false,follow:false,googleBot:{index:false,follow:false}}};
export const dynamic="force-dynamic";
export default async function Layout({children}:{children:ReactNode}){const {supabase,user}=await requireOwner();const [{data},{data:role}]=await Promise.all([supabase.from("arenas").select("name").eq("owner_id",user.id).order("name").limit(2),supabase.rpc("platform_role")]);
return <div className="admin-shell owner-shell"><a className="owner-skip" href="#owner-main">Pular para conteúdo</a><aside className="admin-sidebar owner-sidebar"><div className="owner-brand-row"><Brand/><span className="owner-workspace-label">GESTÃO</span></div><WorkspaceIdentity label="Seu espaço de trabalho" name={data?.length===1?data[0].name:data?.length&&data.length>1?"Minhas arenas":"Minha operação"}/><AdminNav/><div className="owner-account"><Link className="owner-external" href="/"><Icon name="link"/>Ver marketplace</Link><AccountMenu email={user.email??""} admin={role==="super_admin"||role==="support_readonly"}/><p className="owner-account-note">Acesso piloto · cobrança em preparação.</p></div></aside><main id="owner-main" tabIndex={-1} className="admin-main owner-main">{children}</main></div>}
