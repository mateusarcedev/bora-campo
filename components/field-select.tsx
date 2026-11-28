"use client";
import * as Select from "@radix-ui/react-select";
import {Children,isValidElement,useCallback,useEffect,useState,type ReactNode,type ReactElement} from "react";
type Option={value:string;label:string;disabled:boolean};
type OptionProps={value?:string|number;disabled?:boolean;children?:ReactNode};
function textOf(node:ReactNode):string{return Children.toArray(node).map(n=>typeof n==="string"||typeof n==="number"?String(n):isValidElement(n)?textOf((n.props as OptionProps).children):"").join("")}
function optionsOf(nodes:ReactNode):Option[]{return Children.toArray(nodes).flatMap(n=>{if(!isValidElement(n))return [];const el=n as ReactElement<OptionProps>;if(el.type==="option"){const label=textOf(el.props.children);return [{value:String(el.props.value??label),label,disabled:!!el.props.disabled}]}return optionsOf(el.props.children)})}
type Props={children:ReactNode;name?:string;id?:string;className?:string;defaultValue?:string|number;value?:string|number;onValueChange?:(v:string)=>void;required?:boolean;disabled?:boolean;"aria-label"?:string;"aria-labelledby"?:string};
export function FieldSelect({children,name,id,className,defaultValue,value,onValueChange,required,disabled,"aria-label":ariaLabel,"aria-labelledby":ariaLabelledBy}:Props){
 const options=optionsOf(children),initial=String(defaultValue??options.find(o=>!o.disabled)?.value??"");
 const [stored,setStored]=useState(initial),[trigger,setTrigger]=useState<HTMLButtonElement|null>(null);
 const ref=useCallback((node:HTMLButtonElement|null)=>setTrigger(node),[]);
 const chosen=value===undefined?stored:String(value),selected=options.find(o=>o.value===chosen),fallback=options.find(o=>!o.disabled);
 const current=selected?chosen:fallback?.value??"";
 const encoded=(s:string)=>"v:"+s;
 const change=(next:string)=>{if(!next.startsWith("v:"))return;const decoded=next.slice(2);if(value===undefined)setStored(decoded);onValueChange?.(decoded)};
 useEffect(()=>{if(!trigger||value!==undefined)return;const form=trigger.closest("form");const reset=()=>setStored(initial);form?.addEventListener("reset",reset);return()=>form?.removeEventListener("reset",reset)},[trigger,value,initial]);
 useEffect(()=>{if(value===undefined)setStored(initial)},[initial,value]);
 const inactive=!!disabled||!options.length;
 const dialog=trigger?.closest("dialog");
 return <Select.Root value={options.length?encoded(current):""} onValueChange={change} disabled={inactive} required={required}>
 {name&&<input type="hidden" name={name} value={current} disabled={inactive}/>}
 <Select.Trigger ref={ref} id={id} aria-label={ariaLabel} aria-labelledby={ariaLabelledBy} aria-required={required||undefined} className={["bc-select-trigger",className].filter(Boolean).join(" ")}>
 <Select.Value placeholder="Nenhuma opção disponível"/><Select.Icon asChild><svg aria-hidden="true" width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="1.8" strokeLinecap="round" strokeLinejoin="round"><path d="m6 9 6 6 6-6"/></svg></Select.Icon></Select.Trigger>
 <Select.Portal container={dialog??undefined}><Select.Content position="popper" sideOffset={5} collisionPadding={10} align="start" className="bc-select-content"><Select.ScrollUpButton className="bc-select-scroll">⌃</Select.ScrollUpButton><Select.Viewport className="bc-select-viewport">{options.map(o=><Select.Item key={o.value} value={encoded(o.value)} disabled={o.disabled} className="bc-select-item" textValue={o.label}><Select.ItemText>{o.label}</Select.ItemText><Select.ItemIndicator className="bc-select-check"><svg aria-hidden="true" width="15" height="15" viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="2" strokeLinecap="round" strokeLinejoin="round"><path d="m5 12 4 4L19 6"/></svg></Select.ItemIndicator></Select.Item>)}</Select.Viewport><Select.ScrollDownButton className="bc-select-scroll">⌄</Select.ScrollDownButton></Select.Content></Select.Portal></Select.Root>
}
