# calculadora.gd
# Motor de cálculo financeiro puro
# Sem dependência de UI — apenas funções matemáticas

class_name Calculadora
extends RefCounted

# ─── ESTRUTURA DE RESULTADO DE INVESTIMENTO ───────────────────────────────────
class ResultadoInvestimento:
	var capital_inicial: float = 0.0
	var depositos_mensais_total: float = 0.0
	var depositos_extras_total: float = 0.0
	var total_investido: float = 0.0
	var valor_bruto: float = 0.0
	var juros_brutos: float = 0.0
	var imposto_pago: float = 0.0
	var lucro_liquido: float = 0.0
	var valor_liquido: float = 0.0
	var valor_real: float = 0.0
	var rendimento_diario: float = 0.0
	var rendimento_semanal: float = 0.0
	var rendimento_mensal: float = 0.0
	var rendimento_anual: float = 0.0
	var evolucao_mensal: Array = []  # Array de {mes, capital, juros, total, liquido, real}
	var evolucao_anual: Array = []   # Resumo anual

# ─── ESTRUTURA DE RESULTADO DE EMPRÉSTIMO ─────────────────────────────────────
class ResultadoEmprestimo:
	var prestacao_mensal: float = 0.0
	var total_pago: float = 0.0
	var juros_pagos: float = 0.0
	var valor_emprestimo: float = 0.0
	var entrada_inicial: float = 0.0
	var custo_total_com_entrada: float = 0.0

class ResultadoComparacao:
	var cenario_a_custo: float = 0.0       # Pagar a pronto
	var cenario_b_patrimonio_final: float = 0.0  # Investir + empréstimo
	var cenario_b_custo_emprestimo: float = 0.0
	var diferenca: float = 0.0
	var compensa_investir: bool = false
	var descricao: String = ""

# ─── INVESTIMENTO COM JUROS COMPOSTOS ─────────────────────────────────────────
static func calcular_investimento(
	capital_inicial: float,
	contribuicao_mensal: float,
	taxa_anual: float,           # Em percentagem, ex: 8.0
	meses: int,
	taxa_imposto: float,         # Em percentagem, ex: 28.0
	taxa_inflacao: float,        # Em percentagem anual, ex: 2.5
	depositos_extras: Array      # Array de {mes: int, valor: float}
) -> ResultadoInvestimento:

	var res = ResultadoInvestimento.new()
	var taxa_mensal = (taxa_anual / 100.0) / 12.0
	var taxa_inflacao_mensal = pow(1.0 + taxa_inflacao / 100.0, 1.0 / 12.0) - 1.0

	var saldo = capital_inicial
	var total_depositos_mensais = 0.0
	var total_extras = 0.0
	var fator_inflacao_acumulado = 1.0

	res.capital_inicial = capital_inicial

	for mes in range(1, meses + 1):
		# Juros do mês
		saldo = saldo * (1.0 + taxa_mensal)

		# Contribuição mensal
		saldo += contribuicao_mensal
		total_depositos_mensais += contribuicao_mensal

		# Depósitos extraordinários
		for extra in depositos_extras:
			if extra.get("mes", -1) == mes:
				saldo += extra.get("valor", 0.0)
				total_extras += extra.get("valor", 0.0)

		# Inflação acumulada
		fator_inflacao_acumulado *= (1.0 + taxa_inflacao_mensal)

		# Guardar evolução mensal
		var total_inv_ate_agora = capital_inicial + total_depositos_mensais + total_extras
		var juros_ate_agora = saldo - total_inv_ate_agora
		var imposto_mes = max(0.0, juros_ate_agora * taxa_imposto / 100.0)
		var liquido_mes = saldo - imposto_mes
		var real_mes = saldo / fator_inflacao_acumulado

		var entrada_mensal = {
			"mes": mes,
			"capital": total_inv_ate_agora,
			"juros": juros_ate_agora,
			"total": saldo,
			"liquido": liquido_mes,
			"real": real_mes
		}
		res.evolucao_mensal.append(entrada_mensal)

		# Guardar resumo anual (cada 12 meses)
		if mes % 12 == 0:
			res.evolucao_anual.append({
				"ano": mes / 12,
				"capital": total_inv_ate_agora,
				"juros": juros_ate_agora,
				"total": saldo,
				"liquido": liquido_mes,
				"real": real_mes,
				"rendimento_diario": (saldo * taxa_mensal) / 30.0,
				"rendimento_mensal": saldo * taxa_mensal
			})

	# Calcular resultados finais
	res.depositos_mensais_total = total_depositos_mensais
	res.depositos_extras_total = total_extras
	res.total_investido = capital_inicial + total_depositos_mensais + total_extras
	res.valor_bruto = saldo
	res.juros_brutos = saldo - res.total_investido
	res.imposto_pago = max(0.0, res.juros_brutos * taxa_imposto / 100.0)
	res.lucro_liquido = res.juros_brutos - res.imposto_pago
	res.valor_liquido = res.total_investido + res.lucro_liquido
	res.valor_real = saldo / fator_inflacao_acumulado

	# Rendimento passivo (baseado no saldo final e taxa)
	res.rendimento_mensal = saldo * taxa_mensal
	res.rendimento_diario = res.rendimento_mensal / 30.0
	res.rendimento_semanal = res.rendimento_mensal / 4.33
	res.rendimento_anual = saldo * (taxa_anual / 100.0)

	return res


