// Seconds (Motion) and milliseconds (CSS) share the same semantic durations.
export const motionDuration={feedback:.12,state:.18,overlay:.22} as const;
export const motionEase=[.2,.8,.2,1] as const;
export function motionTransition(reduced:boolean|null,duration:keyof typeof motionDuration="state"){
 return {duration:reduced?0:motionDuration[duration],ease:motionEase};
}
