#!/bin/bash
# LinuxGSM install_ts3db.sh module
# Author: Daniel Gibbs
# Contributors: https://linuxgsm.com/contrib
# Website: https://linuxgsm.com
# Description: Installs the database server MariaDB for TeamSpeak 3.

moduleselfname="$(basename "$(readlink -f "${BASH_SOURCE[0]}")")"

fn_install_ts3db_mariadb() {
	echo -e ""
	echo -e "${bold}${lightyellow}Configure ${gamename} Server for MariaDB${default}"
	fn_messages_separator
	read -rp "Enter MariaDB hostname: " mariahostname
	read -rp "Enter MariaDB port: " mariaport
	read -rp "Enter MariaDB username: " mariausername
	read -rp "Enter MariaDB password: " mariapassword
	read -rp "Enter MariaDB database name: " mariadbname
	read -rp "Enter MariaDB socket path: " mariadbsocket

	mariapassword=$(sed -e "s/'/''/g" -e 's/[\\&|]/\\&/g' <<< "${mariapassword}")
	sed -i "s|plugin: sqlite3|plugin: mariadb|g" "${servercfgfullpath}"
	sed -i "s|host: 127.0.0.1|host: '${mariahostname}'|g" "${servercfgfullpath}"
	sed -i "s|port: 3306|port: ${mariaport}|g" "${servercfgfullpath}"
	sed -i "s|username: \"\"|username: '${mariausername}'|g" "${servercfgfullpath}"
	sed -i "s|password: \"\"|password: '${mariapassword}'|g" "${servercfgfullpath}"
	sed -i "s|name: teamspeak|name: '${mariadbname}'|g" "${servercfgfullpath}"
	sed -i "s|socket: \"\"|socket: '${mariadbsocket}'|g" "${servercfgfullpath}"
	echo -e "updating ${servercfg}."
	fn_sleep_time_1
}

echo -e ""
echo -e "${bold}${lightyellow}Select Database${default}"
fn_messages_separator
if [ -z "${autoinstall}" ]; then
	if fn_prompt_yn "Do you want to use MariaDB instead of sqlite? (MariaDB must be pre-configured)" N; then
		fn_install_ts3db_mariadb
	fi
else
	fn_print_information_nl "./${selfname} auto-install is uses sqlite. For MariaDB use ./${selfname} install"
fi

install_eula.sh

echo -e ""
echo -e "${bold}${lightyellow}Getting Privilege Key${default}"
fn_messages_separator
fn_print_information_nl "Save these details for later."
fn_print_information_nl "Key also saved in:"
echo -e "${serverfiles}/privilege_key.txt"
cd "${executabledir}" || exit
./ts3server_startscript.sh start --config-file "${servercfgfullpath}" 2>&1 | tee "${serverfiles}/privilege_key.txt"
fn_sleep_time_5
./ts3server_startscript.sh stop
