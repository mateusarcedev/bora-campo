"use client";
import * as Popover from "@radix-ui/react-popover";
import {DayPicker} from "react-day-picker";
import {ptBR} from "react-day-picker/locale";
import {IconCalendar,IconChevronDown} from "@tabler/icons-react";
import {useCallback,useEffect,useState} from "react";
import {today,validDate} from "@/lib/agenda";
type Props={name?:string;className?:string;value?:string;defaultValue?:string;onValueChange?:(value:string)=>void;min?:string;max?:string;required?:boolean;disabled?:boolean;"aria-label"?:string};
const local=(s:string)=>{const [y,m,d]=s.split("-").map(Number);return new Date(y,m-1,d,12)};
const iso=(d:Date)=>[String(d.getFullYear()).padStart(4,"0"),String(d.getMonth()+1).padStart(2,"0"),String(d.getDate()).padStart(2,"0")].join("-");
export function FieldDate({name,className,value,defaultValue,onValueChange,min,max,required,disabled,"aria-label":ariaLabel}:Props){
 const initial=defaultValue??today(),[stored,setStored]=useState(initial),[open,setOpen]=useState(false),[trigger,setTrigger]=useState<HTMLButtonElement|null>(null);
 const ref=useCallback((node:HTMLButtonElement|null)=>setTrigger(node),[]),current=value??stored,selected=validDate(current)?local(current):undefined;
 useEffect(()=>{if(value===undefined)setStored(initial)},[initial,value]);
 useEffect(()=>{if(!trigger||value!==undefined)return;const form=trigger.closest("form");const reset=()=>{setStored(initial);setOpen(false)};form?.addEventListener("reset",reset);return()=>form?.removeEventListener("reset",reset)},[trigger,initial,value]);
 function choose(day:Date|undefined){if(!day)return;const next=iso(day);if((min&&next<min)||(max&&next>max))return;if(value===undefined)setStored(next);onValueChange?.(next);setOpen(false)}
 const bounds=[...(min?[{before:local(min)}]:[]),...(max?[{after:local(max)}]:[])];
 return <Popover.Root open={open} onOpenChange={setOpen}>{name&&<input type="hidden" name={name} value={current} disabled={disabled}/>}<Popover.Trigger ref={ref} type="button" disabled={disabled} aria-label={ariaLabel} aria-required={required||undefined} className={["bc-date-trigger",className].filter(Boolean).join(" ")}><IconCalendar size={17}/><span>{selected?current.split("-").reverse().join("/"):"Selecionar data"}</span><IconChevronDown size={15}/></Popover.Trigger><Popover.Portal container={trigger?.closest("dialog")??undefined}><Popover.Content className="bc-date-content" sideOffset={6} align="start" collisionPadding={12} sticky="always" aria-label="Selecionar data" onOpenAutoFocus={e=>e.preventDefault()}><div className="bc-date-scroll"><DayPicker mode="single" required selected={selected} onSelect={choose} defaultMonth={selected??local(today())} today={local(today())} locale={ptBR} weekStartsOn={0} disabled={bounds} startMonth={min?local(min):undefined} endMonth={max?local(max):undefined} autoFocus/></div><div className="bc-date-footer"><button type="button" className="bc-btn bc-btn--outline" disabled={!!((min&&today()<min)||(max&&today()>max))} onClick={()=>choose(local(today()))}>Hoje</button><button type="button" className="bc-btn bc-btn--outline" onClick={()=>setOpen(false)}>Fechar</button></div></Popover.Content></Popover.Portal></Popover.Root>
}
