# FASE 4 - lk2nd + dual boot (asus-a001d, MSM8953)

> **Nota histórica:** pesquisa feita antes da instalação. As inferências sobre dual boot (Android no offset de 512 KiB) **não se confirmaram** no aparelho; o resultado real está em `../LICOES.md` e `../TUTORIAL.md`.

Legenda: [CONFIRMADO] = dito na doc/codigo citado; [INFERENCIA] = deducao minha, validar antes de gravar.
Aviso: wiki.postmarketos.org, docs.postmarketos.org e pkgs.postmarketos.org responderam 301 para dominios *.nura.eco. NAO segui (dominio nao verificado). Informacoes da wiki abaixo vem so de resumos de busca.

## (a) boot x recovery; nomes; tecla do menu
- [CONFIRMADO] A doc de instalacao manda gravar lk2nd.img em `boot` (`fastboot flash boot lk2nd.img`; Heimdall/EDL tambem em boot). Atualizacoes depois: `fastboot flash lk2nd lk2nd.img` (particao `lk2nd`). Recovery so e uma combinacao de teclas. https://github.com/msm8916-mainline/lk2nd (README)
- [CONFIRMADO] lk2nd roda como "secondary": empacotado como boot image Android, carregado pelo bootloader original. README acima.
- [CONFIRMADO] Teclas: Vol- no boot = fastboot; Vol+ = recovery. Menu: "Volume keys to navigate. Power key to select." https://docsearch.algolia.com/mcp/docs/repo/msm8916-mainline/lk2nd
- [CONFIRMADO] Imagem Android do SO pode ficar na `boot` com offset de 512 KiB (`fastboot flash boot boot.img` ja grava com esse offset). https://github.com/msm8916-mainline/lk2nd/blob/main/Documentation/boot.md
- [INFERENCIA] Se lk2nd ocupa `boot`, o boot.img stock do Android sai de la; entao Android precisa estar no offset de 512 KiB da `boot` (re-gravar o boot.img stock com `fastboot flash boot`) ou lk2nd ir para `recovery`. Nenhuma doc que li descreve lk2nd em `recovery`; confirmar no wiki/page do asus-a001d. Nomes exatos das entradas Android/Linux no menu: NAO encontrei na doc.

## (b) padrao
- [CONFIRMADO] lk2nd le /extlinux/extlinux.conf de particao ext2 (qualquer particao >16 MiB e a `boot` com offset 512k). Comandos: label, default, linux/kernel, initrd, fdt/devicetree, fdtdir, append, fdtoverlays. Ignora comandos desconhecidos e "sempre boota o label default". boot.md acima.
- [INFERENCIA] Linux por padrao = extlinux.conf em pmos_boot com `default`; Android por tecla (menu/Vol) ou quando nao ha extlinux. Se segurar tecla abre o menu e Android aparece como opcao nao esta confirmado. Ver tambem a pagina Dual Booting/WiP (resumo de busca: lk2nd mantem compat. com boot.img Android e boota Android salvo se houver SD pmOS): https://wiki.postmarketos.org/wiki/Dual_Booting/WiP (nao lida na integra por causa do redirect).

## (c) deviceinfo / pmbootstrap
- [CONFIRMADO] Codigo pmb/flasher/variables.py: para metodo `fastboot*`, PARTITION_KERNEL = `flash_fastboot_partition_kernel` (padrao `boot`); PARTITION_ROOTFS = `flash_fastboot_partition_rootfs`, senao `flash_fastboot_partition_system`, padrao `userdata`. `--partition X` na CLI sobrescreve kernel/rootfs/vbmeta/dtbo. https://gitlab.com/postmarketOS/pmbootstrap/-/raw/master/pmb/flasher/variables.py
- [CONFIRMADO] pmb/config: flasher `fastboot` (acoes flash_rootfs, flash_kernel, flash_vbmeta, flash_dtbo, boot, flash_lk2nd) e `fastboot-bootpart` (split: True; flash_rootfs, flash_kernel, flash_boot). https://gitlab.com/postmarketOS/pmbootstrap/-/raw/master/pmb/config/__init__.py
- [CONFIRMADO] Exemplo `pmbootstrap flasher flash_rootfs --partition userdata`: https://gitlab.com/postmarketOS/pmbootstrap/-/work_items/2274
- [CONFIRMADO] device-qcom-msm8953: flash_method="fastboot", generate_extlinux_config="true", boot_filesystem="ext2" (extlinux gerado para lk2nd novo). https://gitlab.com/postmarketOS/pmaports/-/raw/master/device/testing/device-qcom-msm8953/deviceinfo ; MR https://gitlab.com/postmarketOS/pmaports/-/merge_requests/4999
- [CONFIRMADO] `pmbootstrap install --split` gera imagens separadas boot e root (labels pmOS_boot / pmOS_root, boot ext2 por padrao). https://wiki.postmarketos.org/wiki/Split_installation (via busca) ; codigo pmb/install/__init__.py
- [INFERENCIA] Plano: `install --split`; gravar boot.img/pmOS_boot em `pmos_boot` e rootfs em `pmos_root` com `fastboot flash pmos_boot <img>` e `fastboot flash pmos_root <img>` (ou `--partition pmos_root`; ou deviceinfo flash_fastboot_partition_rootfs="pmos_root" no device package local). Se criar as particoes novas via sgdisk/parted a partir do userdata encolhido, fazer isso fora do pmbootstrap. flash_fastboot_partition_boot nao apareceu no codigo lido (so kernel/rootfs/vbmeta/dtbo); como pmbootstrap trata "boot partition" no fastboot-bootpart nao foi lido.

## (d) rootfs por UUID
- [CONFIRMADO parcial] pmbootstrap grava fstab com boot por UUID e root por UUID= (blkid) e roda mkinitfs "para passar UUIDs ao cmdline". codigo pmb/install/__init__.py
- [INFERENCIA] extlinux.conf `append` leva pmos_boot_uuid=/pmos_root_uuid= (convencao do initramfs do pmOS); o initramfs acha as particoes por esses UUID e monta. Nao consegui ler o initramfs (403). lk2nd em si nao monta rootfs: so le o extlinux e passa kernel/initrd/cmdline.
- Atencao [CONFIRMADO] limite de memoria de boot do lk2nd: 50 MiB (kernel+initrd+dtb), falha se exceder.

## (e) riscos e volta atras
- [INFERENCIA] Riscos: gravar lk2nd na particao errada/ sobrescrever `boot` sem backup; mexer na GPT (encolher userdata/criar particoes) com erro = aparelho sem userdata; fastboot "Couldn't parse partition size" -> usar `fastboot flash:raw boot lk2nd.img` (CONFIRMADO em busca sobre docs lk2nd). Brick duro so se tocar em sbl/aboot/etc.; nao mexer nelas. Locked bootloader / vbmeta: nao verificado para o a001d.
- Voltar: [INFERENCIA] ter backup (dd) de boot, recovery, GPT e userdata ANTES; reflash do boot.img stock via fastboot restaura Android; Android ainda precisa da userdata original redimensionada (factory reset pode ser necessario). Ter firmware Asus completo e EDL disponivel.
