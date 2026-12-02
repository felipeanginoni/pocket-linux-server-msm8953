# Tutorial — PocketLinuxServer no Asus ZenFone Max Shot (ZB634KL / A001D)

Ordem real do que foi feito. Troque `USUARIO`, `SENHA` e nomes de rede pelos seus. Comandos com `sudo` rodam no seu terminal; a senha nunca vai em script.

Pré-requisitos: PC Linux com `adb`, `fastboot`, `dtc`, `sgdisk`, `python3`; `pmbootstrap` ≥ 3.12 (com `kpartx`); aparelho com **bootloader desbloqueado** e depuração USB; cartão microSD (opcional, serve de rede de segurança).

## Fase 1 — Levantar o hardware (sem gravar nada)
1. Coletar com `adb`: `getprop`, `/proc/cpuinfo`, `/proc/partitions`, `ls /dev/block/by-name`, `dmesg`, `/sys/class/power_supply`.
2. Baixar o firmware oficial do modelo e extrair o `boot.img` (DTB do Android) e a `vendor` (`vendor.new.dat.br` + `vendor.transfer.list` → imagem; um script de 15 linhas em Python com `brotli` faz o papel do `sdat2img`).
3. **Root sem gravar**: patch do `boot.img` no Magisk e `fastboot boot magisk_patched.img` (só RAM). Dá o `adb root` para os próximos passos.
4. **Backup de todas as partições** com `dd` (por `adb exec-out su`), com `sha256`. Guarde fora do repositório: `persist` e `modem` têm IMEI e calibrações.
5. Ler o DT vivo (`/sys/firmware/fdt` → `dtc -I dtb -O dts`) e confirmar SoC, PMICs, Wi-Fi e painel.

## Fase 2 — lk2nd (segundo bootloader), sem gravar
1. `git clone https://github.com/msm8916-mainline/lk2nd` e compilar `lk2nd-msm8953`.
2. Acrescentar uma entrada em `lk2nd/device/dts/msm8953/` (`arquivos/lk2nd/sdm450-asus-a001d.dts`): `qcom,msm-id`, `qcom,board-id`, `lk2nd,match-panel` + nó do painel, teclas. Registrar em `rules.mk`.
3. `fastboot boot lk2nd-msm8953.img`. O aparelho deve se identificar pelo nome. Sem a regra de match por painel ele **não** mostra o modelo.

## Fase 3 — Kernel, device tree e pacote do pmaports (sem gravar)
1. `pmbootstrap init` (UI `console`, OpenRC). Criar os pacotes `linux-zen-msm8953` e `device-asus-a001d` em `device/testing/` (`arquivos/pmaports-*`).
2. Kernel: fork `msm8953-mainline/linux` (tag `v7.1.3-r0`) + `sdm450-asus-a001d.dts` (`arquivos/kernel/`), partindo do `sdm450-motorola-ali.dts`. Pontos que **precisam** ser do aparelho:
   - `gpio-reserved-ranges = <0 4>, <135 4>` (TrustZone). Sem isso o aparelho reinicia sozinho.
   - `cd-gpios` do cartão SD: `GPIO_ACTIVE_HIGH` (o Android usa flag 0).
   - reguladores: `s1` 870000–1156000, `l2` 1350000 fixo (câmera), resto como o do Moto G6 conferido contra o DT vivo.
   - `ramoops` no endereço que o lk2nd informa (`lk2nd.pass-ramoops`).
   - bateria limitada: `constant-charge-current-max-microamp = 1000000`, `voltage-max-design-microvolt = 4100000`.
