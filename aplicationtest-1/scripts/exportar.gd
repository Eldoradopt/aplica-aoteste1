# exportar.gd
# Módulo para exportação de dados em formatos estruturados como CSV.

extends Node

# Exporta a evolução do investimento para formato CSV compatível com Excel
static func exportar_csv(caminho_salvar: String, res: Calculadora.ResultadoInvestimento) -> bool:
	var file = FileAccess.open(caminho_salvar, FileAccess.WRITE)
	if not file:
		return false
		
	# Escreve o cabeçalho (utiliza ponto e vírgula como separador para Excel em português)
	file.store_line("Mês;Capital Investido (EUR);Juros Acumulados (EUR);Valor Bruto (EUR);Valor Líquido (EUR);Valor Real (EUR)")
	
	for entrada in res.evolucao_mensal:
		var linha = "%d;%.2f;%.2f;%.2f;%.2f;%.2f" % [
			entrada["mes"],
			entrada["capital"],
			entrada["juros"],
			entrada["total"],
			entrada["liquido"],
			entrada["real"]
		]
		# Troca pontos decimais por vírgulas para compatibilidade imediata com Excel em PT
		linha = linha.replace(".", ",")
		file.store_line(linha)
		
	file.close()
	return true

# Exporta dados do cenário de simulação e rendimentos estruturados para CSV
static func exportar_sumario_csv(caminho_salvar: String, res: Calculadora.ResultadoInvestimento) -> bool:
	var file = FileAccess.open(caminho_salvar, FileAccess.WRITE)
	if not file:
		return false
		
	file.store_line("Métrica;Valor")
	file.store_line("Capital Inicial;%.2f" % res.capital_inicial)
	file.store_line("Contribuições Mensais;%.2f" % res.depositos_mensais_total)
	file.store_line("Contribuições Extras;%.2f" % res.depositos_extras_total)
	file.store_line("Total Investido;%.2f" % res.total_investido)
	file.store_line("Valor Final Bruto;%.2f" % res.valor_bruto)
	file.store_line("Juros Brutos;%.2f" % res.juros_brutos)
	file.store_line("Impostos Pagos;%.2f" % res.imposto_pago)
	file.store_line("Lucro Líquido;%.2f" % res.lucro_liquido)
	file.store_line("Valor Final Líquido;%.2f" % res.valor_liquido)
	file.store_line("Valor Real (Ajustado pela Inflação);%.2f" % res.valor_real)
	file.store_line("Rendimento Passivo Diário;%.2f" % res.rendimento_diario)
	file.store_line("Rendimento Passivo Semanal;%.2f" % res.rendimento_semanal)
	file.store_line("Rendimento Passivo Mensal;%.2f" % res.rendimento_mensal)
	file.store_line("Rendimento Passivo Anual;%.2f" % res.rendimento_anual)
	
	file.close()
	return true
