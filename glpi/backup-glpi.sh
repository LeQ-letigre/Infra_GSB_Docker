#!/bin/bash

##############################################
# Script de backup GLPI Database
# Usage: ./backup-glpi.sh [nom_optionnel]
##############################################

# Couleurs pour l'affichage
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
RED='\033[0;31m'
NC='\033[0m' # No Color

# Configuration
CONTAINER_NAME="glpi-mariadb"
DB_USER="glpi"
DB_PASSWORD="glpipassword"
DB_NAME="glpi"
BACKUP_DIR="/root/adminbox/Glpi/dumps"

# Nom personnalisé optionnel (ex: ./backup-glpi.sh prod_avant_maj)
CUSTOM_NAME="${1:-backup}"
BACKUP_FILE="${BACKUP_DIR}/glpidb_${CUSTOM_NAME}.sql"

echo -e "${YELLOW}🔄 Démarrage du backup GLPI...${NC}"

# Vérifier que le conteneur existe et est actif
if ! docker ps --format '{{.Names}}' | grep -q "^${CONTAINER_NAME}$"; then
    echo -e "${RED}❌ Erreur: Le conteneur ${CONTAINER_NAME} n'est pas en cours d'exécution${NC}"
    echo -e "${YELLOW}💡 Lancez d'abord: docker compose up -d${NC}"
    exit 1
fi

# Créer le dossier de backup s'il n'existe pas
mkdir -p "${BACKUP_DIR}"

# Effectuer le dump
echo -e "${YELLOW}📦 Export de la base '${DB_NAME}'...${NC}"
docker exec "${CONTAINER_NAME}" mysqldump \
    -u "${DB_USER}" \
    -p"${DB_PASSWORD}" \
    --single-transaction \
    --routines \
    --triggers \
    --add-drop-table \
    "${DB_NAME}" > "${BACKUP_FILE}.tmp"

# Vérifier que le dump a réussi
if [ $? -ne 0 ]; then
    echo -e "${RED}❌ Erreur lors du dump de la base de données${NC}"
    rm -f "${BACKUP_FILE}.tmp"
    exit 1
fi

# Ajouter "USE glpi;" au début (nécessaire pour l'auto-restore)
echo "USE ${DB_NAME};" | cat - "${BACKUP_FILE}.tmp" > "${BACKUP_FILE}"
rm -f "${BACKUP_FILE}.tmp"

# Vérifier la taille du fichier
FILE_SIZE=$(du -h "${BACKUP_FILE}" | cut -f1)

echo -e "${GREEN}✅ Backup réussi !${NC}"
echo -e "${GREEN}📁 Fichier: ${BACKUP_FILE}${NC}"
echo -e "${GREEN}📊 Taille: ${FILE_SIZE}${NC}"

# Afficher les 5 derniers backups
echo ""
echo -e "${YELLOW}📚 Derniers backups disponibles:${NC}"
ls -lht "${BACKUP_DIR}"/glpidb_*.sql 2>/dev/null | head -5 | awk '{print "   "$9" ("$5")"}'

# Optionnel: Nettoyer les backups de plus de 30 jours
OLD_BACKUPS=$(find "${BACKUP_DIR}" -name "glpidb_*.sql" -mtime +30 -type f)
if [ -n "$OLD_BACKUPS" ]; then
    echo ""
    echo -e "${YELLOW}🗑️  Backups de plus de 30 jours trouvés:${NC}"
    echo "$OLD_BACKUPS"
    read -p "Voulez-vous les supprimer ? (y/N) " -n 1 -r
    echo
    if [[ $REPLY =~ ^[Yy]$ ]]; then
        find "${BACKUP_DIR}" -name "glpidb_*.sql" -mtime +30 -type f -delete
        echo -e "${GREEN}✅ Anciens backups supprimés${NC}"
    fi
fi

echo ""
echo -e "${GREEN}🎉 Terminé !${NC}"
