#!/usr/bin/env bash
# GPU calcul — 2× NVIDIA Quadro RTX 5000 (TU104GL, 16 Go)
#
# But         : identifier le composant et son état.
# Effets      : aucun (sortie standard uniquement).
# Mode d'emploi : scripts/01-identifier.sh
#
# Ce script est en lecture seule : il n'écrit ni ne modifie rien sur le
# système. Il peut être rejoué hors ligne, sans root, sauf mention
# explicite d'une commande privilégiée.


set -euo pipefail

HOTE="$(hostname)"
echo "=== ${HOTE} — GPU calcul — 2× NVIDIA Quadro RTX 5000 (TU104GL, 16 Go) ==="
echo "Date : $(date -Is)"
echo "Noyau: $(uname -r)"
echo
echo "--- Résumé ---"
(
  nvidia-smi
) 2>&1 || echo "(commande indisponible ou périphérique absent)"
echo
echo "--- Détail complet ---"
(
  nvidia-smi -q | grep -E 'Product Name|Serial Number|GPU UUID|VBIOS Version|Bus Location|Power Limit|Temperature|Fan Speed|ECC Mode' | head -40
) 2>&1 || echo "(commande indisponible ou périphérique absent)"
echo
echo "--- Topologie NVLink ---"
(
  nvidia-smi topo -m
) 2>&1 || echo "(commande indisponible ou périphérique absent)"
echo
echo "--- NVLink ---"
(
  nvidia-smi nvlink -s
) 2>&1 || echo "(commande indisponible ou périphérique absent)"
echo
echo "--- Liens PCIe ---"
(
  for d in 0000:03:00.0 0000:04:00.0; do echo "$d $(cat /sys/bus/pci/devices/$d/current_link_speed) x$(cat /sys/bus/pci/devices/$d/current_link_width) max $(cat /sys/bus/pci/devices/$d/max_link_speed)"; done
) 2>&1 || echo "(commande indisponible ou périphérique absent)"
echo
echo "--- Versions ---"
(
  cat /proc/driver/nvidia/version; cat /sys/module/nvidia/version
) 2>&1 || echo "(commande indisponible ou périphérique absent)"
echo
echo "--- Modules chargés ---"
(
  lsmod | grep -E '^nvidia'
) 2>&1 || echo "(commande indisponible ou périphérique absent)"
echo
echo "--- Erreurs noyau ---"
(
  journalctl -k -b 2>/dev/null | grep -iE 'nvidia|nvrm|API mismatch' | tail -30 || true
) 2>&1 || echo "(commande indisponible ou périphérique absent)"
echo
echo "=== fin ==="
