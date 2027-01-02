#!/bin/bash
# LinuxGSM command_ts3.sh module
# Author: Daniel Gibbs
# Contributors: https://linuxgsm.com/contrib
# Website: https://linuxgsm.com
# Description: Handles updating of Teamspeak 3 servers.

moduleselfname="$(basename "$(readlink -f "${BASH_SOURCE[0]}")")"

fn_update_dl() {
	# Download and extract files to serverfiles.
	fn_fetch_file "${remotebuildurl}" "" "" "" "${tmpdir}" "${remotebuildfilename}" "nochmodx" "norun" "forcedl" "${remotebuildhash}"
	fn_update_backup_db
	remotebuilddir=$(tar -tf "${tmpdir}/${remotebuildfilename}" 2> /dev/null | head -n 1 | cut -d "/" -f 1)
	fn_dl_extract "${tmpdir}" "${remotebuildfilename}" "${serverfiles}" "${remotebuilddir}"
	fn_clear_tmp
}

fn_update_backup_db() {
	ts3db="${serverfiles}/ts3server.sqlitedb"
	ts3dbbackup="${ts3db}.${localbuild}.bak"
	if [ "${firstcommandname}" == "INSTALL" ] || [ ! -f "${ts3db}" ] || [ -f "${ts3dbbackup}" ]; then
		return
	fi
	if [ "$(printf '%s\n' "3.15.0" "${localbuild}" | sort -V | head -n 1)" == "3.15.0" ]; then
		return
	fi
	echo -en "backing up ts3server.sqlitedb..."
	if ! cp -p "${ts3db}" "${ts3dbbackup}"; then
		rm -f "${ts3dbbackup:?}"
		fn_print_fail_eol_nl
		fn_script_log_fail "Backing up ${ts3db}"
		core_exit.sh
	fi
	fn_print_ok_eol_nl
	fn_script_log_pass "Backing up ${ts3db} to ${ts3dbbackup}"
}

fn_update_check_requirements() {
	if [ -z "${remotebuildurl}" ] || [ "${remotebuildurl}" == "null" ]; then
		fn_print_fail_nl "TeamSpeak 3 ${remotebuild} is not available for ${arch}"
		fn_script_log_fail "TeamSpeak 3 ${remotebuild} is not available for ${arch}"
		rm -f "${lockdir:?}/update.lock"
		core_exit.sh
	fi
	if [ "$(printf '%s\n' "${glibc}" "${glibcversion}" | sort -V | head -n 1)" != "${glibc}" ]; then
		fn_print_fail_nl "TeamSpeak 3 ${remotebuild} requires glibc ${glibc}, installed: ${glibcversion}. Distro upgrade is required"
		fn_script_log_fail "TeamSpeak 3 ${remotebuild} requires glibc ${glibc}, installed: ${glibcversion}. Distro upgrade is required"
		rm -f "${lockdir:?}/update.lock"
		core_exit.sh
	fi
}

fn_update_localbuild() {
	# Gets local build info.
	fn_print_dots "Checking local build: ${remotelocation}"
	# Uses log file to get local build.
	localbuild=$(grep -Eo "TeamSpeak (3 )?Server [0-9]+(\.[0-9]+)+" "$(find "${serverfiles}" \( -name "ts3server*_0.log" -o -name "tsserver*_0.log" \) -printf '%T@ %p\n' 2> /dev/null | sort -n | tail -1 | cut -d " " -f 2-)" | grep -Eo "[0-9]+(\.[0-9]+)+$" | tail -1)
	if [ -z "${localbuild}" ]; then
		fn_print_error "Checking local build: ${remotelocation}: missing local build info"
		fn_script_log_error "Missing local build info"
		fn_script_log_error "Set localbuild to 0"
		localbuild="0"
	else
		fn_print_ok "Checking local build: ${remotelocation}"
		fn_script_log_pass "Checking local build"
	fi
}

fn_update_remotebuild() {
	# Gets remote build info.
	apiurl="https://www.teamspeak.com/versions/server.json"
	remotebuildresponse=$(curl -s "${apiurl}")

	if [ "${ts3arch}" == "amd64" ]; then
		remotebuildurl=$(echo -e "${remotebuildresponse}" | jq -r '.linux.x86_64.mirrors."teamspeak.com"')
		remotebuildhash=$(echo -e "${remotebuildresponse}" | jq -r '.linux.x86_64.checksum')
	elif [ "${ts3arch}" == "x86" ]; then
		remotebuildurl=$(echo -e "${remotebuildresponse}" | jq -r '.linux.x86.mirrors."teamspeak.com"')
		remotebuildhash=$(echo -e "${remotebuildresponse}" | jq -r '.linux.x86.checksum')
	fi
	remotebuildfilename=$(basename "${remotebuildurl}")
	remotebuild=$(echo -e "${remotebuildresponse}" | jq -r '.linux.x86_64.version')

	if [ "${firstcommandname}" != "INSTALL" ]; then
		fn_print_dots "Checking remote build: ${remotelocation}"
		# Checks if remotebuild variable has been set.
		if [ -z "${remotebuild}" ] || [ "${remotebuild}" == "null" ]; then
			fn_print_fail "Checking remote build: ${remotelocation}"
			fn_script_log_fail "Checking remote build"
			core_exit.sh
		else
			fn_print_ok "Checking remote build: ${remotelocation}"
			fn_script_log_pass "Checking remote build"
		fi
	else
		# Checks if remotebuild variable has been set.
		if [ -z "${remotebuild}" ] || [ "${remotebuild}" == "null" ]; then
			fn_print_failure "Unable to get remote build"
			fn_script_log_fail "Unable to get remote build"
			core_exit.sh
		fi
	fi
}

