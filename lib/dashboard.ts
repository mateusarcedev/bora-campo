export type ActivityDay={date:string;label:string;reservations:number;classes:number};
export function activityDays(end:string,entries:{date:string;kind:"reservation"|"class"}[]):ActivityDay[]{
 const days=Array.from({length:7},(_,i)=>{const d=new Date(end+"T12:00:00Z");d.setUTCDate(d.getUTCDate()-6+i);const date=d.toISOString().slice(0,10);return {date,label:date.slice(8)+"/"+date.slice(5,7),reservations:0,classes:0}});
 for(const e of entries){const day=days.find(d=>d.date===e.date);if(day){if(e.kind==="reservation")day.reservations++;else day.classes++}}
 return days;
}
