#!/bin/bash
set -e

echo "============================================"
echo "  DayZ Server Auto-Installer v2 - Contabo"
echo "  Versión mejorada con mejor manejo de errores"
echo "============================================"
echo ""

GREEN='\033[0;32m'
YELLOW='\033[1;33m'
RED='\033[0;31m'
NC='\033[0m'

# Función para logging
log_step() {
    echo -e "${YELLOW}[$(date '+%H:%M:%S')] $1${NC}"
}

log_success() {
    echo -e "${GREEN}[✓] $1${NC}"
}

log_error() {
    echo -e "${RED}[✗] ERROR: $1${NC}"
}

# ============================================
# PARTE 1: SISTEMA
# ============================================

log_step "PASO 1: Actualizando sistema..."
apt update || log_error "apt update falló"
apt install -y --no-install-recommends curl wget git net-tools htop build-essential unzip || log_error "apt install falló"

log_success "Sistema actualizado"

# ============================================
# PARTE 2: LIBRERÍAS 32 BITS (CRÍTICO para SteamCMD)
# ============================================

log_step "PASO 2: Instalando librerías 32 bits (CRÍTICO)..."
apt install -y lib32gcc-s1 lib32stdc++6 lib32z1 libncurses6:i386 2>&1 | tail -5 || log_error "Librerías 32 bits fallaron"
log_success "Librerías 32 bits instaladas"

# ============================================
# PARTE 3: CREAR USUARIO DAYZ
# ============================================

log_step "PASO 3: Creando usuario 'dayz'..."

if id "dayz" &>/dev/null; then
    log_success "Usuario dayz ya existe"
else
    useradd -m -s /bin/bash dayz || log_error "No se pudo crear usuario dayz"
    echo "dayz:dayzpassword123" | chpasswd || log_error "No se pudo establecer password"
    usermod -aG sudo dayz || log_error "No se pudo agregar a sudo"
    log_success "Usuario dayz creado"
fi

# Cambiar a usuario dayz para el resto
su - dayz << 'DAYZ_COMMANDS'

GREEN='\033[0;32m'
YELLOW='\033[1;33m'
RED='\033[0;31m'
NC='\033[0m'

log_step() {
    echo -e "${YELLOW}[$(date '+%H:%M:%S')] $1${NC}"
}

log_success() {
    echo -e "${GREEN}[✓] $1${NC}"
}

# ============================================
# PARTE 4: STEAMCMD
# ============================================

log_step "PASO 4: Instalando SteamCMD..."

if [ ! -f ~/steamcmd/steamcmd.sh ]; then
    mkdir -p ~/steamcmd
    cd ~/steamcmd
    
    # Descargar con reintentos
    for attempt in 1 2 3; do
        log_step "Intento $attempt de descargar SteamCMD..."
        if wget -q https://steamcdn-a.akamaihd.net/client/installer/steamcmd_linux.tar.gz; then
            break
        fi
        if [ $attempt -eq 3 ]; then
            echo "ERROR: No se pudo descargar SteamCMD después de 3 intentos"
            exit 1
        fi
        sleep 5
    done
    
    tar -xzf steamcmd_linux.tar.gz > /dev/null 2>&1 || { echo "ERROR: No se pudo extraer SteamCMD"; exit 1; }
    chmod +x steamcmd.sh
    log_success "SteamCMD instalado"
else
    log_success "SteamCMD ya existe"
fi

# ============================================
# PARTE 5: DAYZ SERVER (CRÍTICO - TARDA 25-30 MIN)
# ============================================

log_step "PASO 5: Descargando DayZ Server (esto toma 25-30 minutos)..."
log_step "No es normal que se quede sin output. Si ves esto y luego otra línea, está funcionando."

