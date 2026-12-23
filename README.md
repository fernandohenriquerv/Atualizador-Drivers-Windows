# Atualizador de Drivers para Windows

Script PowerShell para inventariar o computador, exportar os pacotes de drivers de terceiros instalados e procurar/instalar atualizacoes de drivers pelo Windows Update. Em computadores Dell, Lenovo e HP, tenta chamar a ferramenta OEM correspondente **quando ela ja esta instalada**.

## O que faz

- Identifica fabricante, modelo e versao do Windows.
- Exporta drivers de terceiros com `Export-WindowsDriver` para `C:\DriverUpdate\Backup`.
- Dell: tenta executar o Dell Command | Update em modo silencioso, limitado a drivers e sem reinicializacao.
- Lenovo: tenta iniciar o Lenovo System Update em modo de linha de comando. As opcoes e o comportamento dependem da versao instalada e das politicas locais.
- HP: tenta executar o HP Image Assistant para drivers auto-instalaveis.
- Windows Update Agent: pesquisa, baixa e instala atualizacoes classificadas como drivers.
- Gera log em `C:\DriverUpdate\Logs`.
- Nao reinicia o computador automaticamente.

## O que nao faz

- Nao instala ferramentas OEM ausentes.
- Nao garante atualizacao direta de todos os fabricantes. Para fabricantes sem ferramenta OEM integrada, usa apenas os drivers oferecidos pelo Windows Update.
- Nao atualiza BIOS/UEFI intencionalmente.
- Nao cria ponto de restauracao nem garante rollback. O backup exportado e uma copia dos pacotes de drivers de terceiros, nao uma imagem completa do sistema.
- Nao substitui testes em modelos e versoes especificas das ferramentas OEM.

## Requisitos

- Windows 10 ou Windows 11.
- Windows PowerShell 5.1 (recomendado).
- Executar como Administrador.
- Acesso a internet e aos servicos de atualizacao.
- Ferramentas OEM instaladas previamente para as etapas Dell, Lenovo ou HP.

## Como executar

Abra o Windows PowerShell como Administrador e execute:

```powershell
Set-ExecutionPolicy -Scope Process Bypass -Force
.\scripts\Atualizar_Drivers.ps1
```

Ou, informando o caminho completo:

```powershell
powershell.exe -NoProfile -ExecutionPolicy Bypass -File ".\scripts\Atualizar_Drivers.ps1"
```

## Logs e backup

- Logs: `C:\DriverUpdate\Logs`
- Backup dos drivers exportados: `C:\DriverUpdate\Backup\<data-hora>`

Consulte os logs do fabricante quando a ferramenta OEM gerar um relatorio separado.

## Recomendacoes antes de usar em producao

1. Teste primeiro em um computador de cada fabricante/modelo.
2. Confirme que as ferramentas OEM instaladas aceitam os argumentos utilizados na versao presente.
3. Verifique os logs e o estado dos dispositivos no Gerenciador de Dispositivos.
4. Crie um backup completo ou ponto de restauracao por meio da politica de TI antes de implantar em varios computadores.
5. Planeje a reinicializacao manual quando solicitada.

## Observacao sobre Lenovo

O Lenovo System Update possui variacoes de parametros conforme a versao. O script chama `tvsu.exe /CM`, mas nao presume que isso instale silenciosamente todos os drivers em qualquer ambiente. Valide a configuracao e a documentacao da versao instalada antes de distribuir.

## Licenca

Escolha e adicione uma licenca antes de publicar se desejar permitir reutilizacao, modificacao ou redistribuicao. Este repositorio nao declara uma licenca por padrao.
