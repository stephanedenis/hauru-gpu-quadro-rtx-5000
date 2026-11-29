#!/usr/bin/env bash
# GPU calcul — 2× NVIDIA Quadro RTX 5000 (TU104GL, 16 Go)
#
# But         : contrôler la santé du composant.
# Effets      : aucun (sortie standard uniquement).
# Mode d'emploi : scripts/02-sante.sh
#
# Ce script est en lecture seule : il n'écrit ni ne modifie rien sur le
# système. Il peut être rejoué hors ligne, sans root, sauf mention
# explicite d'une commande privilégiée.


set -euo pipefail

HOTE="$(hostname)"
echo "=== Santé — GPU calcul — 2× NVIDIA Quadro RTX 5000 (TU104GL, 16 Go) ==="
echo "Date : $(date -Is)"
echo
echo "--- Températures et ventilateurs ---"
(
  nvidia-smi --query-gpu=index,temperature.gpu,fan.speed,power.draw,clocks.current.graphics,utilization.gpu --format=csv
) 2>&1 || echo "(mesure indisponible)"
echo
echo "--- Throttle thermique ---"
(
  nvidia-smi -q -d PERFORMANCE | grep -E 'Slowdown|Active' | head -20
) 2>&1 || echo "(mesure indisponible)"
echo
echo "--- Erreurs Xid ---"
(
  journalctl -k -b 2>/dev/null | grep -iE 'Xid|NVRM' | tail -20 || true
) 2>&1 || echo "(mesure indisponible)"
echo
echo "--- Processus GPU ---"
(
  nvidia-smi --query-compute-apps=pid,process_name,used_memory --format=csv
) 2>&1 || echo "(mesure indisponible)"
echo
echo "--- Limite de puissance ---"
(
  nvidia-smi --query-gpu=index,power.limit,power.default_limit --format=csv
) 2>&1 || echo "(mesure indisponible)"
echo
echo "--- État MOK ---"
(
  mokutil --list-enrolled 2>/dev/null | grep -A1 'Hauru local'
) 2>&1 || echo "(mesure indisponible)"
echo
echo "=== fin ==="
