extends RefCounted
## Categoria de cada habilidade: a tecla em que ela pode ser equipada.
## Q = Dano, R = Defesa, E = Controle (não existe mais a regra de "1 especial": qualquer uma vale, desde que na tecla da categoria).
## Base: o PDF "90 Habilidades - Dano, Defesa e Controle" do grupo. Mudaram só 2 (Raspagem de Tornozelo e Bolha Fermentada: Dano → Controle).
## O resto (técnica/especial/extra originais, SB-Poderes e universais) foi classificado pela função principal.

const CeoDados := preload("res://scripts/kits/ceo_dados.gd")
const NOMES := {"dano": "Dano", "defesa": "Defesa", "controle": "Controle"}
const SLOT := {"q": "dano", "r": "defesa", "e": "controle"}
const CORES := {"dano": Color(0.85, 0.35, 0.25), "defesa": Color(0.25, 0.6, 0.8), "controle": Color(0.6, 0.4, 0.85)}

const UNIVERSAIS := {
	"grito": "controle", # Grito de Guerra
	"granada": "dano", # Bomba Caseira
	"lanche": "defesa", # Lanche de Bolso
	"escudo": "defesa", # Pele de Pedra
	"meteoro": "dano", # Chuva de Meteoros
	"furia": "dano", # Fúria Total
}