3. Wi-Fi: `wcnss`/`iris` com `qcom,wcn3660b`; o firmware `WCNSS_qcom_wlan_nv.bin` sai da `vendor` (`/vendor/etc/wifi/`) e vai em `/lib/firmware/qcom/msm8953/asus/a001d/` (empacotado no `device-`). Não publique esse arquivo. O `APKBUILD` do `device-` espera `WCNSS_qcom_wlan_nv.bin`, `WCNSS_qcom_cfg.ini` e `WCNSS_wlan_dictionary.dat` na pasta do pacote: copie os seus para lá e rode `pmbootstrap checksum` antes do `build`.
4. Subir o pacote: `pmbootstrap checksum <pkg>`, `build <pkg>`, **aumentar `pkgrel` a cada mudança** (o pmbootstrap não rebuilda só porque o DTS mudou).
5. `pmbootstrap install` e `pmbootstrap flasher boot`. Sinal de sucesso: a interface USB sobe e `ping 172.16.42.1` responde. `pmos.debug-shell` no cmdline abre um telnet na porta 23 do initramfs.
6. Testar rootfs sem gravar no eMMC: gravar a imagem num microSD (por `nc` pela rede USB com `dd`, conferindo tipo `SD` e tamanho antes) e subir com `flasher boot`.

Teste cada peça pelo SSH: Wi-Fi (`wlan0`, `nmcli`), carga (`/sys/class/power_supply`), kernel com Docker (`zcat /proc/config.gz`: namespaces, cgroups, overlayfs, veth, bridge, NAT).

## Fase 4 — Instalar no eMMC (IRREVERSÍVEL)
> Antes de começar: backups das 34 partições conferidos **e** a GPT crua: `dd` dos 34 primeiros e dos 33 últimos setores do eMMC + `sgdisk --backup`.

Layout alvo (setores de 512 B), a partir da `userdata` de 52,4 GiB:

| Partição | Tamanho | Papel |
|---|---|---|
| `APD` → `pmos_boot` | 200 MiB | ext2: kernel, initramfs, `extlinux` |
| `userdata` | 16 GiB | Android (será apagado) |
| `pmos_root` (nova) | ~36 GiB | ext4, raiz do Linux |

A tabela deste aparelho tem 56 vagas e usa 55, então só cabe **uma** partição nova; a `pmos_boot` reaproveita a `APD` (não usada pelo Android). O LK aceita até 128 entradas.

1. **Ensaiar a GPT no PC** com um arquivo esparso (`truncate`), colando os setores do backup e rodando o mesmo `sgdisk`. Comparar a tabela e os bytes das entradas: só podem mudar os slots mexidos.
2. **Gravar o lk2nd na `boot`** (`fastboot flash boot`). Com ele na frente, o aparelho acha o `extlinux.conf` de qualquer ext2 > 16 MiB, **primeiro no cartão SD, depois no eMMC**.
3. `pmbootstrap config boot_size 512` (o `pmbootstrap` recusa menos) e `pmbootstrap install --split`: gera uma imagem de boot e outra de raiz.
4. Extrair o conteúdo da imagem de boot com `debugfs -R "rdump / dir"` (sem root) e empacotar em `tar`. O `mkfs.ext2` da `pmos_boot` usa o **mesmo UUID** da imagem (`-U`), para o `extlinux` continuar valendo.
5. **Etapa 1** (`arquivos/scripts/fase4b-etapa1.sh`): só a GPT. O script acha o eMMC por **tipo, tamanho e nome** (os nomes `mmcblk0/1` trocam entre boots), confere as partições, faz backup, simula e pede `GRAVAR`. **Reinicie com o cartão dentro** e confirme que sobe (prova de que o aboot aceita a tabela).
6. **Etapa 2** (`fase4b-etapa2.sh`): zera o início e o fim da `userdata`, formata e preenche a `pmos_boot`, grava a raiz na `pmos_root` conferindo o `sha256` de volta, `e2fsck`, `resize2fs`.
7. Tire o cartão, reinicie: o `lk2nd` acha o `extlinux` na `pmos_boot` e sobe o Linux do eMMC.

Como voltar: `sgdisk --load-backup=` da GPT original; Android: `fastboot flash boot` com a `boot` original + reset de fábrica. Se nem o fastboot abrir, só o EDL da Qualcomm (não testado).

## Fase 5 — Servidor
`apk add apache2 php-apache2 docker nodejs npm`, `rc-update add …`, ferramentas de linha de comando via Node (`npm i -g`), IP fixo (reserva por MAC no roteador), SSH por chave. Detalhes e testes de queda de energia: ainda a fazer.
