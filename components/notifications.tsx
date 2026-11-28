"use client";
import {useEffect,useRef} from "react";
import {toast,Toaster} from "sonner";
export function Notifications(){return <Toaster position="bottom-right" closeButton toastOptions={{className:"bc-toast",duration:4500}}/>}
export function FeedbackToast({message,error}:{message?:string;error?:string}){const last=useRef("");useEffect(()=>{const value=error||message;if(!value){last.current="";return}const id=(error?"error:":"success:")+value;if(last.current===id)return;last.current=id;if(error)toast.error(value.slice(0,200),{id});else toast.success(value.slice(0,200),{id})},[message,error]);return null}
