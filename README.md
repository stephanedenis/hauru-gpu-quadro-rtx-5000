# GPU calcul — 2× NVIDIA Quadro RTX 5000 (TU104GL, 16 Go)

> **En une phrase.** Deux Quadro RTX 5000 reliées par NVLink, sans écran branché, exclusivement dédiées au calcul CUDA et à Drave ; le GPU 0 est plafonné à 180 W pour contenir sa température.

**Fiche autonome** : tout ce qui est nécessaire pour identifier, diagnostiquer, remplacer et remettre en service ce composant de **Hauru** sans Internet. Dernière vérification : **2026-11-29** — openSUSE Tumbleweed (snapshot 20260919), noyau `7.2.6-1-default`.

> ⚠️ Les cartes sont **réservées à Drave** : tout serveur d'inférence local (`ollama`, `llama-server`) est arrêté par `hauru-gpu-guard`. Ne pas relancer un service GPU sans accord explicite.
>
> ⚠️ Le module noyau NVIDIA doit être **de la même version que l'userspace** (`580.196.07`) et signé pour Secure Boot. Un `API mismatch` dans `dmesg` signifie que le module a été reconstruit pour un autre noyau.

## 1. Identité

| Champ | Valeur |
|---|---|
| **Cartes** | 2× NVIDIA Quadro RTX 5000, GPU TU104GL, révision `a1` |
| **PCI** | `10de:1eb0`, sous-système Dell `129f` |
| **Bus** | GPU 0 = `03:00.0` (slot 2, NUMA 0) ; GPU 1 = `04:00.0` (slot 4, NUMA 0) |
| **Séries** | GPU 0 = `1322920014691` ; GPU 1 = `1321621086246` |
| **UUID** | GPU 0 = `GPU-ff8cc368-1bb8-ccef-8a76-4d17375e212e` ; GPU 1 = `GPU-bd161106-3e3e-c50f-161a-2550ab688ce2` |
| **VBIOS** | GPU 0 = `90.04.4A.00.08` ; GPU 1 = `90.04.99.00.03` |
| **Mémoire** | 16 Go GDDR6 par carte (448 Go/s) |
| **NVLink** | **actif** entre les deux cartes : 25,781 Go/s par lien |
| **Pilote** | NVIDIA `580.196.07` (userspace et module noyau alignés) |
| **CUDA** | 13.0 (`nvcc` V13.0.88) |
| **Limite de puissance** | GPU 0 = **180 W** (service `hauru-thermal`) ; GPU 1 = 230 W |
| **Affichage** | Aucune sortie utilisée ; X ne charge pas le module `nvidia` |
| **ECC** | Désactivé (`ecc.mode.current = Disabled`) |

## 2. Rôle et emplacement dans la machine

Les deux Quadro forment le **calcul lourd** de Hauru : entraînement et inférence Drave, CUDA, éventuellement rendu. Elles ne pilotent aucun écran — l'affichage est confié à la Radeon — ce qui évite les conflits entre pilotes et laisse toute la VRAM aux calculs.

Le lien **NVLink** est établi entre les deux cartes (`nvidia-smi topo -m` affiche `NV1`). Il permet les transferts peer-to-peer et un accès mémoire unifié si l'application l'exploite ; ce n'est pas automatique pour un programme CUDA naïf.

### Emplacement

Deux cartes double largeur dans les slots PCIe du CPU 1 (NUMA 0), séparées par un slot libre. Le GPU 0 est **celui du haut** : il aspire l'air chaud du GPU 1 et chauffe davantage (87 °C avant le plafond de 180 W, 83–85 °C après).

Chaque carte est alimentée par le connecteur PCIe de la carte mère ; vérifier les connecteurs 8 broches / 6 broches sur la carte avant tout démontage. Les sorties DisplayPort et USB-C ne sont pas câblées.

## 3. Caractéristiques techniques

