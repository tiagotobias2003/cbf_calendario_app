# frozen_string_literal: true

require 'cbf_calendario'
require 'date'
require 'pastel'
require 'tty-box'
require 'tty-cursor'
require 'tty-font'
require 'tty-prompt'
require 'tty-screen'
require 'tty-spinner'
require 'tty-table'

# Aplicação de console interativa para explorar o calendário da CBF, construída
# com o ecossistema TTY (https://ttytoolkit.org) para uma interface agradável.
#
# Fluxo:
#   1. Escolha a data (padrão: hoje)
#   2. Escolha o campeonato/série disponível no dia
#   3. Escolha o jogo
#   4. Veja o placar, o vencedor, as estatísticas e a linha do tempo dos eventos
module CbfConsole
  class App
    SAIR = :__sair__
    VOLTAR = :__voltar__

    # Mapeia o código de período para [ordem_de_exibição, rótulo amigável].
    PERIODOS = {
      '1' => [1, '1º tempo'], 'TN1' => [1, '1º tempo'],
      '2' => [2, '2º tempo'], 'TN2' => [2, '2º tempo'],
      'PR1' => [3, 'Prorrog. 1º T'], 'PR2' => [4, 'Prorrog. 2º T'],
      'PN' => [5, 'Pênaltis'], 'PEN' => [5, 'Pênaltis']
    }.freeze

    def initialize
      @pastel = Pastel.new
      @prompt = TTY::Prompt.new(
        interrupt: :exit,
        active_color: :cyan,
        help_color: :bright_black
      )
    end

    def executar
      limpar
      banner
      jogos = obter_jogos
      return despedida if jogos.nil?

      navegar(agrupar_por_campeonato(jogos))
      despedida
    end

    private

    # --- helpers de layout ----------------------------------------------------

    def limpar
      print TTY::Cursor.clear_screen + TTY::Cursor.move_to(0, 0)
    end

    def largura
      [TTY::Screen.width - 2, 96].min
    end

    def banner
      font = TTY::Font.new(:standard)
      puts @pastel.on_green.white.bold(' ' * largura)
      puts @pastel.green.bold(font.write('CBF'))
      puts @pastel.cyan('  Calendário de Jogos • Placar • Estatísticas • Linha do tempo')
      puts @pastel.bright_black('  ' + '─' * (largura - 2))
      puts
    end

    def titulo_box(texto, cor: :cyan)
      puts TTY::Box.frame(
        texto,
        width: largura,
        align: :center,
        padding: [0, 1],
        border: :thick,
        style: { border: { fg: cor } }
      )
    end

    # --- coleta de dados ------------------------------------------------------

    def obter_jogos
      loop do
        data = ler_data
        jogos = buscar_com_spinner(data)
        next if jogos == :erro

        if jogos.empty?
          puts @pastel.yellow("\n  Nenhum jogo encontrado para #{data}.")
          return nil unless @prompt.yes?('Tentar outra data?')

          next
        end
        return jogos
      end
    end

    def ler_data
      hoje = Date.today.strftime('%d/%m/%Y')
      @prompt.ask('Informe a data dos jogos:', default: hoje) do |q|
        q.validate(%r{\A\d{2}/\d{2}/\d{4}\z}, 'Use o formato dd/mm/aaaa (ex.: 21/06/2026)')
      end
    end

    def buscar_com_spinner(data)
      spinner = TTY::Spinner.new(
        "[:spinner] #{@pastel.cyan("Buscando jogos de #{data}...")}",
        format: :dots,
        success_mark: @pastel.green('✔'),
        error_mark: @pastel.red('✘')
      )
      spinner.auto_spin
      jogos = CbfCalendario.jogos_do_dia(data)
      spinner.success(@pastel.green("#{jogos.size} jogo(s) encontrado(s)"))
      jogos
    rescue CbfCalendario::InvalidDateError
      spinner.error(@pastel.red('data inválida'))
      :erro
    rescue CbfCalendario::Error, StandardError => e
      spinner.error(@pastel.red(e.message))
      :erro
    end

    # Agrupa os jogos por "Campeonato — Série".
    def agrupar_por_campeonato(jogos)
      jogos.group_by { |j| [j[:campeonato], j[:serie]].reject(&:empty?).join(' — ') }
           .sort_by { |chave, _| chave }
    end

    # --- navegação ------------------------------------------------------------

    def navegar(grupos)
      loop do
        escolha = menu_campeonatos(grupos)
        return if escolha == SAIR

        nome, jogos = grupos[escolha]
        loop do
          jogo = menu_jogos(nome, jogos)
          return if jogo == SAIR
          break if jogo == VOLTAR

          mostrar_resultado(jogos[jogo])
        end
      end
    end

    def menu_campeonatos(grupos)
      limpar
      titulo_box('CAMPEONATOS DISPONÍVEIS')
      @prompt.select('Escolha o campeonato:', per_page: 12, cycle: true, filter: true) do |menu|
        grupos.each_with_index do |(nome, lista), i|
          menu.choice "#{nome}  #{@pastel.bright_black("(#{lista.size} jogo(s))")}", i
        end
        menu.choice @pastel.red('Sair'), SAIR
      end
    end

    def menu_jogos(nome, jogos)
      limpar
      titulo_box(nome.upcase)
      @prompt.select('Escolha o jogo:', per_page: 12, cycle: true) do |menu|
        jogos.each_with_index do |j, i|
          menu.choice rotulo_jogo(j), i
        end
        menu.choice @pastel.yellow('« Voltar aos campeonatos'), VOLTAR
        menu.choice @pastel.red('Sair'), SAIR
      end
    end

    def rotulo_jogo(jogo)
      placar = jogo[:placar] ? @pastel.green.bold(jogo[:placar]) : @pastel.bright_black('x')
      confronto = format('%-22s %s %-22s', jogo[:mandante], placar, jogo[:visitante])
      "#{confronto}  #{@pastel.bright_black("#{jogo[:horario]} • Rod.#{jogo[:rodada]}")}"
    end

    # --- tela de resultado ----------------------------------------------------

    def mostrar_resultado(resumo)
      limpar
      jogo = carregar_detalhes(resumo[:id_jogo])
      return if jogo.nil?

      mandante = jogo['mandante'] || {}
      visitante = jogo['visitante'] || {}
      gm = mandante['gols']
      gv = visitante['gols']

      cabecalho_partida(jogo, resumo)
      if gm.nil? || gv.nil?
        puts @pastel.yellow("\n  Partida ainda não realizada / placar indisponível.")
        puts "  #{mandante['nome']}  x  #{visitante['nome']}\n\n"
      else
        placar_box(mandante, visitante, gm, gv)
        tabela_estatisticas(jogo)
        tabela_linha_do_tempo(jogo)
      end

      @prompt.keypress(@pastel.bright_black('Pressione qualquer tecla para voltar...'))
    end

    def carregar_detalhes(id_jogo)
      spinner = TTY::Spinner.new(
        "[:spinner] #{@pastel.cyan("Carregando partida ##{id_jogo}...")}",
        format: :dots, success_mark: @pastel.green('✔'), error_mark: @pastel.red('✘')
      )
      spinner.auto_spin
      jogo = CbfCalendario.jogo_partida(id_jogo)
      spinner.success(@pastel.green('pronto'))
      jogo
    rescue CbfCalendario::Error, StandardError => e
      spinner.error(@pastel.red(e.message))
      @prompt.keypress(@pastel.bright_black('Pressione qualquer tecla para voltar...'))
      nil
    end

    def cabecalho_partida(jogo, resumo)
      info = [
        "#{@pastel.bold('Campeonato:')} #{resumo[:campeonato]} — #{resumo[:serie]}",
        "#{@pastel.bold('Local:')} #{jogo['local']}",
        "#{@pastel.bold('Data:')} #{jogo['data']} #{jogo['hora']}    #{@pastel.bold('Rodada:')} #{jogo['rodada']}"
      ].join("\n")
      puts TTY::Box.frame(info, width: largura, padding: [0, 1], border: :light,
                                style: { border: { fg: :bright_black } })
    end

    def placar_box(mandante, visitante, gm, gv)
      placar = "#{@pastel.green.bold(gm)}  x  #{@pastel.green.bold(gv)}"
      linha = "#{@pastel.bold(mandante['nome'])}     #{placar}     #{@pastel.bold(visitante['nome'])}"
      conteudo = [linha, '', linha_vencedor(mandante, visitante, gm, gv)].join("\n")
      puts TTY::Box.frame(conteudo, width: largura, align: :center, padding: [1, 2],
                                    border: :thick, title: { top_left: ' PLACAR FINAL ' },
                                    style: { border: { fg: :green } })
    end

    def linha_vencedor(mandante, visitante, gm, gv)
      if gm.to_i > gv.to_i
        @pastel.green.bold(">> Vencedor: #{mandante['nome']}")
      elsif gv.to_i > gm.to_i
        @pastel.green.bold(">> Vencedor: #{visitante['nome']}")
      else
        vencedor_penaltis(mandante, visitante)
      end
    end

    def vencedor_penaltis(mandante, visitante)
      pm = mandante['panaltis'].to_s
      pv = visitante['panaltis'].to_s
      if !pm.empty? && !pv.empty? && pm.to_i != pv.to_i
        campeao = pm.to_i > pv.to_i ? mandante['nome'] : visitante['nome']
        @pastel.cyan("Empate no tempo normal • Vencedor nos pênaltis (#{pm} x #{pv}): #{@pastel.bold(campeao)}")
      else
        @pastel.yellow('Empate')
      end
    end

    def tabela_estatisticas(jogo)
      stats = CbfCalendario.estatisticas_agregadas(jogo)
      mandante = jogo.dig('mandante', 'nome')
      visitante = jogo.dig('visitante', 'nome')

      tabela = TTY::Table.new(
        header: [@pastel.bold('Estatística'), @pastel.bold(mandante), @pastel.bold(visitante)],
        rows: [
          ['Gols (eventos da súmula)', stats[:gols_mandante_em_eventos], stats[:gols_visitante_em_eventos]],
          ['Substituições', stats[:total_substituicoes_mandante], stats[:total_substituicoes_visitante]]
        ]
      )
      puts "\n#{@pastel.cyan.bold('  Estatísticas do confronto')}"
      puts tabela.render(:unicode, padding: [0, 1], alignments: [:left, :center, :center])

      resumo_eventos(stats)
    end

    def resumo_eventos(stats)
      linhas = []
      stats[:cartoes_por_resultado].each { |tipo, qtd| linhas << ["Cartão #{tipo}", qtd] }
      stats[:por_tipo_evento].each { |tipo, qtd| linhas << [tipo.empty? ? 'OUTRO' : tipo, qtd] }
      return if linhas.empty?

      tabela = TTY::Table.new(header: [@pastel.bold('Evento'), @pastel.bold('Total')], rows: linhas)
      puts "\n#{@pastel.cyan.bold('  Eventos registrados')}"
      puts tabela.render(:unicode, padding: [0, 1], alignments: [:left, :center])
    end

    def tabela_linha_do_tempo(jogo)
      regs = jogo['registros']
      return unless regs.is_a?(Array) && regs.any?

      ordenados = regs.sort_by { |r| [periodo(r)[0], minuto(r)] }
      linhas = ordenados.map do |reg|
        tempo = "#{periodo(reg)[1]} #{minuto(reg)}'"
        [tempo, evento_colorido(reg), truncar(atleta(reg), 22), truncar(reg['clube'], 18)]
      end

      tabela = TTY::Table.new(
        header: %w[Tempo Evento Atleta Clube].map { |h| @pastel.bold(h) },
        rows: linhas
      )
      puts "\n#{@pastel.cyan.bold('  Linha do tempo (quando os eventos aconteceram)')}"
      puts tabela.render(:unicode, padding: [0, 1], resize: true,
                                   alignments: [:left, :left, :left, :left])
    end

    # --- helpers de eventos ---------------------------------------------------

    def minuto(reg)
      reg['minutos'].to_s.split(':').first.to_i
    end

    def periodo(reg)
      PERIODOS.fetch(reg['tempo_jogo'].to_s.upcase, [9, reg['tempo_jogo'].to_s])
    end

    def atleta(reg)
      reg['atleta_apelido'].to_s.empty? ? reg['atleta_nome'].to_s : reg['atleta_apelido'].to_s
    end

    def truncar(texto, limite)
      texto = texto.to_s
      texto.length > limite ? "#{texto[0, limite - 1]}…" : texto
    end

    def evento_colorido(reg)
      tipo = reg['tipo'].to_s
      return @pastel.green.bold('GOL') if tipo == 'GOL'

      if tipo == 'PENALIDADE'
        resultado = reg['resultado'].to_s
        return @pastel.yellow.bold('CARTÃO AMARELO') if resultado == 'AMARELO'
        return @pastel.red.bold('CARTÃO VERMELHO') if resultado == 'VERMELHO'

        return resultado.empty? ? 'PENALIDADE' : resultado
      end

      tipo.empty? ? 'EVENTO' : tipo
    end

    # --- encerramento ---------------------------------------------------------

    def despedida
      puts "\n#{@pastel.green('Até logo!')}"
    end
  end
end

# Durante o empacotamento (ex.: Ocran) os `require` acima são suficientes para
# detectar as dependências; pulamos o loop interativo definindo OCRAN_BUILD=1
# para o build não travar aguardando entrada do usuário.
CbfConsole::App.new.executar if __FILE__ == $PROGRAM_NAME && !ENV.key?('OCRAN_BUILD')
