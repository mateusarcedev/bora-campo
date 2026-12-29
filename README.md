# BoraCampo — Sistema

Marketplace de arenas esportivas, reservas e gestão operacional.

## Arquitetura

- Next.js (App Router), TypeScript e Tailwind CSS.
- Supabase: PostgreSQL, Auth, Storage e RLS para isolamento por arena.
- Deploy na Vercel (https://bora-campo.vercel.app), independente da landing page.
- Landing: https://github.com/mateusarcedev/bora-campo-landing

## Escopo

Marketplace de arenas, página pública, painel da arena (agenda, serviços, turmas, alunos, mensalidades, convênios manuais, pedidos públicos), teste de 30 dias e administração da plataforma. Demonstração em /demo com dados fictícios.

## Desenvolvimento

Node.js 22. `npm install`, `npm test`, `npm run typecheck`, `npm run build`.

Nunca versionar credenciais ou chaves secretas. A prevenção de reservas sobrepostas é garantida no banco (restrição de exclusão `calendar_no_overlap`), não apenas na interface.

## Autenticação (M03)

Supabase Auth SSR com cookies, chave publicável, verificação de identidade no servidor e RLS. Rotas: /entrar, /cadastro, /recuperar-senha, /redefinir-senha, /painel. O painel verifica o usuário em cada página e ação e consulta arenas pelo owner_id; o perfil é salvo com o ID verificado. Jogadores continuam sem login no marketplace.

Configuração necessária em Supabase Auth URL Configuration: Site URL https://bora-campo.vercel.app; Redirect URLs https://bora-campo.vercel.app/auth/callback e https://bora-campo.vercel.app/auth/callback?flow=recovery. Confirmação e recuperação via PKCE exigem abrir e-mail no mesmo navegador. Nenhuma chave privilegiada é necessária. SMTP e entrega real de mensagens precisam de validação antes do lançamento. Não autorize usuários por metadados editáveis.

M03: cadastro de perfil e listagem de arenas próprias. Cadastro de arenas e campos será M04. Testes E2E autenticados e lockfile pendentes.

## Gestão de arenas (M04)

Proprietário: /painel/arenas. Cadastro e edição, campos ativos/inativos, faixas semanais em R$/hora, endereço e telefone comercial públicos, publicação e despublicação, galeria com bucket privado arena-photos. Fotos JPEG/PNG/WebP até 2 MiB (máximo 8 via UI); links assinados de 5 minutos. O acesso ao banco e Storage usa o JWT do usuário e RLS. Publicação exige contato válido e, na aplicação, campos ativos com preço. Faixas semanais representam funcionamento, não disponibilidade real. Reserva online e agenda ainda não habilitadas. Alteração de faixa: remover e cadastrar nova. Controle de planos, validação E2E, quotas no banco e publicação transacional serão refinados antes do MVP.

## M05 Agenda

/painel/agenda: dia, semana por campo, filtros, horários configurados, reservas manuais, bloqueios, cancelamento e pagamento. Manaus UTC-4; atualização periódica a cada 30 segundos sem interromper formulários. Reservas públicas e Realtime nativo pendentes. Ações verificam o proprietário e usam RLS; exclusão PostgreSQL protege conflitos. A referência visual é design/doop/ZscOBpX2nd.html e LKoQ9ia95S.html.

## Assinaturas: o que está ativo

Situação conferida no código em 2026-12-29:

- **No sistema:** catálogo de planos, tela "Meu plano", início do teste Pro de 30 dias, registro de interesse em um plano e expiração calculada na consulta.
- **Desligado por padrão:** aplicação dos limites do plano (`enforcement_enabled`).
- **Não conectado:** `lib/billing/abacatepay.ts` (checkout sandbox e verificação de webhook) tem teste unitário, mas nenhuma rota da aplicação o utiliza. Não há cobrança nem ativação de plano pago.
- **Preços no banco e na landing (provisórios):** Essencial R$ 59,90/mês, Pro R$ 99,90/mês e Premium R$ 149,90/mês (planejado).

## Diretório de arenas externas

Tabela external_arenas separada de arenas/courts/calendar_entries. Não cria usuário, agenda, reserva, preço de disponibilidade ou vínculo com o BoraCampo. Importação de candidatos começa com pending_review; publicar somente após verificar fonte, funcionamento, endereço/Place ID e direitos de reutilização. Campos de fonte e coleta são internos; RLS expõe somente aprovados não vinculados. Sem escritas pelo cliente. Quando um proprietário adere, verificar identidade e vincular linked_arena_id para remover a duplicata do diretório. Google Maps URLs (sem chave e sem API de busca/armazenamento); link de contato somente quando confirmado. Sem foto ou preço fictícios. O ZIP de design contém dados fictícios e não deve alimentar o catálogo. Importar o levantamento real quando o arquivo estiver acessível.

## Arenas próximas

Geolocalização do navegador, mediante ação voluntária; se já autorizada, consulta automaticamente. Posição do jogador fica apenas no estado da página, sem armazenamento persistente ou envio ao servidor. Haversine, até 3 resultados com coordenadas, respeitando filtros. Coordenadas externas não verificadas independentemente. Proprietários podem cadastrar coordenadas comerciais opcionais. Teste: node --experimental-strip-types tests/geo.test.mjs.
