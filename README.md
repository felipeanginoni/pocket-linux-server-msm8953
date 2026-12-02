# PocketLinuxServer — Linux em celulares Qualcomm MSM8953

*postmarketOS (kernel mainline) em celulares Qualcomm MSM8953. Primeiro aparelho testado: Asus ZenFone Max Shot (ZB634KL / A001D).*

> Projeto independente, sem vínculo com Asus, Qualcomm, Google ou postmarketOS. As marcas citadas pertencem aos seus donos e aparecem só para indicar compatibilidade. Use por sua conta e risco.

Port de um Linux nativo (postmarketOS, kernel mainline `msm8953`) para um celular Android antigo, para usá-lo como **servidor local** (Apache, PHP, Docker, Node). O Linux sobe sozinho do eMMC, sem cartão SD, pelo `lk2nd`.

> Estado: **funcionando** — kernel, rede USB, Wi-Fi, SSH, eMMC, carga da bateria. Não testado ainda: queda de energia, Docker em uso real, limite de carga.

## Aparelho testado

| | |
|---|---|
| Modelo | Asus ZenFone Max Shot — **ZB634KL**, código **A001D** |
| SoC | Qualcomm **SDM450** (família MSM8953), 4× + 4× Cortex-A53 |
| PMICs | PM8953 + PMI8950 |
| RAM / eMMC | 4 GB (3,5 GB úteis) / 64 GB (58,2 GiB) |
| Wi-Fi | WCNSS/Pronto (driver `wcn36xx`), só 2,4 GHz |
| Painel | TCL FT8719 1080×2280 (não usado: o port roda "sem tela") |
| Android de origem | 9 (Pie), kernel 3.18.120, firmware WW-16.14.2009.319 |
| Bootloader | desbloqueado (pré-requisito) |

## Serve para qualquer aparelho?

**O método serve para vários, os arquivos não.**

- **Serve (com adaptações)** para aparelhos Qualcomm da família **MSM8953 / SDM450 / SDM632 / APQ8053** com bootloader desbloqueável, porque o kernel `msm8953-mainline` e o `lk2nd` cobrem toda a família. O que muda por aparelho:
  - o **device tree** (`sdm450-asus-a001d.dts`): reguladores, GPIOs, botões, painel, bateria;
  - a **entrada do lk2nd** (identificação por `msm-id`, `board-id` e painel);
  - o **firmware do Wi-Fi** (NV de calibração, extraído do firmware original);
  - o **layout de partições** (`APD`, `userdata`… variam por fabricante).
- **Não serve** para outras famílias (outro SoC) sem refazer o port, nem para bootloader bloqueado.
- **Armadilha que quase todo aparelho da família tem:** GPIOs reservados pela TrustZone (aqui, 0–3 e 135–138). Tocar neles reinicia o aparelho sem log. Veja `LICOES.md`.

## O que tem aqui

- `TUTORIAL.md` — passo a passo completo, em fases, com os comandos.
- `LICOES.md` — os erros que apareceram, a causa e a correção.
- `arquivos/` — DTS do kernel, entrada do lk2nd, pacotes do pmaports (`device-` e `linux-`), scripts de reparticionamento.
- `notas/` — pesquisa do lk2nd e revisão dos reguladores.

**Os scripts em `arquivos/scripts/` valem só para a instalação em que foram usados:** setores, GUIDs, UUID e `sha256` são dela. Em outro aparelho ou outra imagem eles abortam; use-os como modelo, recalcule os valores e não remova as verificações.

**Não estão publicados (de propósito):** backups das partições (`persist` e `modem` têm dados do aparelho e IMEI), o número de série, o arquivo de calibração do Wi-Fi e senhas.

## Avisos

- **Apaga o Android.** O dual boot por tecla **não funcionou** (o `lk2nd` não inicia o Android que fica no offset de 512 KiB da `boot`). Para voltar: regravar a `boot` original e fazer reset de fábrica.
- **Risco real de brick** ao editar a tabela de partições (GPT). Faça backup cru da GPT e das partições antes. O modo de emergência (EDL) não foi testado neste aparelho.
- A bateria fica ligada 24/7: o port limita a carga a 4,1 V e 1 A. A porcentagem exibida está errada (driver do fuel gauge).
- Tudo aqui é feito por sua conta e risco.

## Licenças

Cada arquivo mantém a licença do seu cabeçalho (`SPDX`):
- `arquivos/kernel/*.dts` e `arquivos/lk2nd/*.dts`: **BSD-3-Clause**.
- `arquivos/pmaports-kernel/config-*`: **GPL-2.0-only** (configuração do kernel Linux).
- `APKBUILD`: licença declarada em cada um (`license=`).
- Scripts e demais arquivos de código sem cabeçalho: **MIT** (veja `LICENSE`).
- Textos (`README`, `TUTORIAL`, `LICOES`, `notas/`): [**CC BY 4.0**](https://creativecommons.org/licenses/by/4.0/) — reutilize citando a fonte.
