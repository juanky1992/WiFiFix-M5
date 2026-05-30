#!/bin/bash
# WiFiFix para MacBook M5 - v3
LOG="/tmp/wifi_fix.log"
IFACE="en0"

echo "=== WiFi Fix v3: $(date) ===" >> "$LOG"

# Si el WiFi está apagado, prenderlo primero
WIFI_STATE=$(networksetup -getairportpower "$IFACE" 2>/dev/null | awk '{print $NF}')
echo "[0] Estado inicial WiFi: $WIFI_STATE" >> "$LOG"

if [ "$WIFI_STATE" = "Off" ]; then
    echo "[0] WiFi estaba apagado, prendiendo..." >> "$LOG"
    networksetup -setairportpower "$IFACE" on 2>> "$LOG"
    sleep 4
fi

echo "[1] Apagando WiFi..." >> "$LOG"
networksetup -setairportpower "$IFACE" off 2>> "$LOG"
sleep 3

echo "[2] Desactivando NTP..." >> "$LOG"
sudo systemsetup -setusingnetworktimeserver off 2>> "$LOG"
sleep 2

echo "[3] Seteando hora manual..." >> "$LOG"
sudo systemsetup -settime "$(date +%H:%M:%S)" 2>> "$LOG"
sudo systemsetup -setdate "$(date +%m:%d:%Y)" 2>> "$LOG"
sleep 1

echo "[4] Reiniciando airportd..." >> "$LOG"
sudo killall airportd 2>> "$LOG"
sleep 6

echo "[5] Encendiendo WiFi..." >> "$LOG"
networksetup -setairportpower "$IFACE" on 2>> "$LOG"
sleep 7

echo "[6] Forzando scan..." >> "$LOG"
/System/Library/PrivateFrameworks/Apple80211.framework/Versions/Current/Resources/airport -s >> "$LOG" 2>&1
sleep 2

echo "[7] Reactivando NTP..." >> "$LOG"
sudo systemsetup -setusingnetworktimeserver on 2>> "$LOG"
sudo systemsetup -setnetworktimeserver "time.apple.com" 2>> "$LOG"

echo "[OK] Completado: $(date)" >> "$LOG"