# ─── PROJEÇÃO DE RENDIMENTO EM 1/5/10 ANOS ────────────────────────────────────
static func projecao_rendimento(
	saldo_atual: float,
	taxa_anual: float,
	contribuicao_mensal: float,
	anos_lista: Array  # ex: [1, 5, 10]
) -> Array:
	var resultados = []
	var taxa_mensal = (taxa_anual / 100.0) / 12.0

	for anos in anos_lista:
		var meses = anos * 12
		var saldo = saldo_atual
		for _m in range(meses):
			saldo = saldo * (1.0 + taxa_mensal) + contribuicao_mensal
		resultados.append({
			"anos": anos,
			"saldo": saldo,
			"rendimento_diario": (saldo * taxa_mensal) / 30.0,
			"rendimento_mensal": saldo * taxa_mensal,
			"rendimento_anual": saldo * (taxa_anual / 100.0)
		})
	return resultados


# ─── EMPRÉSTIMO (MÉTODO FRANCÊS / PMT) ────────────────────────────────────────
static func calcular_emprestimo(
	valor_emprestimo: float,
	taxa_anual: float,
	meses: int,
	entrada_inicial: float
) -> ResultadoEmprestimo:
	var res = ResultadoEmprestimo.new()
	res.valor_emprestimo = valor_emprestimo
	res.entrada_inicial = entrada_inicial

	var montante = valor_emprestimo - entrada_inicial
	if montante <= 0.0:
		res.prestacao_mensal = 0.0
		res.total_pago = entrada_inicial
		res.juros_pagos = 0.0
		res.custo_total_com_entrada = entrada_inicial
		return res

	var taxa_mensal = (taxa_anual / 100.0) / 12.0

	if taxa_mensal == 0.0:
		res.prestacao_mensal = montante / meses
	else:
		var factor = pow(1.0 + taxa_mensal, meses)
		res.prestacao_mensal = montante * (taxa_mensal * factor) / (factor - 1.0)

	res.total_pago = res.prestacao_mensal * meses
	res.juros_pagos = res.total_pago - montante
	res.custo_total_com_entrada = res.total_pago + entrada_inicial
	return res


# ─── COMPARAÇÃO: PAGAR A PRONTO VS INVESTIR + EMPRÉSTIMO ──────────────────────
static func comparar_emprestimo_vs_investimento(
	valor_emprestimo: float,
	taxa_emprestimo: float,
	meses: int,
	entrada_inicial: float,
	taxa_investimento: float,
	taxa_imposto: float
) -> ResultadoComparacao:
	var res = ResultadoComparacao.new()

	# Cenário A: pagar a pronto (custo = valor total)
	res.cenario_a_custo = valor_emprestimo

	# Calcular empréstimo
	var emp = calcular_emprestimo(valor_emprestimo, taxa_emprestimo, meses, entrada_inicial)
	res.cenario_b_custo_emprestimo = emp.custo_total_com_entrada

	# Cenário B: investir o valor_emprestimo e fazer empréstimo
	# O dinheiro que teria pago a pronto é investido
	var capital_para_investir = valor_emprestimo
	var taxa_mensal_inv = (taxa_investimento / 100.0) / 12.0
	var saldo_investido = capital_para_investir
	for _m in range(meses):
		saldo_investido = saldo_investido * (1.0 + taxa_mensal_inv)

	# Lucro líquido do investimento (após imposto)
	var lucro_bruto = saldo_investido - capital_para_investir
	var imposto = max(0.0, lucro_bruto * taxa_imposto / 100.0)
	var saldo_final_b = saldo_investido - imposto

	# Custo real do cenário B = custo_emprestimo - ganho_investimento
	var custo_real_b = emp.custo_total_com_entrada - (saldo_final_b - capital_para_investir)
	res.cenario_b_patrimonio_final = saldo_final_b

	res.diferenca = abs(res.cenario_a_custo - custo_real_b)

	if custo_real_b < res.cenario_a_custo:
		res.compensa_investir = true
		res.descricao = "Compensa investir e fazer empréstimo"
	else:
		res.compensa_investir = false
		res.descricao = "Compensa pagar a pronto"

	return res


