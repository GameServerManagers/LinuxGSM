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

# Counter-Strike 2 takes the game mode, map and CSTV port from the start parameters, which run after the game server config.
if [ "${shortname}" == "cs2" ] && { [ "${commandname}" == "START" ] || [ "${commandname}" == "DEBUG" ]; } && [[ "${startparameters}" == *"+game_type"* ]]; then
	cs2overriddenlines="$(grep -nE "^[[:space:]]*(game_alias|game_type|game_mode|sv_game_mode_flags|mapgroup|map|tv_port)[[:space:]]" "${servercfgfullpath}" 2> /dev/null | tr -d '\r')"
	if [ -n "${cs2overriddenlines}" ]; then
		fn_print_warn_nl "${servercfg} has settings that the LinuxGSM config overrides"
		echo -e "* ${servercfgfullpath}"
		while IFS=: read -r linenumber line; do
			printf '  line %s: %s\n' "${linenumber}" "${line}"
		done <<< "${cs2overriddenlines}"
		echo -e "* Set gametype, gamemode, gamemodeflags, mapgroup, defaultmap and sourcetvport in ${configdirserver}/${selfname}.cfg"
		fn_script_log_warn "${servercfg} has settings that the LinuxGSM config overrides"
	fi
	unset cs2overriddenlines linenumber line
fi
