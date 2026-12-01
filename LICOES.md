# Lições e problemas — Asus A001D

| Sintoma | Causa | Correção |
|---|---|---|
| O kernel mainline "não dá sinal": o aparelho reinicia no Android sem log. | `gpio-reserved-ranges` copiado de outro aparelho. Os GPIOs 0–3 e 135–138 são da TrustZone (leitor de digital); tocar neles causa violação de XPU e *warm reset*. | `gpio-reserved-ranges = <0 4>, <135 4>` (mais os do aparelho de origem). Diagnóstico: corrigir só o DTB do boot e ver o USB subir. |
| `lk2nd` sobe mas não diz o modelo. | Sem regra de match. | `lk2nd,match-panel` + nó do painel detectado. |
| `mkbootimg.py` falha com `python3 -I`. | Módulo `gki` local. | Rodar sem `-I`. |
| `pmbootstrap build` diz "up to date" depois de mudar o DTS. | Só compara versão do pacote. | Aumentar `pkgrel`. |
| `pmbootstrap` falha em `umount .../sys/devices`. | Montagens de sysfs presos (compartilham superbloco). | `umount -l` dos pontos da árvore do chroot (de dentro para fora) e repetir. |
| `pmbootstrap install` recusa `boot_size 190`. | Exige ≥ 512 MiB. | Gerar com 512 e copiar só o conteúdo (~104 MiB) para a partição pequena. |
| Cartão SD detectado mas `error -110 whilst initialising SD card`. | `cd-gpios` com polaridade invertida. | O downstream usa flag 0 = ativo em nível alto → `GPIO_ACTIVE_HIGH`. Conferir `/sys/kernel/debug/gpio`. |
| Os nomes `mmcblk0` e `mmcblk1` trocam entre boots. | Ordem de probe. | Nunca escrever por nome: conferir `device/type` (MMC/SD) e o tamanho em setores. |
| Primeiro boot do rootfs parece travado (SSH fechado por ~2 min). | Chaves SSH e cartão lento. | Esperar até ~3 min. |
| `wlan0` não existe, firmware `-2`. | Faltava `WCNSS_qcom_wlan_nv.bin`. | Extrair da `vendor` do firmware oficial (`/vendor/etc/wifi/`). |
| Medidor mostra 77% com 4,12 V. | `fuel-gauge` com compatible `qcom,pmi8996-fg` (o chip é PMI8950). | Não confiar na %, limitar carga em 4,1 V e 1 A. |
| Dual boot por tecla (Android atrás do lk2nd). | O `continue` do lk2nd não inicia o Android no offset de 512 KiB da `boot`. | Não resolvido. Alternativa não testada: lk2nd na `recovery`. |
| `sgdisk: command not found` no Alpine. | O pacote `gptfdisk` só traz o `gdisk`. | `apk add sgdisk`. |
| Encolher a `userdata` do Android (criptografia em bloco). | `forcefdeorfbe=footer`: o rodapé fica no fim da partição. | Encolher a `userdata` apaga os dados; zerar início e fim e fazer reset de fábrica. |

## Regras que valeram a pena
- Nada é gravado antes da Fase 4: só `fastboot boot`.
- Backup da GPT crua **antes** de mexer na tabela, e ensaio num arquivo esparso.
- Cada gravação tem guarda no script: tipo + tamanho + nome do disco, início e tamanho das partições.
- Gravar em duas etapas: primeiro só a GPT, reiniciar com o cartão como rede de segurança, só depois as imagens.
