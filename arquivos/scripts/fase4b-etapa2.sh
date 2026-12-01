#!/bin/sh
# Fase 4b, etapa 2: zera userdata nova, formata pmos_boot (ex-APD), grava boot e raiz no eMMC.
# Troque USUARIO pelo seu usuario do pmOS (onde estao boot.tar e root.img).
# Rodar no celular: sudo sh ~/fase4b-etapa2.sh   (precisa de ~/boot.tar e ~/root.img)
set -e
RSHA=2b333db5c8397fd85a2a6d772b105ab8056ee9b5c2e5f9134a36cc819ae40003
BSHA=e31a851bca38bd705dbb6e735b9a57b10c3cf18a2700e0591a3c838f23ec8f59
RSIZE=905969664
BUUID=61c9e044-00d7-49c4-b767-d95a2a0e26f7
E=""
for d in /sys/block/mmcblk?; do
  [ "$(cat $d/device/type)" = MMC ] && [ "$(cat $d/size)" = 122142720 ] && [ "$(cat $d/device/name)" = HCG8a4 ] && E=$(basename $d)
done
[ -n "$E" ] || { echo "ERRO: eMMC nao encontrado"; exit 1; }
P=/dev/$E
chk(){ [ "$(cat /sys/block/$E/${E}p$1/start)" = "$2" ] && [ "$(cat /sys/block/$E/${E}p$1/size)" = "$3" ] || { echo "ERRO: p$1 diferente do esperado"; exit 1; }; }
chk 52 11731984 409600
chk 55 12338192 33554432
chk 56 45892624 76250063
# a raiz atual NAO pode estar no eMMC
case "$(awk '$2=="/"{print $1}' /proc/mounts)" in ${P}p*) echo "ERRO: / esta no eMMC"; exit 1;; esac
[ "$(sha256sum /home/USUARIO/boot.tar | cut -d' ' -f1)" = "$BSHA" ] || { echo "ERRO: boot.tar corrompido"; exit 1; }
[ "$(sha256sum /home/USUARIO/root.img | cut -d' ' -f1)" = "$RSHA" ] || { echo "ERRO: root.img corrompido"; exit 1; }
echo "eMMC=$P  arquivos conferidos"
printf 'Digite GRAVAR para escrever em %sp52, p55 e p56: ' "$P"
read R
[ "$R" = GRAVAR ] || { echo "cancelado, nada foi gravado"; exit 1; }
echo "[1/5] zerando userdata (inicio 16 MiB, fim 1 MiB)"
dd if=/dev/zero of=${P}p55 bs=1M count=16 2>&1 | tail -1
dd if=/dev/zero of=${P}p55 bs=1M seek=16383 count=1 2>&1 | tail -1
echo "[2/5] formatando pmos_boot (ext2)"
mkfs.ext2 -q -F -b 4096 -L pmOS_boot -U $BUUID ${P}p52
mkdir -p /mnt/pmboot && mount ${P}p52 /mnt/pmboot
echo "[3/5] copiando boot"
tar -C /mnt/pmboot -xf /home/USUARIO/boot.tar
sync
ls /mnt/pmboot | tr '\n' ' '; echo
grep -c "pmos_boot_uuid=$BUUID" /mnt/pmboot/extlinux/extlinux.conf
umount /mnt/pmboot
echo "[4/5] gravando raiz (864 MiB) em p56"
dd if=/home/USUARIO/root.img of=${P}p56 bs=4M 2>&1 | tail -1
sync
GOT=$(head -c $RSIZE ${P}p56 | sha256sum | cut -d' ' -f1)
[ "$GOT" = "$RSHA" ] || { echo "ERRO: raiz gravada difere do arquivo"; exit 1; }
echo "raiz conferida por sha256"
echo "[5/5] e2fsck e resize2fs"
e2fsck -f -y ${P}p56 | tail -2
resize2fs ${P}p56 | tail -1
sync
echo "PRONTO. Tire o cartao SD e reinicie para testar o Linux do eMMC."
