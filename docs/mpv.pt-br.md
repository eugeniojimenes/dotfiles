# mpv

A interface do mpv é a [uosc](https://github.com/tomasklaen/uosc), do tomasklaen. O mpv e a uosc vêm do `nixos/common.nix`, e o módulo `mpv` guarda só a config do usuário.

## O que é rastreado

Só `mpv/.config/mpv/mpv.conf`. Ele desenha com `vo=gpu-next` sobre OpenGL, decodifica com VA-API, passa vídeo HDR para o compositor e configura o script de autocrop. O mesmo arquivo serve às duas máquinas.

O `gpu-api=opengl` existe por causa das duas GPUs do notebook. A API padrão do mpv é o Vulkan, e o carregador do Vulkan inicia o driver de cada GPU que encontra, então cada abertura acordava a placa NVIDIA e levava cerca de 1,1 segundo até o primeiro quadro, 3 segundos quando a placa estava totalmente dormindo. Com OpenGL, o mpv desenha só na GPU Intel e abre em cerca de 0,17 segundo. O `vo=gpu-next` também roda sobre OpenGL, e o Vulkan só faria diferença com shaders pesados, que não são usados aqui. Para tocar algo na placa NVIDIA mesmo assim, rode `prime-run mpv --gpu-api=vulkan <arquivo>`.

## Decodificação por hardware

O `hwdec=vaapi` decodifica o vídeo na GPU pelo VA-API e volta para a CPU quando a GPU não suporta o codec. Ele é `vaapi` e não `auto` por causa do notebook: lá o `auto` escolhe o `nvdec-copy`, que acorda a placa NVIDIA e a mantém em cerca de 10 W enquanto um vídeo 4K HEVC toca. O VA-API fica na GPU Intel, que decodifica H.264, HEVC 10-bit e AV1, e a placa NVIDIA continua dormindo. O driver VA-API da Intel (`intel-media-driver`) fica no arquivo do host do notebook, porque o NixOS só instala os drivers do Mesa por padrão. No desktop, o driver da AMD (`radeonsi`) já vem com o Mesa.

## HDR

O `target-colorspace-hint=yes` informa ao compositor o espaço de cor do vídeo, e o `target-colorspace-hint-mode=source` manda os valores do próprio vídeo em vez dos da tela. Com o HDR ligado no Sway (renderer Vulkan e monitor HDR, que só o desktop tem), um vídeo HDR chega ao monitor como HDR. No notebook o Sway desenha com GLES2 e não oferece o protocolo de gerenciamento de cor, então ali o hint não muda nada. O antigo `target-colorspace-hint=no` era um contorno para o Hyprland, que convertia todo vídeo para SDR. Se um vídeo HDR parecer desbotado no desktop, o próximo passo é testar `target-colorspace-hint-mode=target`.

## Barras pretas

O `mpvScripts.autocrop`, adicionado ao wrapper do mpv no `nixos/common.nix`, corta barras pretas gravadas na imagem, como um filme 2.39:1 dentro de um arquivo 16:9. Ele só roda à mão: `C` (Shift + c) corta no quadro atual, e `C` de novo desfaz. Uma execução automática no início pegava introduções escuras e não cortava nada. A detecção olha 3 segundos de vídeo em vez de 1, porque o cropdetect guarda a maior imagem que viu, e 1 segundo de uma cena escura cortava as laterais. A decodificação por hardware pausa durante esses 3 segundos.
## A uosc do nixpkgs

O `nixos/common.nix` instala o mpv como `mpv.override { scripts = [ mpvScripts.uosc mpvScripts.mpris ]; }`. O script `mpris` coloca o mpv no MPRIS, então a barra, as teclas de mídia e o painel de som mostram e controlam o mpv como qualquer outro player. O wrapper passa o script da uosc para o mpv e aponta as fontes da uosc, então nada é instalado em `~/.config/mpv`. A versão segue o `flake.lock`: muda com o `bin/update`, com a mesma espera de 2 dias do resto do sistema, e volta atrás com uma geração do NixOS. O nixpkgs compila do código fonte o `ziggy`, o binário auxiliar da uosc, então nenhum binário pré-compilado sem checksum chega à máquina.

Antes disso, a uosc vinha do instalador dela, um `curl … | bash` a partir do HEAD do repo da uosc, que roda como o usuário o que estiver lá naquele momento e deixa a versão sem fixar. A versão do nixpkgs pode ficar um release atrás do upstream, que é o preço de fixar a versão.

Não use o instalador da uosc nem a entrada **Update uosc** do menu dela. Os dois gravam uma cópia em `~/.config/mpv/scripts`, e o mpv passa a carregar duas cópias da uosc. O `dotfiles-doctor` aponta essa cópia e mostra o comando que a remove. O `~/.config/mpv` é um link para dentro deste repo, então o `.gitignore` mantém essa cópia fora de um commit até ela ser removida.

## Configurações

A uosc roda com os padrões dela. Para mudar uma configuração, escreva `mpv/.config/mpv/script-opts/uosc.conf` só com as linhas que mudam e rastreie o arquivo.
