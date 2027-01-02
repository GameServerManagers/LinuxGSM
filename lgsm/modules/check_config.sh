#!/bin/bash
# LinuxGSM check_config.sh module
# Author: Daniel Gibbs
# Contributors: https://linuxgsm.com/contrib
# Website: https://linuxgsm.com
# Description: Checks if the server config is missing and warns the user if needed.

moduleselfname="$(basename "$(readlink -f "${BASH_SOURCE[0]}")")"

if [ "${shortname}" == "orar" ] && [ ! -d "${servercfgdir}" ]; then
	install_config.sh
fi

if [ "${shortname}" == "jk2" ] && [ ! -f "${servercfgfullpath}" ] && [ -f "${systemdir}/${servercfg}" ]; then
	fn_print_info_nl "Moving ${servercfg} to ${servercfgdir}"
	fn_script_log_info "Moving ${systemdir}/${servercfg} to ${servercfgfullpath}"
	mv "${systemdir}/${servercfg}" "${servercfgfullpath}"
fi

# TeamSpeak 3.15 replaced ts3server.ini with a YAML config.
if [ "${shortname}" == "ts3" ] && [ -f "${servercfgdir}/${selfname}.ini" ] && [ -f "${serverfiles}/ts3server_migrate.sh" ]; then
	fn_print_info_nl "Converting ${selfname}.ini to ${servercfg}"
	fn_script_log_info "Converting ${selfname}.ini to ${servercfg}"
	# Rename the old query IP list settings, ts3server_migrate.sh does not know them and would skip them.
	sed -i -e 's/^query_ip_whitelist=/query_ip_allowlist=/' -e 's/^query_ip_blacklist=/query_ip_denylist=/' "${servercfgdir}/${selfname}.ini"
	if (cd "${serverfiles}" && ./ts3server_migrate.sh --force --output "${servercfgfullpath}" inifile="${servercfgdir}/${selfname}.ini"); then
		mv "${servercfgdir}/${selfname}.ini" "${servercfgdir}/${selfname}.ini.bak"
	else
		fn_print_fail_nl "Unable to convert ${selfname}.ini to ${servercfg}"
		fn_script_log_fail "Unable to convert ${selfname}.ini to ${servercfg}"
		if [ "${commandname}" != "STOP" ]; then
			# Do not start with the default config, including when called by another command (e.g. update) with exitbypass.
			unset exitbypass
			core_exit.sh
		fi
	fi
fi

if [ -n "${servercfgfullpath}" ] && [ ! -f "${servercfgfullpath}" ]; then
	fn_print_warn_nl "Configuration file missing!"
	echo -e "${servercfgfullpath}"
	fn_script_log_warn "Configuration file missing!"
	fn_script_log_warn "${servercfgfullpath}"
	install_config.sh
fi

if [ "${shortname}" == "ti" ] && [[ "${startparameters}" != *"DedicatedServerClientId"* ]] && [ ! -f "${servercfgdir}/Engine.ini" ]; then
	fn_print_warn_nl "Configuration file missing!"
	echo -e "${servercfgdir}/Engine.ini"
	fn_script_log_warn "Configuration file missing!"
	fn_script_log_warn "${servercfgdir}/Engine.ini"
	install_config.sh
fi

if [ "${shortname}" == "rust" ] && [ -v rconpassword ] && [ -z "${rconpassword}" ]; then
	fn_print_fail_nl "RCON password is not set"
	fn_script_log_warn "RCON password is not set"
elif [ -v rconpassword ] && [ "${rconpassword}" == "CHANGE_ME" ]; then
	fn_print_warn_nl "Default RCON password detected"
	fn_script_log_warn "Default RCON password detected"
elif [ -v httppassword ] && [ "${httppassword}" == "CHANGE_ME" ]; then
	fn_print_warn_nl "Default Web password detected"
	fn_script_log_warn "Default Web password detected"
elif [ -v adminpassword ] && [ "${adminpassword}" == "CHANGE_ME" ]; then
	fn_print_warn_nl "Default Admin password detected"
	fn_script_log_warn "Default Admin password detected"

fi

if [ "${shortname}" == "vh" ] && [ -z "${serverpassword}" ]; then
	fn_print_fail_nl "serverpassword is not set"
	fn_script_log_fail "serverpassword is not set"
elif [ "${shortname}" == "vh" ] && [ "${#serverpassword}" -le "4" ]; then
	fn_print_fail_nl "serverpassword is to short (min 5 chars)"
	fn_script_log_fail "serverpassword is to short (min 5 chars)"
fi

if [ "${shortname}" == "fivem" ] && ! grep -qE "^[[:space:]]*(set[[:space:]]+)?sv_licenseKey[[:space:]]+\"?[^\" ]" "${servercfgfullpath}" 2> /dev/null; then
	fn_print_fail_nl "FiveM license key is not set"
	echo -e "* Get a free key from ${italic}https://portal.cfx.re/servers/registration-keys${default}"
	echo -e "* Set sv_licenseKey in ${servercfgfullpath}"
	fn_script_log_fail "FiveM license key is not set"
	if [ "${commandname}" == "START" ] || [ "${commandname}" == "DEBUG" ]; then
		core_exit.sh
	fi
fi

if [ "${shortname}" == "bmp" ] && ! grep -qE '^[[:space:]]*AuthKey[[:space:]]*=[[:space:]]*"[^"]+"' "${servercfgfullpath}" 2> /dev/null; then
	fn_print_fail_nl "BeamMP AuthKey is not set"
	echo -e "* Get a key from ${italic}https://keymaster.beammp.com${default}"
	echo -e "* Set AuthKey in ${servercfgfullpath}"
	fn_script_log_fail "BeamMP AuthKey is not set"
	if [ "${commandname}" == "START" ] || [ "${commandname}" == "DEBUG" ]; then
		core_exit.sh
	fi
fi