# ─── DIVIDENDOS ───────────────────────────────────────────────────────────────
static func calcular_dividendos(
	valor_carteira: float,
	yield_anual: float,           # percentagem, ex: 4.0
	taxa_imposto_dividendos: float
) -> Dictionary:
	var bruto_anual = valor_carteira * (yield_anual / 100.0)
	var imposto = bruto_anual * taxa_imposto_dividendos / 100.0
	var liquido_anual = bruto_anual - imposto
	return {
		"bruto_anual": bruto_anual,
		"bruto_mensal": bruto_anual / 12.0,
		"bruto_diario": bruto_anual / 365.0,
		"imposto": imposto,
		"liquido_anual": liquido_anual,
		"liquido_mensal": liquido_anual / 12.0,
		"liquido_diario": liquido_anual / 365.0
	}


# ─── CRESCIMENTO SALARIAL ─────────────────────────────────────────────────────
static func calcular_crescimento_salarial(
	salario_atual: float,
	taxa_crescimento_anual: float,
	anos: int,
	taxa_inflacao: float
) -> Array:
	var resultados = []
	var salario = salario_atual
	for ano in range(1, anos + 1):
		salario = salario * (1.0 + taxa_crescimento_anual / 100.0)
		var salario_real = salario / pow(1.0 + taxa_inflacao / 100.0, ano)
		resultados.append({
			"ano": ano,
			"nominal": salario,
			"real": salario_real,
			"aumento_total": ((salario - salario_atual) / salario_atual) * 100.0
		})
	return resultados


# ─── OBJETIVO FINANCEIRO ──────────────────────────────────────────────────────
static func calcular_objetivo(
	capital_inicial: float,
	contribuicao_mensal: float,
	taxa_anual: float,
	objetivo: float
) -> Dictionary:
	var taxa_mensal = (taxa_anual / 100.0) / 12.0
	var saldo = capital_inicial
	var meses = 0
	var max_meses = 12 * 100  # 100 anos limite

	while saldo < objetivo and meses < max_meses:
		saldo = saldo * (1.0 + taxa_mensal) + contribuicao_mensal
		meses += 1

	if meses >= max_meses:
		return {"atingivel": false, "meses": -1, "anos": -1, "data": "Não atingível"}

	var data_atual = Time.get_datetime_dict_from_system()
	var mes_total  = data_atual["month"] - 1 + meses   # 0-indexed months
	var ano_alvo   = data_atual["year"] + int(mes_total / 12)
	var mes_alvo   = (mes_total % 12) + 1              # back to 1-indexed

	var meses_names = ["Jan","Fev","Mar","Abr","Mai","Jun","Jul","Ago","Set","Out","Nov","Dez"]
	var data_str = "%s %d" % [meses_names[mes_alvo - 1], ano_alvo]

	return {
		"atingivel":        true,
		"meses":            meses,
		"anos":             int(meses / 12),
		"meses_restantes":  meses % 12,
		"data":             data_str,
		"saldo_final":      saldo
	}


# ─── FORMATAÇÃO ───────────────────────────────────────────────────────────────
static func formatar_euro(valor: float, casas: int = 2) -> String:
	if is_nan(valor) or is_inf(valor):
		return "€0,00"
	var negativo = valor < 0.0
	var abs_valor = abs(valor)
	var inteiro = int(abs_valor)
	var decimal = abs_valor - inteiro
	var dec_str = ""
	if casas > 0:
		var mul = int(pow(10, casas))
		var dec_int = int(round(decimal * mul))
		dec_str = "," + str(dec_int).pad_zeros(casas)

	# Separador de milhar
	var inteiro_str = str(inteiro)
	var resultado = ""
	var count = 0
	for i in range(inteiro_str.length() - 1, -1, -1):
		if count > 0 and count % 3 == 0:
			resultado = "." + resultado
		resultado = inteiro_str[i] + resultado
		count += 1

	return ("%s€%s%s" % ["-" if negativo else "", resultado, dec_str])


static func formatar_percentagem(valor: float, casas: int = 2) -> String:
	return ("%."+str(casas)+"f%%") % valor
