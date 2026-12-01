#!/bin/sh
# Fase 4b, etapa 1: SO a tabela GPT do eMMC (APD->pmos_boot, userdata 16 GiB, nova pmos_root).
# Rodar no celular: sudo sh ~/fase4b-etapa1.sh
set -e
# acha o eMMC por tipo MMC + tamanho exato; nunca pelo nome
E=""
for d in /sys/block/mmcblk?; do
  [ "$(cat $d/device/type)" = MMC ] && [ "$(cat $d/size)" = 122142720 ] && [ "$(cat $d/device/name)" = HCG8a4 ] && E=$(basename $d)
done
[ -n "$E" ] || { echo "ERRO: eMMC nao encontrado"; exit 1; }
DEV=/dev/$E
echo "eMMC = $DEV"
# confere que a tabela atual e a original (p52 APD, p55 userdata 52,4 GiB)
[ "$(cat /sys/block/$E/${E}p52/start)" = 11731984 ] && [ "$(cat /sys/block/$E/${E}p52/size)" = 409600 ] || { echo "ERRO: p52 diferente do esperado"; exit 1; }
[ "$(cat /sys/block/$E/${E}p55/start)" = 12338192 ] && [ "$(cat /sys/block/$E/${E}p55/size)" = 109804495 ] || { echo "ERRO: p55 diferente do esperado"; exit 1; }
[ "$(sgdisk -p $DEV | grep -c '^ *[0-9]')" = 55 ] || { echo "ERRO: nao ha 55 particoes"; exit 1; }
mkdir -p ~/gpt-backup
sgdisk --backup=$HOME/gpt-backup/pre-etapa1.bin $DEV
echo "backup novo em ~/gpt-backup/pre-etapa1.bin"
CMD="-d 55 -n 55:12338192:45892623 -t 55:1B81E7E6-F50D-419B-A739-2AEEF8DA3335 -u 55:3EE8E9DD-41E0-EB3A-EBE1-7C4A3310F2DF -c 55:userdata -n 56:45892624:122142686 -t 56:0FC63DAF-8483-4772-8E79-3D69D8477DE4 -c 56:pmos_root -c 52:pmos_boot"
echo "--- simulacao (nao grava):"
sgdisk -P $CMD $DEV | tail -3
printf 'Digite GRAVAR para escrever a GPT em %s: ' "$DEV"
read R
[ "$R" = GRAVAR ] || { echo "cancelado, nada foi gravado"; exit 1; }
sgdisk $CMD $DEV
sgdisk -v $DEV | tail -3
sgdisk -p $DEV | grep -E "Partition table holds|^ +(52|55|56) "
sync
echo "GPT gravada. Reinicie com o cartao SD DENTRO e confira que o Linux sobe."
