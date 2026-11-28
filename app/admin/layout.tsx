import Link from "next/link";
import type {ReactNode} from "react";
import {requirePlatformAdmin} from "@/lib/platform-admin";
import {Brand,Icon} from "@/components/ui";
import {logout} from "@/app/auth/actions";
export const metadata={robots:{index:false,follow:false}};
export const dynamic="force-dynamic";
export default async function Layout({children}:{children:ReactNode}){const {role}=await requirePlatformAdmin();return <div className="admin-shell owner-shell"><aside className="admin-sidebar owner-sidebar"><Brand href="/admin"/><div className="owner-workspace"><Icon name="shield"/><div><small>Plataforma</small><strong>{role==="super_admin"?"Super Admin":"Suporte · leitura"}</strong></div></div><nav className="owner-nav-group"><Link href="/admin" className="admin-active"><Icon name="chart"/>Visão geral</Link><Link href="/admin#arenas"><Icon name="field"/>Arenas e assinaturas</Link><Link href="/admin#financeiro"><Icon name="wallet"/>Financeiro</Link>{role==="super_admin"&&<Link href="/admin#auditoria"><Icon name="shield"/>Auditoria</Link>}</nav><div className="owner-account"><Link href="/painel" className="owner-external">Painel da arena →</Link><form action={logout}><button className="bc-btn bc-btn--outline">Sair</button></form></div></aside><main className="admin-main owner-main">{children}</main></div>}
