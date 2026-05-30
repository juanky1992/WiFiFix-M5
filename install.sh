#!/bin/bash
# WiFiFix Installer para MacBook M5

set -e

APP_NAME="WiFiFix"
APP_PATH="/Applications/${APP_NAME}.app"
SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
FIX_SCRIPT="${SCRIPT_DIR}/wifi_fix.sh"

echo ""
echo "🔧 Instalando WiFiFix para MacBook M5..."
echo ""

mkdir -p "${APP_PATH}/Contents/MacOS"
mkdir -p "${APP_PATH}/Contents/Resources"

cp "${FIX_SCRIPT}" "${APP_PATH}/Contents/Resources/wifi_fix.sh"
chmod +x "${APP_PATH}/Contents/Resources/wifi_fix.sh"

# ── Crear ícono WiFi con Python ───────────────────────────────────
python3 << 'PYICON'
import struct, zlib, os

def make_png(size, draw_fn):
    def chunk(name, data):
        c = zlib.crc32(name + data) & 0xffffffff
        return struct.pack('>I', len(data)) + name + data + struct.pack('>I', c)
    raw = b''
    for y in range(size):
        raw += b'\x00'
        for x in range(size):
            raw += bytes(draw_fn(x, y, size))
    compressed = zlib.compress(raw, 9)
    png = b'\x89PNG\r\n\x1a\n'
    png += chunk(b'IHDR', struct.pack('>IIBBBBB', size, size, 8, 6, 0, 0, 0))
    png += chunk(b'IDAT', compressed)
    png += chunk(b'IEND', b'')
    return png

def draw(x, y, s):
    cx, cy = s/2, s*0.52
    # Background rounded rect
    pad = s*0.08
    r = s*0.18
    bx, by = x - pad, y - pad
    bw, bh = s - pad*2, s - pad*2
    def in_rrect(px, py):
        if px < 0 or py < 0 or px > bw or py > bh: return False
        corners = [(r,r),(bw-r,r),(r,bh-r),(bw-r,bh-r)]
        for (cx2,cy2) in corners:
            if abs(px-cx2) < r and abs(py-cy2) < r:
                return (px-cx2)**2+(py-cy2)**2 < r**2
        return True
    if not in_rrect(bx, by):
        return (0,0,0,0)
    # WiFi arcs
    dx, dy = x-cx, y-cy
    dist = (dx**2+dy**2)**0.5
    angle_ok = dy < s*0.05
    WHITE = (255,255,255,255)
    BG = (52,120,246,255)
    thick = s*0.055
    if angle_ok:
        for radius in [s*0.13, s*0.24, s*0.36]:
            if abs(dist-radius) < thick:
                return WHITE
    # Dot
    if dist < s*0.07:
        return WHITE
    return BG

iconset = '/tmp/AppIcon.iconset'
os.makedirs(iconset, exist_ok=True)
for sz in [16,32,64,128,256,512]:
    data = make_png(sz, draw)
    open(f'{iconset}/icon_{sz}x{sz}.png','wb').write(data)
    data2 = make_png(min(sz*2,512), draw)
    open(f'{iconset}/icon_{sz}x{sz}@2x.png','wb').write(data2)
print("Iconos creados")
PYICON

# Convertir a .icns si está en macOS
if command -v iconutil &> /dev/null; then
    iconutil -c icns /tmp/AppIcon.iconset -o "${APP_PATH}/Contents/Resources/AppIcon.icns" 2>/dev/null \
        && echo "✅ Ícono creado" || echo "⚠️  Sin ícono personalizado"
fi

# ── Ejecutable principal ──────────────────────────────────────────
cat > "${APP_PATH}/Contents/MacOS/${APP_NAME}" << 'APPSCRIPT'
#!/bin/bash
BUNDLE_DIR="$(dirname "$(dirname "$0")")"
FIX_SCRIPT="${BUNDLE_DIR}/Resources/wifi_fix.sh"
SUDOERS_FILE="/etc/sudoers.d/wifi_fix"

