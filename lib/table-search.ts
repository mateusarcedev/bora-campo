export const normalizeSearch=(s:string)=>s.normalize("NFD").replace(/[\u0300-\u036f]/g,"").toLocaleLowerCase("pt-BR").trim();
export function matchesSearch(values:(string|number|null|undefined)[],query:string){const text=normalizeSearch(values.map(v=>v??"").join(" "));return normalizeSearch(query).split(/\s+/).every(token=>text.includes(token))}
export function compareValues(a:string|number|undefined,b:string|number|undefined){if(typeof a==="number"&&typeof b==="number")return a-b;return new Intl.Collator("pt-BR",{numeric:true,sensitivity:"base"}).compare(String(a??""),String(b??""))}
