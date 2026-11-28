import {createHmac,timingSafeEqual} from "node:crypto";

const BASE="https://api.abacatepay.com/v2";
export type SandboxCheckoutInput={externalId:string;productId:string;customerId:string;amountCents:number;returnUrl:string;completionUrl:string;methods:("CARD"|"PIX")[]};
export type SandboxCheckout={id:string;url:string;externalId:string;amount:number;status:string;devMode:true};
const object=(v:unknown):Record<string,unknown>=>v!==null&&typeof v==="object"&&!Array.isArray(v)?v as Record<string,unknown>:{};
function eq(a:string,b:string){const x=Buffer.from(a),y=Buffer.from(b);return x.length===y.length&&timingSafeEqual(x,y)}
function trustedCheckoutUrl(value:unknown){if(typeof value!=="string")throw new Error("Invalid checkout URL");const u=new URL(value);if(u.protocol!=="https:"||u.hostname!=="app.abacatepay.com"||u.port||u.username||u.password)throw new Error("Invalid checkout URL");return u.toString()}
export function verifyWebhook(raw:Buffer,receivedSecret:string,signature:string,secret:string,publicSigningKey:string){
 if(secret.length<32||!publicSigningKey||raw.length>262144||!eq(receivedSecret,secret))return false;
 return eq(createHmac("sha256",publicSigningKey).update(raw).digest("base64"),signature);
}
export function parseSandboxCheckout(payload:unknown,input:SandboxCheckoutInput):SandboxCheckout{
 const r=object(payload),d=object(r.data);
 if(r.success!==true||r.error||d.devMode!==true||d.externalId!==input.externalId||d.amount!==input.amountCents||typeof d.id!=="string"||!d.id.startsWith("bill_")||d.customerId!==input.customerId||!Array.isArray(d.items)||d.items.length!==1||object(d.items[0]).id!==input.productId||object(d.items[0]).quantity!==1||typeof d.status!=="string"||!["PENDING","PAID"].includes(d.status))throw new Error("Unexpected sandbox checkout response");
 return {id:d.id,url:trustedCheckoutUrl(d.url),externalId:input.externalId,amount:input.amountCents,status:d.status,devMode:true};
}
// Not imported by any public route. Explicit sandbox-only use after product mapping is verified.
export async function createSandboxCheckout(input:SandboxCheckoutInput,apiKey:string,transport:typeof fetch=fetch){
 if(!/^abc_dev_[A-Za-z0-9_-]+$/.test(apiKey))throw new Error("Sandbox API key required");
 if(!/^[A-Za-z0-9_-]{8,128}$/.test(input.externalId)||!input.productId.startsWith("prod_")||!input.customerId.startsWith("cust_")||!Number.isSafeInteger(input.amountCents)||input.amountCents<100||!input.methods.length||input.methods.some(m=>m!=="CARD"&&m!=="PIX"))throw new Error("Invalid sandbox input");
 for(const url of [input.returnUrl,input.completionUrl]){const u=new URL(url);if(u.protocol!=="https:"||u.username||u.password)throw new Error("HTTPS callback required")}
 const res=await transport(BASE+"/subscriptions/create",{method:"POST",headers:{Authorization:"Bearer "+apiKey,"Content-Type":"application/json"},body:JSON.stringify({items:[{id:input.productId,quantity:1}],customerId:input.customerId,externalId:input.externalId,returnUrl:input.returnUrl,completionUrl:input.completionUrl,methods:input.methods}),redirect:"error",cache:"no-store",signal:AbortSignal.timeout(10000)});
 if(!res.ok)throw new Error("Sandbox checkout failed: HTTP "+res.status);
 return parseSandboxCheckout(await res.json(),input);
}