| Caractéristique | Valeur |
|---|---|
| **Architecture** | Turing TU104, 12 nm |
| **CUDA cores** | 3 072 par carte |
| **Tensor cores** | 384 par carte (2e génération) |
| **RT cores** | 48 par carte |
| **Mémoire** | 16 Go GDDR6, bus 256 bits, 448 Go/s |
| **Puissance** | **230 W TGP** par carte ; **265 W** de consommation totale de la carte (datasheet) |
| **Connecteurs** | 4× DisplayPort 1.4 + 1× VirtualLink USB-C (non utilisés) ; alimentation par câble **8 broches → 2× 6 broches** |
| **NVLink** | 1 pont 2 voies, 25,781 Go/s par lien (50 Go/s bidirectionnel) |
| **PCIe** | Gen3 ×16 (le lien descend en Gen1 au repos : `nvidia-smi` l'affiche) |
| **Refroidissement** | Turbine simple, ventilateur automatique |
| **Températures** | 29–31 °C au repos ; 83–85 °C sous charge pour le GPU 0 |

## 4. Pilotes, firmware et configuration

| Élément | Valeur |
|---|---|
| **Module noyau** | `nvidia`, `nvidia_modeset`, `nvidia_drm`, `nvidia_uvm` |
| **Version** | `580.196.07` — `vermagic 7.2.6-1-default` |
| **Signature** | clé MOK « Hauru local NVIDIA module signing », enrôlée |
| **Installation** | RPM `nvidia-driver-G06` + reconstruction locale si le kmp est en retard |
| **Script de reconstruction** | `system/migrations-2026/2026-10-31-nvidia-module-mok/01-construire-modules-nvidia.sh` |
| **Réservation** | `system/gpu/hauru-gpu-guard` + timer utilisateur |
| **Thermique** | `system/thermal/hauru-thermal` + `hauru-thermal.service` |

Le module est chargé avec `nvidia_drm` mais **aucun `modeset=1`** n'est nécessaire puisque X n'utilise pas NVIDIA. Vérifications :

```bash
cat /proc/driver/nvidia/version
cat /sys/module/nvidia/version
nvidia-smi --query-gpu=name,driver_version,vbios_version --format=csv
```

Après un nouveau noyau, relancer `01-construire-modules-nvidia.sh` : la clé MOK étant déjà enrôlée, aucun passage par MokManager n'est requis.

## 5. Diagnostic

`nvidia-smi` fonctionne sans root. Les détails PCIe et les erreurs de module sont dans `dmesg` ; `lspci -vv` exige root pour les capacités, mais `sysfs` donne le lien négocié.

Le script [`scripts/01-identifier.sh`](scripts/01-identifier.sh) rejoue l'identification ; [`scripts/02-sante.sh`](scripts/02-sante.sh) contrôle la santé. Les deux sont en **lecture seule**.

**Résumé**

```bash
nvidia-smi
```

**Détail complet**

```bash
nvidia-smi -q | grep -E 'Product Name|Serial Number|GPU UUID|VBIOS Version|Bus Location|Power Limit|Temperature|Fan Speed|ECC Mode' | head -40
```

**Topologie NVLink**

```bash
nvidia-smi topo -m
```

**NVLink**

```bash
nvidia-smi nvlink -s
```

**Liens PCIe**

```bash
for d in 0000:03:00.0 0000:04:00.0; do echo "$d $(cat /sys/bus/pci/devices/$d/current_link_speed) x$(cat /sys/bus/pci/devices/$d/current_link_width) max $(cat /sys/bus/pci/devices/$d/max_link_speed)"; done
```

**Versions**

```bash
cat /proc/driver/nvidia/version; cat /sys/module/nvidia/version
```

**Modules chargés**

```bash
lsmod | grep -E '^nvidia'
```

**Erreurs noyau**

```bash
journalctl -k -b 2>/dev/null | grep -iE 'nvidia|nvrm|API mismatch' | tail -30 || true
```

## 6. Pannes connues et remèdes

**GPU 0 à 87 °C et throttle** — le radiateur du haut aspire l'air du GPU 1. Le plafond 180 W supprime le throttle ; le correctif physique reste le soufflage du radiateur et l'espacement des cartes. Voir `system/thermal/MESURES-2026-11-02.md`.

**`API mismatch` après un noyau** — le module n'est pas celui de l'userspace. Reconstruire avec le script dédié, puis redémarrer ; ne pas charger `nouveau` en parallèle.

**Module non signé / Secure Boot** — `nvidia-smi` échoue avec « No devices were found ». Vérifier `mokutil --sb-state` et `dmesg | grep -i module`, puis resigner avec la clé MOK.

**kmp du dépôt en retard** — la version `580.196.07_k7.2.11_1` cible un noyau absent ; c'est structurel sur Tumbleweed. Le script local reconstruit pour le noyau courant.

**CUDA 13 et GCC 16** — `nvcc` refuse GCC 16 (`unsupported GNU version`). Pour libfreenect2, CUDA a été désactivé ; pour un projet CUDA, utiliser `-ccbin g++-15` ou une image de conteneur.

**ECC désactivé** — les Quadro RTX 5000 peuvent activer l'ECC au prix d'une partie de la VRAM et d'un redémarrage. Ne pas l'activer sans test de performance.

**NVLink non exploité** — `NV1` signifie que le lien existe, pas que l'application l'utilise. Vérifier `nvidia-smi nvlink -s` et le code (peer access).

**Ventilateur à 100 % sans effet** — mesuré : 3 617 tr/min, température inchangée. Le levier efficace est la puissance, pas la vitesse.

## 7. Remplacer ou remettre en service

1. Hors tension, bracelet antistatique, débrancher les connecteurs d'alimentation PCIe avant de déverrouiller le loquet du slot.
2. Repérer les deux cartes : GPU 0 = bus `03:00.0`, GPU 1 = `04:00.0`. Après remplacement, l'ordre peut changer ; `nvidia-smi` réattribue les index selon le bus.
3. Remonter le pont NVLink uniquement si les deux cartes sont présentes et de même modèle ; sans pont, `nvidia-smi topo -m` affiche `SYS` au lieu de `NV1`.
4. Redémarrer, vérifier `nvidia-smi`, `nvidia-smi topo -m`, `nvidia-smi nvlink -s`, puis relancer `hauru-thermal.service` (le plafond 180 W est volatil).
5. Si le module ne se charge pas : `dmesg | grep -i nvidia`, vérifier la signature, puis reconstruire. Ne pas installer un pilote `.run` par-dessus les RPM sans désinstaller proprement.

## 8. Références hors-ligne

Les fichiers listés ci-dessous sont versionnés dans [`references/`](references/). Les URL et empreintes sont dans [`references/SOURCES.md`](references/SOURCES.md).

| Référence | Usage | Fichier local |
|---|---|---|
| Datasheet NVIDIA Quadro RTX 5000 | spécifications, sorties, alimentation | `nvidia-quadro-rtx-5000-datasheet.pdf` |
| Guide d'installation rapide Quadro RTX | alimentation, connecteurs, montage | `nvidia-quadro-rtx-qsg.pdf` |
| Notes de version pilote 580.196.07 | correctifs, noyaux supportés | `nvidia-driver-580.196.07-release-notes.pdf` |
| Chantier MOK du dépôt parent | reconstruction et enrôlement | `lien-equipment-hauru-mok.md` |

## 9. Journal des interventions

## 2026-11-29 — création de la fiche

- `nvidia-smi` OK sur les deux cartes, pilote `580.196.07`, NVLink `NV1` à 25,781 Go/s.
- GPU 0 plafonné à 180 W, GPU 1 à 230 W ; températures au repos 31 °C / 29 °C.
- ECC désactivé, aucune sortie d'affichage utilisée.


---

## 10. Naviguer dans le corpus

| Document | Contenu |
|---|---|
| [`equipment-hauru/hardware/README.md`](https://github.com/stephanedenis/equipment-hauru/blob/main/hardware/README.md) | index des cartes, topologie et schéma de bus |
| [`equipment-hauru/docs/AUTONOMIE-HORS-LIGNE.md`](https://github.com/stephanedenis/equipment-hauru/blob/main/docs/AUTONOMIE-HORS-LIGNE.md) | fonctionnement prolongé sans Internet, sauvegardes, vérifications |
| [`equipment-hauru/AGENTS.md`](https://github.com/stephanedenis/equipment-hauru/blob/main/AGENTS.md) | état de la machine et pièges connus |

> **Cette fiche est autonome.** Les manuels constructeur sont dans
> [`references/`](references/) avec leurs empreintes SHA-256 : si un lien
> externe meurt, la copie locale reste la source de vérité.

*Fiche générée le 2026-11-29 — toute modification manuelle doit être reportée dans
le générateur `scripts/hardware/cartes/` du dépôt parent.*
