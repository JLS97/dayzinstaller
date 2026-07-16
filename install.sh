#!/bin/bash
set -e

echo "============================================"
echo "  DayZ Server Auto-Installer - Contabo"
echo "  Tiempo estimado: 5-10 minutos"
echo "============================================"
echo ""

GREEN='\033[0;32m'
YELLOW='\033[1;33m'
RED='\033[0;31m'
NC='\033[0m'

echo -e "${YELLOW}[PASO 1] Actualizando sistema...${NC}"
apt update > /dev/null 2>&1
apt upgrade -y > /dev/null 2>&1

echo -e "${YELLOW}[PASO 2] Instalando dependencias...${NC}"
apt install -y curl wget git net-tools htop lib32gcc-s1 lib32stdc++6 unzip build-essential mailutils > /dev/null 2>&1

echo -e "${YELLOW}[PASO 3] Creando usuario 'dayz'...${NC}"

if id "dayz" &>/dev/null; then
    echo "  Usuario dayz ya existe, saltando..."
else
    useradd -m -s /bin/bash dayz
    echo "dayzpassword123" | passwd dayz --stdin > /dev/null 2>&1 || echo "dayz:dayzpassword123" | chpasswd
    usermod -aG sudo dayz
    echo "  ✓ Usuario dayz creado"
fi

su - dayz << 'DAYZ_COMMANDS'

echo -e "\033[1;33m[PASO 4] Instalando SteamCMD...\033[0m"

if [ ! -f ~/steamcmd/steamcmd.sh ]; then
    mkdir -p ~/steamcmd
    cd ~/steamcmd
    wget -q https://steamcdn-a.akamaihd.net/client/installer/steamcmd_linux.tar.gz 2>/dev/null || \
    curl -s -o steamcmd_linux.tar.gz https://steamcdn-a.akamaihd.net/client/installer/steamcmd_linux.tar.gz
    tar -xzf steamcmd_linux.tar.gz > /dev/null 2>&1
    chmod +x steamcmd.sh
    echo "  ✓ SteamCMD instalado"
else
    echo "  SteamCMD ya existe, saltando..."
fi

echo -e "\033[1;33m[PASO 5] Descargando DayZ Server (esto toma 15-20 min)...\033[0m"
echo "         Mientras esperas, el script continuará..."

if [ ! -f ~/dayz-server/dayzServer ]; then
    ~/steamcmd/steamcmd.sh \
        +force_install_dir ~/dayz-server \
        +login anonymous \
        +app_update 223350 validate \
        +quit 2>/dev/null &
    
    WAIT_PID=$!
    while kill -0 $WAIT_PID 2>/dev/null; do
        echo -n "."
        sleep 3
    done
    echo ""
    echo "  ✓ DayZ Server descargado"
else
    echo "  DayZ Server ya existe, saltando..."
fi

echo -e "\033[1;33m[PASO 6] Creando estructura de directorios...\033[0m"

cd ~/dayz-server
mkdir -p {config,mods,scripts,logs,backups,mod-development}

echo -e "\033[1;33m[PASO 7] Creando archivos de configuración...\033[0m"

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

echo "  ✓ Configuración creada"

echo -e "\033[1;33m[PASO 8] Descargando mods (5-10 mods = 15-20 min)...\033[0m"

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

for MOD in "${MODS[@]}"; do
    MOD_ID="${MOD%:*}"
    MOD_NAME="${MOD#*:}"
    echo "  Descargando: $MOD_NAME..."
    
    ~/steamcmd/steamcmd.sh \
        +force_install_dir ~/dayz-server/mods \
        +login anonymous \
        +workshop_download_item 221100 "$MOD_ID" validate \
        +quit > /dev/null 2>&1 &
done

wait
echo "  ✓ Todos los mods descargados"

echo -e "\033[1;33m[PASO 9] Creando scripts de control...\033[0m"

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
echo "  ✓ Scripts creados"

echo -e "\033[1;33m[PASO 10] Inicializando Git...\033[0m"

cd ~/dayz-server
if [ ! -d .git ]; then
    git init > /dev/null 2>&1
    git config user.name "DayZ Admin" > /dev/null 2>&1
    git config user.email "admin@server" > /dev/null 2>&1
    echo ".gitignore" > .gitignore
    echo "logs/" >> .gitignore
    echo "*.log" >> .gitignore
    echo "mods/" >> .gitignore
    git add .gitignore > /dev/null 2>&1
    git commit -m "Initial commit" > /dev/null 2>&1
    echo "  ✓ Git inicializado"
fi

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
echo "  5. Obtener IP:"
echo "     $ curl -s https://api.ipify.org"
echo ""
echo "Conectar desde DayZ: IP:2302"
echo ""

exit 0
DAYZ_COMMANDS

echo -e "${GREEN}[✓] Automatización completada${NC}"
echo ""
echo "Siguiente: Abre puertos y arranca servidor"
