# frozen_string_literal: true

source 'https://rubygems.org'

# Dados do calendário e partidas da CBF.
gem 'cbf_calendario', '~> 0.4'

# Toolkit para construir interfaces de terminal bonitas.
# A meta-gem 'tty' agrega todos os componentes do ecossistema TTY.
gem 'tty'

# Componentes do TTY usados diretamente pela aplicação (declarados de forma
# explícita para deixar claras as dependências de interface).
gem 'pastel'        # Cores e estilos de texto no terminal
gem 'tty-box'       # Caixas e molduras
gem 'tty-font'      # Texto em fontes grandes (banner)
gem 'tty-prompt'    # Menus e entradas interativas
gem 'tty-screen'    # Detecção das dimensões do terminal
gem 'tty-spinner'   # Spinner de carregamento
gem 'tty-table'     # Tabelas formatadas

# Empacotamento em executável Windows (.exe). O Ocran só roda no Windows
# (com RubyInstaller + MSYS2/DevKit); por isso fica no grupo de desenvolvimento
# e só é instalado na máquina/Action que gera o binário.
group :development do
  gem 'ocran', platforms: %i[mingw mswin x64_mingw]
end
