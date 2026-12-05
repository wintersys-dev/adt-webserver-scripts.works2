#!/bin/sh
#: Name:        CheckServerAlive.sh
#: Purpose:     This script will check if a webserver is alive and responsive
#: Author:      Peter Winter
#: Date:        16/12/2026
#: Version:     1.0
#:
#: Usage:       CheckServerAlive.sh [options]
#:              CheckServerAlive.sh [-h|--help]
###################################################################################
# License Agreement:
# This file is part of The Wintersys Agile Deployment Toolkit.
# The Agile Deployment Toolkit is free software: you can redistribute it and/or modify
# it under the terms of the GNU General Public License as published by
# the Free Software Foundation, either version 3 of the License, or
# (at your option) any later version.
# The Agile Deployment Toolkit is distributed in the hope that it will be useful,
# but WITHOUT ANY WARRANTY; without even the implied warranty of
# MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
# GNU General Public License for more details.
# You should have received a copy of the GNU General Public License
# along with The Agile Deployment Toolkit.  If not, see <http://gnu.org>.
if [ -r /home/homedir.dat ]
then
	HOME="$(cat /home/homedir.dat)"
	[ -r "${HOME}/utilities/config/Environment.sh" ] && . "${HOME}/utilities/config/Environment.sh"

	if [ "${1}" = "-h" ] || [ "${1}" = "--help" ]
	then
		"${GREP:-grep}" '^#:' "$0" | "${CUT:-cut}" -c 4-
		exit 0
	fi

fi

export HOME="$(cat /home/homedir.dat)"

if [ "$(${HOME}/utilities/config/CheckConfigValue.sh DATABASEINSTALLATIONTYPE:None)" = "1" ]
then
	"${ECHO}" "ALIVE"
	exit
fi

config_file="$(${GREP} "^CONFIG_FILE:" ${HOME}/runtime/application.dat | ${AWK} -F':' '{print $NF}')"

if [ "${config_file}" = "" ]
then
	config_file="/var/www/html/configuration.php"
fi

DB_U="$(${HOME}/utilities/config/ExtractConfigValue.sh 'DBUSERNAME')"
DB_P="$(${HOME}/utilities/config/ExtractConfigValue.sh 'DBPASSWORD')"
DB_N="$(${HOME}/utilities/config/ExtractConfigValue.sh 'DBNAME')"

if [ "$(${ECHO} ${DB_U} | ${GREP} ':::')" != "" ]
then
	DB_U="$(${ECHO} ${DB_U} | ${AWK} -F':::' '{print $2}')"
fi

if [ "$(${ECHO} ${DB_P} | ${GREP} ':::')" != "" ]
then
	DB_P="$(${ECHO} ${DB_P} | ${AWK} -F':::' '{print $2}')"
fi

if [ "$(${GREP} -- "${DB_N}" ${config_file})" = "" ] || [ "$(${GREP} -- "${DB_P}" ${config_file})" = "" ] || [ "$(${GREP} -- "${DB_U}" ${config_file})" = "" ]
then
	exit
fi

if [ "$(${HOME}/utilities/config/CheckConfigValue.sh BUILDARCHIVECHOICE:virgin)" = "0" ]
then
	${HOME}/utilities/status/CheckServerAlive.sh
else
	"${ECHO}" "ALIVE"
fi