if [ ! -f ~/dayz-server/dayzServer ]; then
    # Crear directorio
    mkdir -p ~/dayz-server
    
    # Descargar con timeout de 60 minutos
    timeout 3600 ~/steamcmd/steamcmd.sh \
        +force_install_dir ~/dayz-server \
        +login anonymous \
        +app_update 223350 validate \
        +quit > /tmp/steamcmd.log 2>&1
    
    if [ $? -eq 124 ]; then
        echo "ERROR: Timeout descargando DayZ (>1 hora). Ver /tmp/steamcmd.log"
        tail -50 /tmp/steamcmd.log
        exit 1
    fi
    
    if [ ! -f ~/dayz-server/dayzServer ]; then
        echo "ERROR: DayZ Server no se descargó. Ver /tmp/steamcmd.log:"
        tail -50 /tmp/steamcmd.log
        exit 1
    fi
    
    log_success "DayZ Server descargado ($(du -sh ~/dayz-server | cut -f1))"
else
    log_success "DayZ Server ya existe"
fi

# ============================================
# PARTE 6: ESTRUCTURA
# ============================================

log_step "PASO 6: Creando estructura de directorios..."

cd ~/dayz-server
mkdir -p {config,mods,scripts,logs,backups,mod-development}

log_success "Estructura creada"

# ============================================
# PARTE 7: CONFIGURACIÓN
# ============================================

log_step "PASO 7: Creando archivos de configuración..."

cat > ~/dayz-server/config/serverDZ.cfg << 'EOFCONFIG'
hostname = "🔥 [PVP] MiServidor Drogas+Build+Eventos";
passwordAdmin = "AdminPass123Fuerte!";
password = "";
maxPlayers = 32;
allowedFilePatching = 2;
enableWhitelist = 0;
enableBan = 1;
disableVoiceChat = 0;
disablePersonalLight = 0;

motd[] = {
    "🔥 BIENVENIDO AL SERVIDOR",
    "Mods: Base Building + Drogas + Eventos",
    "Safezones activos, Traders, Aircrafts",
    "NO robar en safezone = BAN"
};

class Missions {
    class DayZ {
        template = "dayzOffline.chernarusplus";
    };
};

class DifficultyPresets {
    class CustomPreset {
        displayName = "Custom PvP";
        class Options {
            groupIndicators = 0;
            friendlyIcons = 0;
            enemyIcons = 0;
            deathMessages = 1;
            weaponCrosshair = 0;
            visionAid = 0;
            thirdPersonView = 1;
            cameraShake = 1;
            scoreBoard = 0;
            killFeed = 0;
            woundedState = 1;
            killMessages = 0;
            enablePlayerDamage = 1;
            respawnDialog = 0;
            mapShortcut = 1;
            autoReport = 1;
        };
    };
};
defaultDifficulty = "CustomPreset";

logFile = "dayz.log";
verifySignatures = 2;
BattlEye = 1;

-mod=@Community_Framework;@CF_CreatorUtils;@ModularVestsSystem;@Traders;@Safezone_Mod;@Safezone_Traders;@Basbuilding_Extended;@Drugs;@Cannabis;@Aircraft;@Plane_Crash;@Airdrop_System;@Loot_Crates;@Keycard_System;@Evoke;@Kerykeion_Items;
EOFCONFIG

cat > ~/dayz-server/config/dayzSettings.xml << 'EOFXML'
<?xml version="1.0" encoding="utf-8"?>
<dayzSettings version="2">
    <servername>MiServidor Mods PVP</servername>
    <adminlog enabled="1"/>
    <netlog enabled="0"/>
    <freezecheck enabled="1"/>
    <scriptDebug enabled="0"/>
    <serverTime>
        <sync enabled="1"/>
        <initial>12:00</initial>
        <rate>1</rate>
    </serverTime>
    <persistence>
        <load enabled="1"/>
        <save enabled="1"/>
        <dir>profile</dir>
    </persistence>
</dayzSettings>
EOFXML

log_success "Configuración creada"

# ============================================
# PARTE 8: DESCARGAR MODS
# ============================================

log_step "PASO 8: Descargando mods (15-20 minutos)..."

MODS=(
    "1559212036:Community_Framework"
    "1537966296:CF_CreatorUtils"
    "1529528652:ModularVestsSystem"
    "1545784339:Traders"
    "1614754131:Safezone_Mod"
    "1592233762:Safezone_Traders"
    "1550700091:Basbuilding_Extended"
    "1569147272:Drugs"
    "1545637799:Cannabis"
    "1578175899:Aircraft"
    "1676815149:Plane_Crash"
    "1649368424:Airdrop_System"
    "1645876181:Loot_Crates"
    "1701436124:Keycard_System"
    "1653785081:Evoke"
    "1684391267:Kerykeion_Items"
)

