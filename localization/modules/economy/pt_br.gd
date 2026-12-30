extends RefCounted
## Textos do módulo economy em português do Brasil (DEV-027A §4.3). Regras: localization/modules/README.md.

const TEXTS := {
	"economy.ledger.investor_capital": "Capital do investidor",
	"economy.ledger.sponsor_income": "Patrocínio",
	"economy.ledger.broadcast_income": "Receita de transmissão",
	"economy.ledger.facility_purchase": "Compra de instalação",
	"economy.ledger.facility_maintenance": "Manutenção de instalações",
	"economy.ledger.facility_sale": "Venda de instalação",
	"economy.ledger.facility_cancel_refund": "Devolução por obra cancelada",
	"economy.ledger.salary_capped": "Salários de engenharia, fabricação e operação esportiva",
	"economy.ledger.salary_driver": "Salários de pilotos",
	"economy.ledger.salary_other": "Salários dos demais departamentos",
	"economy.ledger.development": "Desenvolvimento",
	"economy.ledger.marketing": "Marketing",
	"economy.ledger.loan_disbursement": "Empréstimo recebido",
	"economy.ledger.loan_installment": "Parcela de empréstimo",
	"economy.ledger.loan_prepayment": "Quitação antecipada de empréstimo",
	"economy.ledger.loan_interest": "Juros de empréstimos",
	"economy.ledger.contract_termination": "Multas de rescisão de contratos",
	"economy.ledger.transfer_fee": "Multas pagas por transferência",
	"economy.ledger.transfer_income": "Multas recebidas por transferência",
	"economy.ledger.academy_fee": "Mensalidades da academia",

	"economy.stage.alert": "Em atraso: há contas vencidas. Elas são pagas sozinhas, da mais antiga para a mais nova, quando houver caixa.",
	"economy.stage.crisis": "Crise financeira: há contas vencidas há 90 dias ou mais. Desenvolvimento, marketing e obras voluntários estão bloqueados.",
	"economy.stage.insolvent": "Insolvência: há contas vencidas há 120 dias ou mais.",

	"economy.career_ended": "A equipe não pagou as dívidas a tempo e a carreira terminou. Você ainda pode consultar e salvar os dados.",

	"economy.reason.financial_crisis": "A equipe está em crise financeira. Este gasto volta quando as contas vencidas forem pagas.",
	"economy.reason.below_minimum_principal": "O valor é menor que o empréstimo mínimo.",
	"economy.reason.term_not_available": "Este prazo não está disponível.",
	"economy.reason.loan_limit_reached": "A equipe já tem o máximo de empréstimos ativos.",
	"economy.reason.debt_limit_exceeded": "O empréstimo passa do limite de dívida da equipe.",
	"economy.reason.insufficient_free_cash": "O caixa livre não cobre este valor.",
	"economy.reason.overdue_installments": "Este empréstimo tem parcela vencida. Dá para quitar depois que ela for paga.",
	"economy.reason.loan_already_repaid": "Este empréstimo já foi quitado.",
	"economy.reason.cap_margin_exceeded": "A margem do teto de gastos não cobre este valor.",
	"economy.reason.principal_too_large": "O valor é alto demais para ser calculado.",
	"economy.reason.unknown_loan": "Este empréstimo não foi encontrado.",
}
