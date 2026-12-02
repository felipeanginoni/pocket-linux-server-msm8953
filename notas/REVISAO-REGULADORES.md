# Revisão dos reguladores — sdm450-asus-a001d.dts

> **Nota:** os dois ajustes (s1 e l2) já estão aplicados no DTS publicado. Os arquivos do levantamento citados abaixo (DT vivo e outros) não são publicados.

Revisão só leitura do bloco `&rpm_requests/regulators` (copiado do Moto G6 `sdm450-motorola-ali`) contra o aparelho real.

Fontes:
- `dtb-vivo.dts` (DT vivo do Android 9): nós `rpm-regulator-*`, `regulator-min/max-microvolt` (hex), e consumidores `qcom,*-voltage-level`.
- `downstream-00..27.dts`: as 28 variantes têm os mesmos valores do DT vivo para s1 e l2.
- `regulators-root.txt`: só tem os **nomes** (sem tensão). Serve para confirmar que existem os mesmos trilhos, não para medir valores.
- `kernel-ref/msm8953-asus-common.dtsi` (ZE520KL mainline, mesma marca).

## Veredito

**Seguro para gravar, com 2 ajustes recomendados (s1 e l2).** Nenhum regulador fica com tensão acima da real nem acima do limite de um consumidor. As duas diferenças pedem tensão **menor** que a real, em trilhos sem consumidor no DT mainline. Então não há risco de queimar nada, só de subtensão se um dia algo usar esses trilhos.

## Tabela de comparação (µV)

| Reg | DTS atual (Moto) | Real (DT vivo) | Situação |
|-----|------------------|----------------|----------|
| s1  | 795000–1081000   | 870000–1156000 (init 1000000) | **DIFERENTE**: corrigir |
| s3  | 1224000          | 1225000        | ok (passo do SMPS, igual a outros boards mainline) |
| s4  | 1900000–2050000  | 1900000–2050000 | ok |
| l1  | 1000000–1100000  | 1000000–1100000 | ok |
| l2  | 975000–1225000   | 1350000 fixo (`cam_vdig`) | **DIFERENTE**: corrigir |
| l3  | 925000           | 925000         | ok (USB `vdd`) |
| l5  | 1800000          | 1800000        | ok (eMMC vqmmc, WCNSS vddpx/vdddig) |
| l6  | 1800000          | 1800000        | ok |
| l7  | 1800000–1900000  | 1800000–1900000 | ok (USB pll, IRIS vddxo 1,8 V) |
| l8  | 2900000          | 2900000        | ok (eMMC vmmc 2,9 V) |
| l9  | 3000000–3300000  | 3000000–3300000 | ok (IRIS vddpa 3,3 V) |
| l10 | 2850000          | 2850000        | ok |
| l11 | 2950000          | 2950000        | ok (SD vmmc 2,95 V) |
| l12 | 1800000–2950000  | 1800000–2950000 | ok (SD vqmmc 1,8/2,95 V) |
| l13 | 3125000          | 3125000        | ok (USB dpdm) |
| l16 | 1800000          | 1800000        | ok |
| l17 | 2850000          | 2850000        | ok |
| l19 | 1200000–1350000  | 1200000–1350000 | ok (IRIS vddrfa 1,3 V) |
| l22 | 2800000–2850000  | 2800000–2850000 | ok |
| l23 | 975000–1225000   | 975000–1225000 | ok |

## Consumidores conferidos

| Consumidor | Trilho | Pedido no DT vivo | Faixa no DTS | ok? |
|------------|--------|-------------------|--------------|-----|
| sdhc_1 vmmc  | l8  | 2900000 | 2900000 | sim |
| sdhc_1 vqmmc | l5  | 1800000 | 1800000 | sim (HS400 exige 1,8 V) |
| sdhc_2 vmmc  | l11 | 2950000 | 2950000 | sim |
| sdhc_2 vqmmc | l12 | 1800000–2950000 | 1800000–2950000 | sim |
| USB PHY vdd / pll / dpdm | l3 / l7 / l13 | 925000 / 1800000 / 3125000 | iguais | sim |
| IRIS vddxo / vddrfa / vddpa / vdddig | l7 / l19 / l9 / l5 | 1,8 / 1,3 / 3,3 / 1,8 V | todos dentro | sim |
| Pronto vddpx | l5 | 1800000 | 1800000 | sim |

## Reguladores "faltando"

Nenhum que precise ser adicionado:
- **s2 / s7** (CX/MX, em "level"): no mainline ficam no `rpmpd` (power domains), não neste bloco. Igual ao DT vivo, que só os expõe como `*_level`.
- **s5** (APC/CPU): fora do RPM (SPMI + CPR, `&cpr` no `msm8953.dtsi`). Correto não estar aqui.
- **l4, l14, l15, l18, l20, l21**: não existem no DT vivo nem em `regulators-root.txt`. Correto não declarar.
- `l7_ao`, `s2_floor_level` etc. são votos downstream, sem equivalente mainline.

## Observações (sem ação obrigatória)

- O downstream marca `qcom,vdd-io-always-on` no eMMC (l5). O mainline não usa essa flag. O l5 é compartilhado com WCNSS e tem contagem de referência, então não deve desligar enquanto o eMMC estiver em uso. Se aparecer erro de eMMC depois de suspend, considerar `regulator-always-on` no l5.
- `s1` não tem consumidor no DT mainline. O valor de boot (1,0 V) cai dentro das duas faixas, então o kernel não mexe nele. O ajuste é para não deixar uma faixa errada de outro aparelho.
- `l2` alimenta o `cam_vdig` (câmera) no Asus. Sem driver de câmera, ele fica desligado. Com o valor do Moto, a câmera ficaria em subtensão (1,225 V contra 1,35 V). Não causa dano, mas deve ser corrigido antes de qualquer trabalho de câmera.
- O comentário `shortcut` pode ser removido depois do diff abaixo, porque todos os valores ficam conferidos.

## Diff proposto

```diff
--- a/kernel-ref/sdm450-asus-a001d.dts
+++ b/kernel-ref/sdm450-asus-a001d.dts
@@
-		/* shortcut: tensoes copiadas do Moto G6 (mesmo SoC/PMIC), revisar contra regulators-root.txt antes da Fase 4 */
+		/* tensoes conferidas contra o DT vivo do Android (dados/dtb-vivo.dts) */
 		pm8953_s1: s1 {
-			regulator-min-microvolt = <795000>;
-			regulator-max-microvolt = <1081000>;
+			regulator-min-microvolt = <870000>;
+			regulator-max-microvolt = <1156000>;
 		};
@@
 		pm8953_l2: l2 {
-			regulator-min-microvolt = <975000>;
-			regulator-max-microvolt = <1225000>;
+			/* cam_vdig no Asus (Moto usa 975-1225 mV) */
+			regulator-min-microvolt = <1350000>;
+			regulator-max-microvolt = <1350000>;
 		};
```
