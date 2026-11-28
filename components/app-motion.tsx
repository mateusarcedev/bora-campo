"use client";
import {motion,MotionConfig,useReducedMotion,AnimatePresence} from "motion/react";
import type {ReactNode} from "react";
import {motionTransition} from "@/lib/motion-tokens";
export function AppMotion({children}:{children:ReactNode}){
 return <MotionConfig reducedMotion="user" transition={motionTransition(false)}>{children}</MotionConfig>
}
// No exit animation for live regions: stale feedback is removed immediately.
export function InlineFeedback({message,error=false}:{message?:string;error?:boolean}){
 const reduced=useReducedMotion();
 if(!message)return null;
 return <motion.p key={message} className={error?"demo-error":"bc-info"} role={error?"alert":"status"} initial={reduced?false:{opacity:.7,y:3}} animate={{opacity:1,y:0}} transition={motionTransition(reduced,"feedback")}>{message}</motion.p>
}
// Only animate newly disclosed content; never remount a form or a route to animate it.
export function RevealedSection({children,className,id}:{children:ReactNode;className?:string;id?:string}){
 const reduced=useReducedMotion();
 return <motion.section id={id} className={className} initial={reduced?false:{opacity:.8,y:4}} animate={{opacity:1,y:0}} transition={motionTransition(reduced)}>{children}</motion.section>
}
export function DisclosureChevron({open}:{open:boolean}){
 const reduced=useReducedMotion();
 return <motion.svg aria-hidden="true" width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="1.8" strokeLinecap="round" strokeLinejoin="round" initial={false} animate={{rotate:open?180:0}} transition={motionTransition(reduced,"feedback")}><path d="m6 9 6 6 6-6"/></motion.svg>
}
export function PendingIndicator({pending}:{pending:boolean}){
 const reduced=useReducedMotion();
 return <span className="bc-pending-slot" aria-hidden="true"><AnimatePresence initial={false}>{pending&&<motion.span key="pending" className="bc-pending-dot" initial={reduced?false:{opacity:0}} animate={{opacity:1}} exit={{opacity:0}} transition={motionTransition(reduced,"feedback")}/>}</AnimatePresence></span>
}
