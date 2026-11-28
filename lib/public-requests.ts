export type PublicService={id:string;name:string;sport:string;service_type:string;billing_type:string;price_cents:number;description:string};
export type PublicClass={id:string;service_id:string;name:string;level:string;weekdays:number[];starts_at:string;ends_at:string;first_date:string;last_date:string;vacancies:number};
export type PublicSlot={court_id:string;starts_at:string;ends_at:string;price_cents:number};
export type PublicSnapshot={online_requests:boolean;services:PublicService[];classes:PublicClass[];benefits:{provider:string;conditions:string;service_id:string}[];slots:PublicSlot[]};
export const kindLabel=(v:string)=>({reservation:"Reserva",enrollment:"Matrícula",trial:"Aula experimental",waitlist:"Lista de espera"} as Record<string,string>)[v]??v;
export const statusLabel=(v:string)=>({pending:"Pendente",confirmed:"Confirmada",contacted:"Contato realizado",declined:"Recusada",cancelled:"Cancelada"} as Record<string,string>)[v]??v;
export const safeNext=(v:string)=>/^\/arena\/[a-z0-9]+(?:-[a-z0-9]+)*$/.test(v)||v==="/solicitacoes"?v:"/painel";
