export type Entitlements={status:string;effective_plan:string;enforcement_enabled:boolean;trial_started_at:string|null;trial_ends_at:string|null;period_ends_at:string|null;max_spaces:number|null;max_students:number;max_admins:number;spaces_used:number;students_used:number;admins_used:number;operations:boolean;teaching:boolean;advanced_teaching:boolean;benefits:boolean};
export const billingStatus=(s:string)=>({pilot:"Acesso piloto",trialing:"Em período de teste",trial_expired:"Teste encerrado",free:"Gratuito",active:"Ativa",period_expired:"Período encerrado",past_due:"Pagamento pendente",cancelled:"Cancelada"} as Record<string,string>)[s]??s;
export const periodLabel=(s:string)=>s==="annual"?"Anual":"Mensal";
export const planMoney=(v:number)=>new Intl.NumberFormat("pt-BR",{style:"currency",currency:"BRL"}).format(v/100);
export function trialDays(end:string|null,now=Date.now()){if(!end)return 0;return Math.max(0,Math.ceil((Date.parse(end)-now)/86400000))}
