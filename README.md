# 🎛️ AdminBox - Stack de services d'administration

Infrastructure complète de services d'administration en Docker.

---

## 📦 Services déployés

| Service | Port(s) | Description |
|---------|---------|-------------|
| **GLPI** | 80 | Gestion de parc IT |
| **MariaDB** | 3306 (interne) | Base de données GLPI |
| **AdGuard Home** | 53 (DNS), 8080 (Web) | DNS + Bloqueur de pubs |
| **Traefik** | 80, 443, 8081 | Reverse proxy |
| **Prometheus** | 9090 | Collecte de métriques |
| **Grafana** | 3001 | Visualisation métriques |
| **Node Exporter** | 9100 | Métriques système |
| **cAdvisor** | 8082 | Métriques Docker |

---

## 🚀 Démarrage rapide

### Démarrer tous les services
```bash
./manage.sh start
```

### Démarrer un service spécifique
```bash
./manage.sh start glpi
./manage.sh start adguard
./manage.sh start monitoring
```

### Voir le statut
```bash
./manage.sh status
```

---

## 🛠️ Gestion des services

### Commandes disponibles

```bash
./manage.sh start [service]      # Démarrer
./manage.sh stop [service]       # Arrêter
./manage.sh restart [service]    # Redémarrer
./manage.sh status               # Statut global
./manage.sh logs [service]       # Voir les logs
./manage.sh update [service]     # Mettre à jour
./manage.sh ps                   # Liste détaillée
```

---

## 📁 Structure

```
adminbox/
├── manage.sh                    # Script de gestion centralisé
├── glpi/
│   ├── docker-compose.yml
│   ├── dumps/                   # Dumps SQL
│   └── backup-glpi.sh          # Script de backup
├── adguard/
│   ├── docker-compose.yml
│   └── config/                  # Configuration AdGuard
├── traefik/
│   ├── docker-compose.yml
│   ├── traefik.yml             # Config statique
│   └── dynamic/                 # Config dynamique
└── monitoring/
    ├── docker-compose.yml
    ├── prometheus.yml
    └── grafana/
        └── provisioning/
```

---

## 🔧 Configuration des services

### GLPI

**Accès :** http://localhost

**Credentials par défaut :**
- Admin : `glpi` / `glpi`
- Tech : `tech` / `tech`

**Backup de la base :**
```bash
cd glpi
./backup-glpi.sh [nom_optionnel]
```

**Restauration :**
1. Placer le dump dans `glpi/dumps/`
2. `./manage.sh stop glpi`
3. `docker volume rm adminbox_glpi-mariadb-data`
4. `./manage.sh start glpi`

---

### AdGuard Home

**Accès :**
- Setup initial : http://localhost:3000
- Interface web : http://localhost:8080

**Configuration DNS :**
- Pointez vos clients vers l'IP du serveur sur le port 53

---

### Traefik

**Dashboard :** http://localhost:8081

**Configuration SSL (Let's Encrypt) :**
Décommentez dans `traefik/traefik.yml` :
```yaml
certificatesResolvers:
  letsencrypt:
    acme:
      email: votre-email@example.com
```

---

### Monitoring

**Prometheus :** http://localhost:9090
**Grafana :** http://localhost:3001

**Credentials Grafana :**
- User : `admin`
- Pass : `admin` (à changer!)

**Dashboards recommandés :**
- Node Exporter Full (ID: 1860)
- Docker Container & Host Metrics (ID: 179)

---

## 🔒 Sécurité

### Points à sécuriser en production :

1. **Changer les mots de passe par défaut**
   - GLPI admin
   - MariaDB root
   - Grafana admin

2. **Activer HTTPS avec Traefik**
   - Configurer Let's Encrypt
   - Forcer redirection HTTP → HTTPS

3. **Restreindre l'accès aux dashboards**
   - Traefik : activer l'authentification
   - Prometheus : reverse proxy avec auth
   - Grafana : désactiver l'inscription

4. **Firewall**
   - N'exposer que les ports nécessaires
   - Port 53 (DNS) uniquement si AdGuard utilisé comme DNS réseau

---

## 📊 Monitoring

### Ajouter MariaDB au monitoring

1. Ajouter mariadb-exporter dans `glpi/docker-compose.yml`
2. Configurer dans `monitoring/prometheus.yml`
3. Importer dashboard Grafana (ID: 7362)

---

## 🔄 Mise à jour

### Mettre à jour un service
```bash
./manage.sh update glpi
```

### Mettre à jour tous les services
```bash
for service in glpi adguard traefik monitoring; do
  ./manage.sh update $service
done
```

---

## 🐛 Dépannage

### Un service ne démarre pas
```bash
# Voir les logs
./manage.sh logs [service]

# Recréer les conteneurs
cd [service]
docker compose down -v
docker compose up -d
```

### Conflit de ports
Vérifier les ports utilisés :
```bash
docker ps --format "table {{.Names}}\t{{.Ports}}"
netstat -tulpn | grep LISTEN
```

### Espace disque plein
```bash
# Nettoyer Docker
docker system prune -a --volumes

# Voir l'utilisation
docker system df
```

---

## 📚 Ressources

- [GLPI Documentation](https://glpi-project.org/documentation/)
- [AdGuard Home Wiki](https://github.com/AdguardTeam/AdGuardHome/wiki)
- [Traefik Documentation](https://doc.traefik.io/traefik/)
- [Prometheus Documentation](https://prometheus.io/docs/)
- [Grafana Documentation](https://grafana.com/docs/)

---

**Version :** 1.0
**Dernière mise à jour :** 2025-12-27
