# Roadmap de lançamento V2

## M01 — Gestão real de serviços
- M01.1 catálogo privado por arena: persistência, CRUD criação/edição/ativação, RLS, validação servidor, UI responsiva. Sem publicação pública nesta etapa.
- M01.2 professores, turmas, ocorrências e agenda única: implementado com criação transacional, série finita (até 181 dias), conflitos de espaço e professor na mesma arena e cancelamento individual. Testes SQL de recorrência, atomicidade e isolamento passaram. Edição/renovação de série e QA autenticado pendentes.
- M01.3 alunos, responsáveis, matrícula particular, capacidade, presença por ocorrência e mensalidades por competência implementados. Preço histórico congelado no cadastro; geração manual e baixa manual, sem rateio automático. Teste SQL de capacidade, snapshot, presença, idempotência e isolamento aprovado. Cancelamento de matrícula, reajuste e edição de cadastro ainda pendentes; QA autenticado e LGPD operacional pendentes.
- M01.4 convênios TotalPass/Wellhub: configuração por arena e serviço, matrícula por origem sem mensalidade particular, conferência manual por ocorrência e registro de autor/data. Sem integração ou repasse externo. Testes SQL de elegibilidade, isolamento e separação financeira passaram; QA autenticado pendente.

## M02 — Página pública e reservas
M02: publicação opt-in por serviço/turma, disponibilidade real por data (locação de uma hora, até 30 dias), pedidos autenticados de reserva/matrícula/experimental/lista de espera, fila do proprietário e aprovação transacional. Cliente acompanha e cancela pedidos pendentes; cancelamento na agenda sincroniza status. Limites básicos por conta; sem pagamento ou matrícula automáticos. Pendente QA autenticado, proteção antispam complementar, notificações, políticas comerciais de cancelamento e publicação de funcionalidades na landing.
## M03 — Planos e assinaturas
Free/Essencial 59,90/Pro 99,90/Premium 149,90 planejado; 30 dias de trial server-side, quotas e entitlements. Selecionar gateway em sandbox depois de verificar CNPJ e tarifas. Webhooks autenticados e idempotentes; nenhum gateway ativo nem cobrança real até homologação.
## M04 — Super Admin
RBAC não baseado em metadata editável, gestão clientes/assinaturas, auditoria, métricas e suporte.
## M05 — Onboarding e comunicação
E-mails, SMTP, recuperação, onboarding assistido e avisos.
## M06 — Segurança e QA
RLS, testes autenticados entre tenants, backups, monitoramento, LGPD, QA visual e acessibilidade. Validar planos de infraestrutura comerciais.
## M07 — Comercial
Domínio, termos, privacidade, faturamento fiscal, piloto, programa fundadores.
Design transversal: docs/UI-MOTION.md e Doop. Não anunciar como concluído o que estiver apenas na demo.
