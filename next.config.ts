import type {NextConfig} from "next";
const config:NextConfig={poweredByHeader:false,experimental:{serverActions:{bodySizeLimit:"3mb"}},
 // O endereço antigo redireciona para o domínio próprio: o cookie de login precisa nascer no mesmo host do link de e-mail.
 async redirects(){return [{source:"/:path*",has:[{type:"host",value:"bora-campo.vercel.app"}],destination:"https://app.boracampo.xyz/:path*",permanent:false}]}};
export default config;