const PERSONAGENS := {
	"devorador": {
		"x_devorador_01": "defesa", # Engole-Projéteis
		"x_devorador_02": "controle", # Língua Chicote
		"x_devorador_03": "dano", # Refluxo Ácido
		"x_devorador_04": "controle", # Deslize Gorduroso
		"x_devorador_05": "dano", # Cotovelada Brutal
		"x_devorador_06": "defesa", # Estômago de Pedra
		"x_devorador_07": "controle", # Calorias Compartilhadas
		"x_devorador_08": "dano", # Catapulta de Inimigo
		"x_devorador_09": "dano", # Metabolismo Frenético
		"x_devorador_10": "defesa", # Devolução Calórica
		"tecnica": "dano", # Barrigada
		"especial": "dano", # Rodízio Infinito
		"extra": "dano", # Arroto Trovão
		"p_devorador_1": "controle", # Prato Feito
		"p_devorador_2": "defesa", # Reserva de Gordura
		"p_devorador_3": "dano", # Pimenta Braba
		"p_devorador_4": "dano", # Última Fatia
	},
	"palito": {
		"x_palito_01": "dano", # Corte de Tendão
		"x_palito_02": "controle", # Ponto Cego
		"x_palito_03": "defesa", # Finta de Ombro
		"x_palito_04": "controle", # Risco de Saída
		"x_palito_05": "defesa", # Desarme Reflexo
		"x_palito_06": "controle", # Passo de Parede
		"x_palito_07": "dano", # Marca de Hemorragia
		"x_palito_08": "defesa", # Instinto Inalcançável
		"x_palito_09": "controle", # Silêncio Cirúrgico
		"x_palito_10": "dano", # Caçada Encadeada
		"tecnica": "defesa", # De Perfil
		"especial": "dano", # Manicure Atrasada
		"extra": "dano", # Garras Gigantes
		"p_palito_1": "dano", # Lixa de Bolso
		"p_palito_2": "controle", # Fresta
		"p_palito_3": "controle", # Unha Encravada
		"p_palito_4": "dano", # Mil Cortes de Papel
	},
	"eclipse": {
		"x_eclipse_01": "controle", # Visão do Ocaso
		"x_eclipse_02": "defesa", # Cortina de Crepúsculo
		"x_eclipse_03": "dano", # Vínculo Umbral
		"x_eclipse_04": "controle", # Rastro Noturno
		"x_eclipse_05": "controle", # Fenda Silenciosa
		"x_eclipse_06": "defesa", # Orbe Vigia
		"x_eclipse_07": "controle", # Selo de Penumbra
		"x_eclipse_08": "dano", # Constelação Morta
		"x_eclipse_09": "defesa", # Coroa Sem Luz
		"x_eclipse_10": "dano", # Maré da Meia-Noite
		"tecnica": "controle", # Passo Sombrio
		"especial": "controle", # Apagão
		"extra": "dano", # Corte Lunar
		"p_eclipse_1": "dano", # Lua Minguante
		"p_eclipse_2": "defesa", # Troca de Sombra
		"p_eclipse_3": "controle", # Prego de Breu
		"p_eclipse_4": "dano", # Noite em Dobro
	},
	"joelho": {
		"x_joelho_01": "dano", # Giro de Calcanhar
		"x_joelho_02": "controle", # Quicada de Parede
		"x_joelho_03": "defesa", # Desvio de Baixa Altura
		"x_joelho_04": "dano", # Carga de Pistão
		"x_joelho_05": "dano", # Pêndulo de Perna
		"x_joelho_06": "defesa", # Trava de Movimento
		"x_joelho_07": "controle", # Piso de Pressão
		"x_joelho_08": "dano", # Circuito de Ricochete
		"x_joelho_09": "dano", # Pogo de Titânio
		"x_joelho_10": "controle", # Mola em Cadeia
		"tecnica": "dano", # Arranque
		"especial": "dano", # Joelhada Orbital
		"extra": "dano", # Pisão Hidráulico
		"p_joelho_1": "defesa", # Amortecedor
		"p_joelho_2": "dano", # Chute de Tabela
		"p_joelho_3": "dano", # Pistão Duplo
		"p_joelho_4": "dano", # Modo Britadeira
	},
	"prompt": {
		"x_prompt_01": "controle", # Sublinhado Crítico
		"x_prompt_02": "controle", # Paleta Mutável
		"x_prompt_03": "defesa", # Régua de Perspectiva
		"x_prompt_04": "controle", # Hachura de Atraso
		"x_prompt_05": "controle", # Pincel de Tração
		"x_prompt_06": "controle", # Legenda de Fraqueza
		"x_prompt_07": "controle", # Rascunho de Plataforma
		"x_prompt_08": "dano", # Quadro Sequencial
		"x_prompt_09": "dano", # Revisão Final
		"x_prompt_10": "controle", # Cenário Dobrado
		"tecnica": "defesa", # Faz Eu de Novo
		"especial": "dano", # Erro de Anatomia
		"extra": "dano", # Rabisco Explosivo
		"p_prompt_1": "controle", # Ctrl + Z
		"p_prompt_2": "defesa", # Borracha Mágica
		"p_prompt_3": "controle", # Copiar e Colar
		"p_prompt_4": "dano", # Fora da Moldura
	},
	"raquetador": {
		"x_raquetador_01": "dano", # Lob de Fundo
		"x_raquetador_02": "dano", # Smash Descendente
		"x_raquetador_03": "dano", # Bola Prensada
		"x_raquetador_04": "defesa", # Rede de Bloqueio
		"x_raquetador_05": "dano", # Quicar de Parede
		"x_raquetador_06": "controle", # Bola de Efeito Morto
		"x_raquetador_07": "controle", # Troca de Quadra
		"x_raquetador_08": "dano", # Tiebreak de Alvos
		"x_raquetador_09": "controle", # Quadra Elástica
		"x_raquetador_10": "dano", # Saque de Sete Efeitos
		"tecnica": "dano", # Saque Ace
		"especial": "dano", # Rally Infinito
		"extra": "dano", # Smash
		"p_raquetador_1": "defesa", # Voleio
		"p_raquetador_2": "controle", # Deixadinha
		"p_raquetador_3": "dano", # Efeito Lateral
		"p_raquetador_4": "dano", # Match Point
	},
	"tatame": {
		"x_tatame_01": "controle", # Chave de Braço
		"x_tatame_02": "controle", # Raspagem de Tornozelo
		"x_tatame_03": "defesa", # Rolamento de Fuga
		"x_tatame_04": "defesa", # Base Irremovível
		"x_tatame_05": "controle", # Trava de Ombro
		"x_tatame_06": "controle", # Laço de Pernas
		"x_tatame_07": "defesa", # Chave de Pulso
		"x_tatame_08": "controle", # Domínio de Solo
		"x_tatame_09": "dano", # Cadeia de Pegadas
		"x_tatame_10": "defesa", # Contra-ataque de Faixa
		"tecnica": "dano", # Queda
		"especial": "dano", # Finalização
		"extra": "controle", # Kiai
		"p_tatame_1": "controle", # Puxada de Guarda
		"p_tatame_2": "defesa", # Defesa de Quadril
		"p_tatame_3": "controle", # Passagem de Guarda
		"p_tatame_4": "controle", # Rei do Tatame
	},
	"elimar": {
		"x_elimar_01": "defesa", # Cítrico Purificante
		"x_elimar_02": "controle", # Espuma de Choque
		"x_elimar_03": "controle", # Bolha Fermentada
		"x_elimar_04": "controle", # Xarope Viscoso
		"x_elimar_05": "controle", # Brinde Sincronizado
		"x_elimar_06": "defesa", # Espuma Antichama
		"x_elimar_07": "controle", # Dosagem Perfeita
		"x_elimar_08": "controle", # Cascata de Espuma
		"x_elimar_09": "dano", # Fermentação Selvagem
		"x_elimar_10": "controle", # Coquetel de Contraste
		"tecnica": "controle", # Shake da Casa
		"especial": "controle", # Open Bar
		"extra": "controle", # Copo de Gelo
		"p_elimar_1": "controle", # Pedido Especial
		"p_elimar_2": "controle", # Gelo Picado
		"p_elimar_3": "defesa", # Entrega Expressa
		"p_elimar_4": "controle", # Saideira
	},
	"mister": {
		"x_mister_01": "dano", # Algoritmo Favorável
		"x_mister_02": "controle", # Nota da Comunidade
		"x_mister_03": "controle", # Enquete Relâmpago
		"x_mister_04": "defesa", # Pacto de Bastidores
		"x_mister_05": "controle", # Comentário Fixado
		"x_mister_06": "defesa", # Selo Verificado
		"x_mister_07": "controle", # Trendsetter
		"x_mister_08": "controle", # Cancelamento Público
		"x_mister_09": "controle", # Feed Descontrolado
		"x_mister_10": "defesa", # Contrato Premium
		"tecnica": "controle", # Aula Grátis
		"especial": "controle", # Arrasta Pra Cima
		"extra": "controle", # Palestra Motivacional
		"p_mister_1": "controle", # Cupom de Desconto
		"p_mister_2": "controle", # Microfone Aberto
		"p_mister_3": "controle", # Grupo VIP
		"p_mister_4": "dano", # Lançamento ao Vivo
	},
}

static func of(character_id: String, id: String) -> String:
	if CeoDados.is_ceo(id):
		return CeoDados.categoria(id) if character_id == CeoDados.PERSONAGEM else ""
	if UNIVERSAIS.has(id):
		return UNIVERSAIS[id]
	if id.begins_with("d_") and id.split("_").size() == 3 and id.split("_")[1] == character_id:
		return "defesa" # Defesas novas (scripts/kits/defesas.gd)
	return str(PERSONAGENS.get(character_id, {}).get(id, ""))

static func slot_of(character_id: String, id: String) -> String:
	var cat := of(character_id, id)
	for s in SLOT:
		if SLOT[s] == cat:
			return s
	return ""
