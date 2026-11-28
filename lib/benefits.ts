export const benefitProviders=[{id:"totalpass",name:"TotalPass"},{id:"wellhub",name:"Wellhub"}] as const;
export const originLabel=(origin:string)=>benefitProviders.find(p=>p.id===origin)?.name??"Particular";
export const isProvider=(origin:string)=>benefitProviders.some(p=>p.id===origin);
