"use client";
import * as Dialog from "@radix-ui/react-dialog";
import {useState,useRef,type ReactNode} from "react";
export function useDialogController(){
 const [open,setOpen]=useState(false),returnFocus=useRef<HTMLElement|null>(null);
 function show(){returnFocus.current=document.activeElement instanceof HTMLElement?document.activeElement:null;setOpen(true)}
 function close(){setOpen(false)}
 return {open,show,close,setOpen,returnFocus};
}
export function AppDialog({controller,title,children,className="",dismissOnOutside=false,onDismiss}:{controller:ReturnType<typeof useDialogController>;title:string;children:ReactNode;className?:string;dismissOnOutside?:boolean;onDismiss?:()=>void}){
 return <Dialog.Root open={controller.open} onOpenChange={controller.setOpen}><Dialog.Portal><Dialog.Overlay className="bc-dialog-overlay"/><Dialog.Content className={"bc-dialog-content bc-app-dialog "+className} aria-describedby={undefined} onPointerDownOutside={e=>{if(!dismissOnOutside)e.preventDefault()}} onCloseAutoFocus={e=>{e.preventDefault();onDismiss?.();const target=controller.returnFocus.current;if(target?.isConnected)target.focus({preventScroll:true})}}><Dialog.Title className="bc-sr-only">{title}</Dialog.Title>{children}</Dialog.Content></Dialog.Portal></Dialog.Root>
}