# Primera vez: configurar sudoers
if [ ! -f "$SUDOERS_FILE" ]; then
    ANSWER=$(osascript -e 'button returned of (display dialog "WiFiFix necesita configurarse una vez con tu contraseña.\n\nSolo se pide esta vez." buttons {"Cancelar","Continuar"} default button "Continuar" with title "WiFiFix" with icon note)')
    [ "$ANSWER" = "Cancelar" ] && exit 0
    SUDOERS_LINE="%admin ALL=(ALL) NOPASSWD: /usr/bin/killall airportd, /usr/sbin/systemsetup"
    echo "${SUDOERS_LINE}" | sudo tee "${SUDOERS_FILE}" > /dev/null
    sudo chmod 440 "${SUDOERS_FILE}"
    sudo visudo -cf "${SUDOERS_FILE}" > /dev/null 2>&1
    osascript -e 'display dialog "✅ Configurado. Ya no se pedirá contraseña." buttons {"OK"} default button "OK" with title "WiFiFix"'
fi

# Recordatorio importante
osascript -e 'display dialog "⚠️  IMPORTANTE\n\nNo apagues el WiFi manualmente.\nUsa siempre WiFiFix para buscar redes nuevas.\n\nPresioná OK para continuar con el fix." buttons {"OK"} default button "OK" with title "WiFiFix"'

# Aviso de inicio
osascript -e 'display notification "Buscando redes WiFi, espera ~25 segundos..." with title "WiFiFix" subtitle "No toques el ícono WiFi"'

# Ejecutar fix
bash "${FIX_SCRIPT}"
EXIT=$?

if [ $EXIT -eq 0 ]; then
    osascript -e 'display notification "Hacé clic en el ícono WiFi de la barra de menús" with title "✅ WiFiFix listo" subtitle "Las redes ya deberían aparecer"'
else
    osascript -e 'display dialog "❌ Algo salió mal.\nRevisá /tmp/wifi_fix.log" buttons {"OK"} with title "WiFiFix - Error"'
fi
APPSCRIPT

chmod +x "${APP_PATH}/Contents/MacOS/${APP_NAME}"

# ── Info.plist ────────────────────────────────────────────────────
cat > "${APP_PATH}/Contents/Info.plist" << 'PLIST'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>CFBundleName</key><string>WiFiFix</string>
    <key>CFBundleDisplayName</key><string>WiFiFix</string>
    <key>CFBundleIdentifier</key><string>com.wififix.m5</string>
    <key>CFBundleVersion</key><string>1.0</string>
    <key>CFBundleExecutable</key><string>WiFiFix</string>
    <key>CFBundleIconFile</key><string>AppIcon</string>
    <key>CFBundlePackageType</key><string>APPL</string>
    <key>NSHighResolutionCapable</key><true/>
</dict>
</plist>
PLIST

xattr -rd com.apple.quarantine "${APP_PATH}" 2>/dev/null || true

# ── Sudoers ───────────────────────────────────────────────────────
echo ""
echo "🔐 Configurando permisos (pedirá tu contraseña una vez)..."
SUDOERS_LINE="%admin ALL=(ALL) NOPASSWD: /usr/bin/killall airportd, /usr/sbin/systemsetup"
echo "${SUDOERS_LINE}" | sudo tee /etc/sudoers.d/wifi_fix > /dev/null
sudo chmod 440 /etc/sudoers.d/wifi_fix
sudo visudo -cf /etc/sudoers.d/wifi_fix > /dev/null 2>&1
echo "✅ Permisos OK"

echo ""
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "✅ WiFiFix instalado en /Applications/"
echo ""
echo "Uso:"
echo "  1. Doble clic en WiFiFix"
echo "  2. Esperá ~25 segundos"
echo "  3. Clic en el ícono WiFi de la barra de menús"
echo ""
echo "⚠️  No apagues el WiFi manualmente."
echo "    Usá siempre WiFiFix para buscar redes nuevas."
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo ""
