"use client";
import {PendingIndicator} from "@/components/app-motion";
import {useFormStatus} from "react-dom";
export function SubmitButton({label,disabled=false,outline=false}:{label:string;disabled?:boolean;outline?:boolean}){const {pending}=useFormStatus();return <button className={"bc-btn"+(outline?" bc-btn--outline":"")} disabled={disabled||pending} aria-busy={pending}><span className="bc-submit-text"><span aria-hidden="true" className="bc-submit-width">{label}</span><span className="bc-submit-live">{pending?"Salvando…":label}</span></span><PendingIndicator pending={pending}/></button>}
