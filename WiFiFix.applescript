#!/usr/bin/osascript
# WiFiFix Launcher
# Double-click this file to run the WiFi fix

-- Path to the script (same folder as this .scpt)
set scriptFolder to do shell script "dirname " & quoted form of (POSIX path of (path to me))
set fixScript to scriptFolder & "/wifi_fix.sh"

-- Make sure the script is executable
do shell script "chmod +x " & quoted form of fixScript

-- Check if sudoers rule exists, if not offer to install it
set sudoersLine to "%admin ALL=(ALL) NOPASSWD: /usr/bin/killall airportd, /bin/date, /usr/bin/sntp, /usr/sbin/ntpdate, /usr/sbin/systemsetup"
set sudoersFile to "/etc/sudoers.d/wifi_fix"

set sudoersExists to do shell script "test -f " & quoted form of sudoersFile & " && echo yes || echo no"

if sudoersExists is "no" then
	set setupAnswer to button returned of (display dialog "WiFi Fix necesita permisos de administrador para funcionar.

¿Querés instalarlo ahora? (solo se hace una vez)" buttons {"Cancelar", "Instalar"} default button "Instalar" with title "WiFi Fix - Primer uso" with icon note)
	
	if setupAnswer is "Instalar" then
		do shell script "echo " & quoted form of sudoersLine & " | sudo tee " & quoted form of sudoersFile & " > /dev/null && sudo chmod 440 " & quoted form of sudoersFile with administrator privileges
		display dialog "✅ Instalado correctamente. De ahora en más no necesitás ingresar contraseña." buttons {"OK"} default button "OK" with title "WiFi Fix"
	else
		return
	end if
end if

-- Show running indicator
set progressDialog to display dialog "🔍 Buscando redes WiFi...

El proceso tarda unos 10 segundos.
No toques el WiFi mientras tanto." buttons {"Cancelar"} default button "Cancelar" with title "WiFi Fix en progreso..." giving up after 2

-- Run the fix script
try
	do shell script "bash " & quoted form of fixScript
on error errMsg
	display dialog "❌ Error al ejecutar el fix:
" & errMsg buttons {"OK"} default button "OK" with title "WiFi Fix - Error"
	return
end try

-- Done!
display dialog "✅ ¡Listo! Las redes WiFi ya deberían aparecer.

Hacé clic en el ícono WiFi de la barra de menús para ver las redes disponibles." buttons {"OK"} default button "OK" with title "WiFi Fix - Completado" with icon note
