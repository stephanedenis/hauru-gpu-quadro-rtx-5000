# Chantier MOK NVIDIA — dépôt `equipment-hauru`

Source : `system/migrations-2026/2026-10-31-nvidia-module-mok/`
<https://github.com/stephanedenis/equipment-hauru/tree/main/system/migrations-2026/2026-10-31-nvidia-module-mok>

## Ce qu'il faut retenir

- Le module noyau doit être reconstruit après **chaque nouveau noyau** :
  `01-construire-modules-nvidia.sh`.
- La clé « Hauru local NVIDIA module signing » est **déjà enrôlée** dans le MOK :
  plus besoin de passer par MokManager après une reconstruction.
- Vérification : `cat /sys/module/nvidia/version` doit égaler la version
  userspace (`580.196.07`), sinon `nvidia-smi` échoue.
- Script de contrôle après redémarrage : `02-verifier-apres-redemarrage.sh`.