fn_update_compare() {
	fn_print_dots "Checking for update: ${remotelocation}"
	# Update has been found or force update.
	if [ "${localbuild}" != "${remotebuild}" ] || [ "${forceupdate}" == "1" ]; then
		# Create update lockfile.
		date '+%s' > "${lockdir:?}/update.lock"
		fn_print_ok_nl "Checking for update: ${remotelocation}"
		fn_print "\n"
		fn_print_nl "${bold}${underline}Update${default} available"
		fn_print_nl "* Local build: ${red}${localbuild}${default}"
		fn_print_nl "* Remote build: ${green}${remotebuild}${default}"
		if [ -n "${branch}" ]; then
			fn_print_nl "* Branch: ${branch}"
		fi
		if [ -f "${rootdir}/.dev-debug" ]; then
			fn_print_nl "Remote build info"
			fn_print_nl "* apiurl: ${apiurl}"
			fn_print_nl "* remotebuildfilename: ${remotebuildfilename}"
			fn_print_nl "* remotebuildurl: ${remotebuildurl}"
			fn_print_nl "* remotebuild: ${remotebuild}"
		fi
		fn_print "\n"
		fn_script_log_info "Update available"
		fn_script_log_info "Local build: ${localbuild}"
		fn_script_log_info "Remote build: ${remotebuild}"
		if [ -n "${branch}" ]; then
			fn_script_log_info "Branch: ${branch}"
		fi
		fn_script_log_info "${localbuild} > ${remotebuild}"

		if [ "${commandname}" == "UPDATE" ]; then
			unset updateonstart
			fn_update_check_requirements
			fn_update_apply fn_update_dl
			if [ "${updatestatus}" == "0" ] && [ "${localbuild}" == "0" ]; then
				exitbypass=1
				command_start.sh
				fn_firstcommand_reset
				exitbypass=1
				fn_sleep_time_5
				command_stop.sh
				fn_firstcommand_reset
			fi
			unset exitbypass
			alert="update"
		elif [ "${commandname}" == "CHECK-UPDATE" ]; then
			alert="check-update"
		fi
		alert.sh
	else
		fn_print_ok_nl "Checking for update: ${remotelocation}"
		fn_print "\n"
		fn_print_nl "${bold}${underline}No update${default} available"
		fn_print_nl "* Local build: ${green}${localbuild}${default}"
		fn_print_nl "* Remote build: ${green}${remotebuild}${default}"
		if [ -n "${branch}" ]; then
			fn_print_nl "* Branch: ${branch}"
		fi
		fn_print "\n"
		fn_script_log_info "No update available"
		fn_script_log_info "Local build: ${localbuild}"
		fn_script_log_info "Remote build: ${remotebuild}"
		if [ -n "${branch}" ]; then
			fn_script_log_info "Branch: ${branch}"
		fi
		if [ -f "${rootdir}/.dev-debug" ]; then
			fn_print_nl "Remote build info"
			fn_print_nl "* apiurl: ${apiurl}"
			fn_print_nl "* remotebuildfilename: ${remotebuildfilename}"
			fn_print_nl "* remotebuildurl: ${remotebuildurl}"
			fn_print_nl "* remotebuild: ${remotebuild}"
		fi
	fi
}

# Game server architecture.
info_distro.sh
if [ "${arch}" == "x86_64" ]; then
	ts3arch="amd64"
elif [ "${arch}" == "i386" ] || [ "${arch}" == "i686" ]; then
	ts3arch="x86"
else
	fn_print_failure "Unknown or unsupported architecture: ${arch}"
	fn_script_log_fail "Unknown or unsupported architecture: ${arch}"
	core_exit.sh
fi

# The location where the builds are checked and downloaded.
remotelocation="teamspeak.com"

if [ "${firstcommandname}" == "INSTALL" ]; then
	fn_update_remotebuild
	fn_update_check_requirements
	fn_update_dl
else
	fn_print_dots "Checking for update"
	fn_print_dots "Checking for update: ${remotelocation}"
	fn_script_log_info "Checking for update: ${remotelocation}"
	fn_update_localbuild
	fn_update_remotebuild
	fn_update_compare
fi
