# Roadmap de lançamento V2

## M01 — Gestão real de serviços
- M01.1 catálogo privado por arena: persistência, CRUD criação/edição/ativação, RLS, validação servidor, UI responsiva. Sem publicação pública nesta etapa.
- M01.2 professores, turmas, ocorrências e agenda única: implementado com criação transacional, série finita (até 181 dias), conflitos de espaço e professor na mesma arena e cancelamento individual. Testes SQL de recorrência, atomicidade e isolamento passaram. Edição/renovação de série e QA autenticado pendentes.
- M01.3 alunos, responsáveis, matrícula particular, capacidade, presença por ocorrência e mensalidades por competência implementados. Preço histórico congelado no cadastro; geração manual e baixa manual, sem rateio automático. Teste SQL de capacidade, snapshot, presença, idempotência e isolamento aprovado. Cancelamento de matrícula, reajuste e edição de cadastro ainda pendentes; QA autenticado e LGPD operacional pendentes.
- M01.4 convênios TotalPass/Wellhub: configuração por arena e serviço, matrícula por origem sem mensalidade particular, conferência manual por ocorrência e registro de autor/data. Sem integração ou repasse externo. Testes SQL de elegibilidade, isolamento e separação financeira passaram; QA autenticado pendente.

## M02 — Página pública e reservas
M02: publicação opt-in por serviço/turma, disponibilidade real por data (locação de uma hora, até 30 dias), pedidos autenticados de reserva/matrícula/experimental/lista de espera, fila do proprietário e aprovação transacional. Cliente acompanha e cancela pedidos pendentes; cancelamento na agenda sincroniza status. Limites básicos por conta; sem pagamento ou matrícula automáticos. Pendente QA autenticado, proteção antispam complementar, notificações, políticas comerciais de cancelamento e publicação de funcionalidades na landing.
## M03 — Planos e assinaturas
M03.1 catálogo comercial versionado, assinatura piloto por arena, teste Pro único de 720 horas por arena iniciado pelo proprietário, cálculo de expiração/entitlements no banco, preferência não vinculante, tela Meu plano, quotas iniciais em triggers. Enforcement desativado por padrão; revisão de cobertura e concorrência antes de ativar. M03.2 AbacatePay v2 sandbox: checkout, reconciliação e webhooks, sem cobranças reais até homologação e confirmação de elegibilidade. M03.3a ledger financeiro com clientes/checkout/assinaturas/faturas/pagamentos e caixa de eventos segregados por ambiente; produção bloqueada, constraints de deduplicação e integridade, histórico de faturas no painel. M03.3b processamento transacional de eventos autenticados, reconciliação, ciclo de assinatura, inadimplência, cancelamento, cupons e gestão de usuários pendentes. Pendente integração real, credenciais de sandbox, QA e ativação comercial.
## M04 — Super Admin
M04.1: RBAC privado, super_admin e support_readonly, painel /admin com métricas reais, busca/paginação de arenas e assinaturas, notas de suporte auditadas. Sem concessão automática de privilégio; provisionamento explícito necessário. Testes SQL de autorização/revogação e auditoria aprovados. Pendente gestão de assinaturas com gateway, cupons, permissões multiusuário, edição administrativa, homologação autenticada.
## M05 — Onboarding e comunicação
M05.1 checklist de configuração da primeira arena baseado em dados reais. E-mails transacionais, SMTP, recuperação homologada e avisos ainda pendentes.
## M06 — Segurança e QA
RLS, testes autenticados entre tenants, backups, monitoramento, LGPD, QA visual e acessibilidade. Validar planos de infraestrutura comerciais.
## M07 — Comercial
Domínio, termos, privacidade, faturamento fiscal, piloto, programa fundadores.
Design transversal: docs/UI-MOTION.md e Doop. Não anunciar como concluído o que estiver apenas na demo.

## Prioridade revisada — produto antes de pagamentos
Congelar integração financeira e enforcement comercial até conclusão dos fluxos operacionais, UI, onboarding e homologação. Não criar novas cobranças ou credenciais. UI-11: DatePicker compartilhado, Popover e Dialog do catálogo; validar no navegador. Próximos: edição de alunos e ciclo de matrícula, turmas, multiusuário, QA e documentação.

M01.3 complemento: busca por nome/responsável e edição de cadastro do aluno, com RLS e atualização restrita aos campos de contato e nome. Testes de isolamento e imutabilidade do vínculo passaram. Matrícula, reajuste e renovação de turma ainda pendentes.

UX-01 complemento: modal compartilhado AppDialog (Radix), migrados 4 modais da agenda/demo, editor de ensino da demo, contato da arena e catálogo real. Fechamento por Escape, foco restaurado, clique externo não descarta formulário por padrão; calendário com rolagem interna e rodapé fixo. Validação de interação pendente. Gateway permanece congelado.

UX-02a: dashboard activity chart (Recharts) and shared module palette (cmdk), accessible data table fallback and loading skeleton. Counts by start date in Manaus, last seven days; real query bounded to 1000 records and fails visibly if truncated. Demo derives from in-memory entries and classes. No payment or schema changes. Next: tables and detailed mobile QA; Motion/Storybook remain pending.

UX-02.2: TanStack Table compartilhado nas listas reais de alunos, turmas e solicitações, e demo de alunos/turmas. Busca normalizada, ordenação, filtros locais, paginação 10/20/50, menus Radix contextuais para navegação, ações de escrita explícitas preservadas. Paginação local sobre registros carregados; solicitações mantêm limite de 100 e consulta por status. Não altera banco nem pagamentos. QA autenticado/mobile e paginação de servidor em volumes grandes pendentes.

UX-03: Motion.dev integrado ao React com MotionConfig reducedMotion=user, transições de feedback, revelação de detalhes da turma e chevron de navegação, indicador de envio sem atraso artificial. Tokens semânticos compartilhados com CSS; overlays preservam Radix e não se anima tabela/agenda a cada filtro ou navegação. Sem gateway ou banco. QA visual, mobile e reduced motion pendentes de evidência.

UX-04: mobile agenda por dia/espaço no painel e na demo, com registros e acesso à criação manual; tabelas TanStack em lista responsiva sem duplicar formulários, controle de ordenação móvel e alvos de toque ampliados. Mantém a grade desktop, valores e validações originais. Testes mobile em CI e regressão de Nova turma; nenhuma alteração financeira.