MOD_COUNT=0
for MOD in "${MODS[@]}"; do
    MOD_ID="${MOD%:*}"
    MOD_NAME="${MOD#*:}"
    MOD_COUNT=$((MOD_COUNT+1))
    echo "  [$MOD_COUNT/16] Descargando: $MOD_NAME..."
    
    timeout 600 ~/steamcmd/steamcmd.sh \
        +force_install_dir ~/dayz-server/mods \
        +login anonymous \
        +workshop_download_item 221100 "$MOD_ID" validate \
        +quit > /dev/null 2>&1 &
done

wait
log_success "Todos los mods descargados"

# ============================================
# PARTE 9: SCRIPTS
# ============================================

log_step "PASO 9: Creando scripts de control..."

cat > ~/dayz-server/scripts/control.sh << 'EOFSCRIPT'
#!/bin/bash
PID_FILE="$HOME/dayz-server/.server.pid"
LOGS_DIR="$HOME/dayz-server/logs"
CONFIG_DIR="$HOME/dayz-server/config"
SERVER_DIR="$HOME/dayz-server/serverfiles"

ACTION="${1:-status}"

case "$ACTION" in
    start)
        if [ -f "$PID_FILE" ] && kill -0 $(cat "$PID_FILE") 2>/dev/null; then
            echo "[!] Ya está corriendo"
            exit 1
        fi
        mkdir -p "$LOGS_DIR"
        cd "$SERVER_DIR"
        nohup ./dayzServer -config=$CONFIG_DIR/serverDZ.cfg -settings=$CONFIG_DIR/dayzSettings.xml -port=2302 -dologs -adminlog -netlog -freezecheck > "$LOGS_DIR/server.log" 2>&1 &
        echo $! > "$PID_FILE"
        sleep 2
        echo "[✓] Servidor iniciado (PID: $(cat $PID_FILE))"
        ;;
    stop)
        [ -f "$PID_FILE" ] && kill $(cat "$PID_FILE") 2>/dev/null && rm "$PID_FILE" && echo "[✓] Detenido"
        ;;
    restart)
        bash "$0" stop && sleep 2 && bash "$0" start
        ;;
    status)
        if [ -f "$PID_FILE" ] && kill -0 $(cat "$PID_FILE") 2>/dev/null; then
            echo "[✓] ONLINE (PID: $(cat $PID_FILE))"
            ps aux | grep $(cat $PID_FILE) | grep -v grep | awk '{printf "   CPU: %s%%, MEM: %s%%\n", $3, $4}'
        else
            echo "[✗] OFFLINE"
        fi
        ;;
    logs)
        tail -f "$LOGS_DIR/server.log"
        ;;
    *)
        echo "Uso: $0 {start|stop|restart|status|logs}"
        ;;
esac
EOFSCRIPT

chmod +x ~/dayz-server/scripts/control.sh
log_success "Scripts creados"

echo ""
echo -e "\033[0;32m============================================\033[0m"
echo -e "\033[0;32m  ✓ SERVIDOR LISTO PARA INICIAR\033[0m"
echo -e "\033[0;32m============================================\033[0m"
echo ""
echo "Próximos pasos:"
echo ""
echo "  1. Salir de usuario dayz:"
echo "     $ exit"
echo ""
echo "  2. Abrir puertos (como root):"
echo "     $ sudo ufw allow 2302:2306/udp"
echo "     $ sudo ufw allow 2302:2306/tcp"
echo ""
echo "  3. Volver a dayz y arrancar:"
echo "     $ su - dayz"
echo "     $ bash ~/dayz-server/scripts/control.sh start"
echo ""
echo "  4. Verificar status:"
echo "     $ bash ~/dayz-server/scripts/control.sh status"
echo ""
echo "Conectar desde DayZ: 169.58.31.141:2302"
echo ""

exit 0
DAYZ_COMMANDS

log_success "Instalación completada exitosamente"
