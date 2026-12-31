extends RefCounted
## Textos do módulo economy em inglês (DEV-027A §4.3). Regras: localization/modules/README.md.

const TEXTS := {
	"economy.ledger.investor_capital": "Investor capital",
	"economy.ledger.sponsor_income": "Sponsorship",
	"economy.ledger.broadcast_income": "Broadcast income",
	"economy.ledger.facility_purchase": "Facility purchase",
	"economy.ledger.facility_maintenance": "Facility maintenance",
	"economy.ledger.facility_sale": "Facility sale",
	"economy.ledger.facility_cancel_refund": "Refund for cancelled construction",
	"economy.ledger.salary_capped": "Engineering, manufacturing and sporting operations salaries",
	"economy.ledger.salary_driver": "Driver salaries",
	"economy.ledger.salary_other": "Other department salaries",
	"economy.ledger.development": "Development",
	"economy.ledger.marketing": "Marketing",
	"economy.ledger.loan_disbursement": "Loan received",
	"economy.ledger.loan_installment": "Loan installment",
	"economy.ledger.loan_prepayment": "Early loan repayment",
	"economy.ledger.loan_interest": "Loan interest",
	"economy.ledger.contract_termination": "Contract termination fees",
	"economy.ledger.transfer_fee": "Transfer fees paid",
	"economy.ledger.transfer_income": "Transfer fees received",
	"economy.ledger.academy_fee": "Academy fees",

	"economy.stage.alert": "Overdue: there are unpaid bills. They are paid automatically, oldest first, as soon as there is cash.",
	"economy.stage.crisis": "Financial crisis: there are bills 90 or more days overdue. Voluntary development, marketing and construction are blocked.",
	"economy.stage.insolvent": "Insolvency: there are bills 120 or more days overdue.",

	"economy.career_ended": "The team did not pay its debts in time and the career has ended. You can still view and save the data.",

	"economy.reason.financial_crisis": "The team is in financial crisis. This spending returns once the overdue bills are paid.",
	"economy.reason.below_minimum_principal": "The amount is below the minimum loan.",
	"economy.reason.term_not_available": "This term is not available.",
	"economy.reason.loan_limit_reached": "The team already has the maximum number of active loans.",
	"economy.reason.debt_limit_exceeded": "The loan exceeds the team's debt limit.",
	"economy.reason.insufficient_free_cash": "The free cash does not cover this amount.",
	"economy.reason.overdue_installments": "This loan has an overdue installment. You can repay it once that is paid.",
	"economy.reason.loan_already_repaid": "This loan has already been paid off.",
	"economy.reason.cap_margin_exceeded": "The cost cap margin does not cover this amount.",
	"economy.reason.principal_too_large": "The amount is too high to be calculated.",
	"economy.reason.unknown_loan": "This loan was not found.",
}
