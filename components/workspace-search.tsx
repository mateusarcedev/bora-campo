"use client";
import {Command} from "cmdk";
import {useEffect} from "react";
import {useRouter} from "next/navigation";
import {IconSearch,IconArrowRight} from "@tabler/icons-react";
import {AppDialog,useDialogController} from "@/components/app-dialog";
import {Icon} from "@/components/ui";
import type {WorkspaceGroup,WorkspaceItem} from "@/components/workspace-navigation";
const normalize=(s:string)=>s.normalize("NFD").replace(/[\u0300-\u036f]/g,"").toLowerCase();
export function WorkspaceSearch({groups,onSelect}:{groups:WorkspaceGroup[];onSelect?:(id:string)=>void}){
 const dialog=useDialogController(),router=useRouter();
 useEffect(()=>{function key(e:KeyboardEvent){if(e.key.toLowerCase()==="k"&&(e.ctrlKey||e.metaKey)&&!e.altKey){if(document.querySelector('[role="dialog"][data-state="open"]'))return;e.preventDefault();dialog.show()}}window.addEventListener("keydown",key);return()=>window.removeEventListener("keydown",key)},[dialog]);
 function choose(item:WorkspaceItem){dialog.close();if(item.href)router.push(item.href);else onSelect?.(item.id)}
 return <><button type="button" className="workspace-search-trigger" onClick={dialog.show} aria-haspopup="dialog" aria-keyshortcuts="Control+K Meta+K"><IconSearch size={17}/><span>Buscar módulos</span><kbd>Ctrl K</kbd></button><AppDialog controller={dialog} title="Buscar módulos" className="workspace-command" dismissOnOutside><Command label="Navegação rápida" filter={(value,search)=>normalize(value).includes(normalize(search))?1:0}><div className="command-input-row"><IconSearch size={20}/><Command.Input placeholder="Buscar módulo..." autoFocus aria-label="Buscar módulo"/><button className="command-escape" type="button" onClick={dialog.close}>Esc</button></div><Command.List><Command.Empty>Nenhum módulo encontrado.</Command.Empty>{groups.map(g=>{const items=g.items.filter(i=>!i.disabled&&(!!i.href||!!onSelect));return items.length?<Command.Group key={g.title} heading={g.title}>{items.map(i=><Command.Item key={i.id} value={i.label+" "+g.title} onSelect={()=>choose(i)}><Icon name={i.icon}/><span>{i.label}</span><IconArrowRight size={15}/></Command.Item>)}</Command.Group>:null})}</Command.List><div className="command-footer"><span>↑ ↓ Navegar</span><span>Enter Abrir</span><span>Esc Fechar</span></div></Command></AppDialog></>
}
