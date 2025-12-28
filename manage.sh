#!/bin/bash

##############################################
# Script de gestion centralisé AdminBox
# Gère tous les services Docker Compose
##############################################

# Couleurs
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
RED='\033[0;31m'
BLUE='\033[0;34m'
NC='\033[0m'

# Configuration
BASE_DIR="/root/adminbox"
SERVICES=(
    "glpi:glpi"
    "adguard:adguard"
    "traefik:traefik"
    "monitoring:monitoring"  # Prometheus + Grafana
)

# Fonction d'aide
show_help() {
    echo -e "${BLUE}╔════════════════════════════════════════════╗${NC}"
    echo -e "${BLUE}║       AdminBox - Gestion des services     ║${NC}"
    echo -e "${BLUE}╚════════════════════════════════════════════╝${NC}"
    echo ""
    echo "Usage: $0 {start|stop|restart|status|logs|update} [service]"
    echo ""
    echo "Commandes:"
    echo "  start [service]    - Démarrer tous les services ou un service spécifique"
    echo "  stop [service]     - Arrêter tous les services ou un service spécifique"
    echo "  restart [service]  - Redémarrer tous les services ou un service spécifique"
    echo "  status             - Afficher le statut de tous les conteneurs"
    echo "  logs [service]     - Afficher les logs d'un service"
    echo "  update [service]   - Mettre à jour un service (pull + recreate)"
    echo "  ps                 - Liste détaillée des conteneurs"
    echo ""
    echo "Services disponibles:"
    for service_pair in "${SERVICES[@]}"; do
        service_name="${service_pair%%:*}"
        echo "  - ${service_name}"
    done
    echo ""
    echo "Exemples:"
    echo "  $0 start              # Démarre tous les services"
    echo "  $0 start glpi         # Démarre uniquement GLPI"
    echo "  $0 stop adguard       # Arrête uniquement AdGuard"
    echo "  $0 logs traefik       # Affiche les logs de Traefik"
    echo "  $0 restart monitoring # Redémarre Prometheus + Grafana"
}

# Fonction pour exécuter une commande sur un service
run_service_cmd() {
    local action=$1
    local service_name=$2
    local service_dir=""

    # Trouver le dossier du service
    for service_pair in "${SERVICES[@]}"; do
        if [[ "${service_pair%%:*}" == "$service_name" ]]; then
            service_dir="${service_pair##*:}"
            break
        fi
    done

    if [ -z "$service_dir" ]; then
        echo -e "${RED}❌ Service '$service_name' inconnu${NC}"
        return 1
    fi

    local full_path="$BASE_DIR/$service_dir"

    if [ ! -d "$full_path" ]; then
        echo -e "${YELLOW}⚠️  Dossier $full_path n'existe pas (ignoré)${NC}"
        return 0
    fi

    if [ ! -f "$full_path/docker-compose.yml" ]; then
        echo -e "${YELLOW}⚠️  $service_name: pas de docker-compose.yml (ignoré)${NC}"
        return 0
    fi

    echo -e "${BLUE}➤ $service_name${NC}"
    cd "$full_path" && docker compose $action
}

# Fonction pour exécuter sur tous les services
run_all_services() {
    local action=$1

    for service_pair in "${SERVICES[@]}"; do
        service_name="${service_pair%%:*}"
        run_service_cmd "$action" "$service_name"
        echo ""
    done
}

# Commandes principales
case "$1" in
    start)
        if [ -n "$2" ]; then
            echo -e "${GREEN}🚀 Démarrage de $2...${NC}"
            run_service_cmd "up -d" "$2"
        else
            echo -e "${GREEN}🚀 Démarrage de tous les services...${NC}"
            run_all_services "up -d"
        fi
        ;;

    stop)
        if [ -n "$2" ]; then
            echo -e "${YELLOW}🛑 Arrêt de $2...${NC}"
            run_service_cmd "down" "$2"
        else
            echo -e "${YELLOW}🛑 Arrêt de tous les services...${NC}"
            run_all_services "down"
        fi
        ;;

    restart)
        if [ -n "$2" ]; then
            echo -e "${BLUE}🔄 Redémarrage de $2...${NC}"
            run_service_cmd "restart" "$2"
        else
            echo -e "${BLUE}🔄 Redémarrage de tous les services...${NC}"
            run_all_services "restart"
        fi
        ;;

    status)
        echo -e "${BLUE}📊 Statut des conteneurs:${NC}"
        echo ""
        docker ps -a --format "table {{.Names}}\t{{.Status}}\t{{.Ports}}" | grep -E "NAMES|glpi|adguard|traefik|prometheus|grafana"
        ;;

    ps)
        docker ps -a --format "table {{.Names}}\t{{.Image}}\t{{.Status}}\t{{.Ports}}"
        ;;

    logs)
        if [ -z "$2" ]; then
            echo -e "${RED}❌ Veuillez spécifier un service${NC}"
            echo "Usage: $0 logs <service>"
            exit 1
        fi
        run_service_cmd "logs -f --tail=100" "$2"
        ;;

    update)
        if [ -z "$2" ]; then
            echo -e "${RED}❌ Veuillez spécifier un service${NC}"
            echo "Usage: $0 update <service>"
            exit 1
        fi
        echo -e "${BLUE}📥 Mise à jour de $2...${NC}"
        run_service_cmd "pull" "$2"
        run_service_cmd "up -d --force-recreate" "$2"
        ;;

    help|--help|-h)
        show_help
        ;;

    *)
        echo -e "${RED}❌ Commande inconnue: $1${NC}"
        echo ""
        show_help
        exit 1
        ;;
esac

echo -e "${GREEN}✅ Terminé${NC}"
