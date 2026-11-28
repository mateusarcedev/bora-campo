import Link from "next/link";
import {redirect} from "next/navigation";
import {createClient} from "@/lib/supabase/server";
import {PublicHeader,PublicFooter} from "@/components/public-shell";
import {PageFeedback} from "@/components/arena-selector";
import {SubmitButton} from "@/components/submit-button";
import {kindLabel,statusLabel} from "@/lib/public-requests";
import {localDay,time} from "@/lib/agenda";
import {serviceMoney} from "@/lib/services";
import {cancelRequest} from "./actions";
export const metadata={robots:{index:false,follow:false}};
export default async function Page({searchParams}:{searchParams:Promise<{mensagem?:string;erro?:string}>}){const q=await searchParams,supabase=await createClient(),{data:{user}}=await supabase.auth.getUser();if(!user)redirect("/entrar?next=%2Fsolicitacoes");const {data,error}=await supabase.from("arena_requests").select("id,arena_id,kind,status,starts_at,price_cents,created_at,arenas(name,slug)").eq("customer_id",user.id).order("created_at",{ascending:false}).limit(100);
 return <div className="discovery-shell"><PublicHeader/><main className="bc-wrap bc-section"><h1 className="bc-title">Minhas solicitações</h1><p className="bc-copy">Acompanhe os pedidos enviados. Reservas só estão confirmadas após aprovação; matrículas dependem do contato da arena.</p><PageFeedback message={q.mensagem} error={q.erro}/>{error?<p className="bc-info" role="alert">Não foi possível consultar seus pedidos.</p>:data?.length?<div className="public-services-list">{data.map(r=>{const a=Array.isArray(r.arenas)?r.arenas[0]:r.arenas;return <article className="public-service-row" key={r.id}><div className="public-service-heading"><div><h3>{kindLabel(r.kind)} · {a?.name??"Arena"}</h3><p className="bc-copy">Enviado em {localDay(r.created_at)} · {time(r.created_at)}</p></div><strong>{statusLabel(r.status)}</strong></div>{r.starts_at&&<p>{localDay(r.starts_at)} · {time(r.starts_at)} · {serviceMoney(r.price_cents??0)}</p>}<div className="demo-actions">{a?.slug&&<Link href={"/arena/"+a.slug} className="auth-link">Ver arena</Link>}{r.status==="pending"&&<form action={cancelRequest.bind(null,r.id)}><SubmitButton outline label="Cancelar solicitação"/></form>}</div></article>})}</div>:<p className="bc-info">Nenhuma solicitação registrada. <Link href="/" className="auth-link">Explorar arenas</Link></p>}</main><PublicFooter/></div>}
