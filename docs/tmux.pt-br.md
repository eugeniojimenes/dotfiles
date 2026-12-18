# tmux

A config é um arquivo só, `tmux/.config/tmux/tmux.conf`.

## Plugins

Os plugins (tmux-sensible e tmux-resurrect) vêm do nixpkgs. O `nixos/common.nix` liga cada um em `/etc/tmux/plugins/`, e o fim do `tmux.conf` roda eles com `run-shell`. As versões ficam presas pelo `flake.lock` e só mudam com uma atualização do sistema. O TPM, usado antes, clonava cada plugin do repositório dele, e o `bin/update` puxava o último commit toda vez, sem espera nenhuma, de repositórios parados havia anos. Um plugin novo entra nos dois lugares.

O build do tmux-resurrect no nixpkgs é de 2022 e ainda salva em `~/.tmux/resurrect` por padrão, então o `tmux.conf` define `@resurrect-dir` como `~/.local/share/tmux/resurrect`, o caminho que as versões mais novas usam.

`~/.config/tmux` precisa ter só o `tmux.conf` para que o stow ligue a pasta inteira em vez do arquivo sozinho. Um link no nível do arquivo já se desconectou do repo uma vez sem ninguém perceber.

## Descrições dos atalhos

Todo atalho leva `-N "descrição"`. Esse texto é o que o `prefix + ?` mostra, via `tmux list-keys -N`. Um atalho adicionado sem `-N` aparece nessa lista como um comando cru do tmux.

## Salvando e restaurando sessões

A persistência vem só do tmux-resurrect, e ele roda à mão: `prefix + Ctrl-s` salva e `prefix + Ctrl-r` restaura. Nada salva num timer.

O tmux-continuum foi removido. Com a restauração automática desligada, o salvamento automático dele era prejudicial: um servidor vazio aberto depois de um reboot sobrescrevia o snapshot que você queria restaurar cinco minutos depois. Não o adicione de volta, e não adicione blocos `%if` que condicionam a config ao servidor em execução. Como nenhum servidor salva sem ser pedido, a ordem em que os servidores iniciam não importa mais.

`@resurrect-processes` está definido como `'false'`. Esse valor é um sentinela verificado por `restore_pane_processes_enabled()`, não uma lista de programas. Uma restauração reconstrói sessões, janelas, layouts, diretórios de trabalho e o conteúdo dos painéis, mas não reabre nenhum programa. Não há como restaurar só alguns programas: a opção soma a uma lista padrão embutida que já contém nvim, vim e htop, e nada remove entradas dela.

Snapshots antigos não precisam de limpeza. O `remove_old_backups()` do resurrect roda a cada salvamento, respeita `@resurrect-delete-backup-after` e sempre mantém os 5 arquivos mais novos.

## Servidores extras

Dois scripts iniciam servidores tmux próprios, e nenhum deles precisa de coordenação com o servidor principal porque nenhum salva sozinho.

- `sway/.config/sway/bin/tmux-launch` (`Super + Alt + Return`) se conecta ao servidor principal quando nenhum cliente está conectado a ele. Senão, abre um servidor independente no socket `iso-<pid>`.
- `sway/.config/sway/bin/sys-tools` (`Super + Shift + T`) roda o btop e o lazydocker no socket `sys-tools`. É um visualizador. Um hook `pane-exited` mata o servidor quando qualquer um dos dois programas sai, e `C-s` e `C-r` ficam sem atalho lá, então ele nunca salva por cima do snapshot principal.

## tmux 3.8

O nixpkgs travado traz o tmux 3.8. O `display-popup` continua existindo, então o atalho `?` que mostra a lista de teclas funciona como antes. O 3.8 também deixa de mover o cursor durante uma atualização sincronizada (commit `57a13664cc`), então o Neovim mantém o `termsync` ligado dentro do tmux e o cursor não pisca mais linhas abaixo no explorer.

O 3.8 traz atalhos padrão novos: `C-b g` move e redimensiona painéis flutuantes, `C-b T` define o título do painel, e `C-b Tab` e `C-b S-Tab` abrem o `switch-mode`, um seletor rápido de janelas e sessões. Esta config mantém `C-b r` para renomear a janela, o que substitui o novo padrão `refresh-client`. Ainda não adotados: os temas claro e escuro embutidos, os painéis flutuantes e modais, e o `switch-mode` no lugar dos atalhos `choose-tree` em `w` e `s`.
