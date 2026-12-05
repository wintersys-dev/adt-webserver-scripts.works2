#!/bin/sh
#: Name:        CheckServerAlive.sh
#: Purpose:     This script checks to see if the server is alive. It's a simple process,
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

if [ "$(${HOME}/utilities/config/CheckConfigValue.sh DATABASEINSTALLATIONTYPE:None)" = "1" ]
then
	"${ECHO}" "ALIVE"
else
	DB_U="$(${HOME}/utilities/config/ExtractConfigValue.sh 'DBUSERNAME')"
	DB_P="$(${HOME}/utilities/config/ExtractConfigValue.sh 'DBPASSWORD')"

	if [ "$(${ECHO} ${DB_U} | ${GREP} ':::')" != "" ]
	then
		DB_U="$(${ECHO} ${DB_U} | ${AWK} -F':::' '{print $1}')"
	fi
	if [ "$(${ECHO} ${DB_P} | ${GREP} ':::')" != "" ]
	then
		DB_P="$(${ECHO} ${DB_P} | ${AWK} -F':::' '{print $1}')"
	fi

	DB_N="$(${HOME}/utilities/config/ExtractConfigValue.sh 'DBNAME')"
	DB_PORT="$(${HOME}/utilities/config/ExtractConfigValue.sh 'DBPORT')"
	SERVER_NAME="$(${HOME}/utilities/config/ExtractConfigValue.sh 'DBIDENTIFIER')"

	if [ "${SERVER_NAME}" = "self-managed" ]
	then
		SERVER_NAME="$(${HOME}/services/datastore/config/wrapper/ListFromDatastore.sh "config" "databaseip/*" | ${HEAD} -1)"
		${HOME}/utilities/config/StoreConfigValue.sh "DBIDENTIFIER" "${SERVER_NAME}"
	else
		DBaaSPUBLICENDPOINT="$(${HOME}/utilities/config/ExtractConfigValue.sh 'DBAASPUBLICENDPOINT')"
		if [ "${DBaaSPUBLICENDPOINT}" != "" ]
		then
			${HOME}/utilities/config/StoreConfigValue.sh "DBIDENTIFIER" "${DBaaSPUBLICENDPOINT}"
			SERVER_NAME="${DBaaSPUBLICENDPOINT}"
		fi
	fi

	if [ "$(${HOME}/utilities/config/CheckConfigValue.sh DATABASE_DBaaS_INSTALLATION_TYPE:Maria)" = "1" ] ||  [ "$(${HOME}/utilities/config/CheckConfigValue.sh DATABASE_DBaaS_INSTALLATION_TYPE:MySQL)" = "1" ] || [ "$(${HOME}/utilities/config/CheckConfigValue.sh DATABASEINSTALLATIONTYPE:Maria)" = "1" ] || [ "$(${HOME}/utilities/config/CheckConfigValue.sh DATABASEDBaaSINSTALLATIONTYPE:Maria)" = "1" ] || [ "$(${HOME}/utilities/config/CheckConfigValue.sh DATABASEINSTALLATIONTYPE:MySQL)" = "1" ] || [ "$(${HOME}/utilities/config/CheckConfigValue.sh DATABASEDBaaSINSTALLATIONTYPE:MySQL)" = "1" ]
	then
		if [ -f /usr/bin/php ] && ( [ "$(${PHP} ${HOME}/utilities/remote/mysqlalive.php ${SERVER_NAME} ${DB_U} ${DB_P} ${DB_N} ${DB_PORT} 2>/dev/null | ${SED} 's/ //g')" = "ALIVE" ] )
		then
			"${ECHO}" "ALIVE"
		else
			DB_U="${DB_U}_notls"
			if [ -f /usr/bin/php ] && ( [ "$(${PHP} ${HOME}/utilities/remote/mysqlalive.php ${SERVER_NAME} ${DB_U} ${DB_P} ${DB_N} ${DB_PORT} 2>/dev/null | ${SED} 's/ //g')" = "ALIVE" ] )
			then
				"${ECHO}" "ALIVE"
			fi
		fi
	fi

	if [ -f /usr/bin/php ] && ( [ "$(${HOME}/utilities/config/CheckConfigValue.sh DATABASE_DBaaS_INSTALLATION_TYPE:Postgres)" = "1" ] || [ "$(${HOME}/utilities/config/CheckConfigValue.sh DATABASEINSTALLATIONTYPE:Postgres)" = "1" ] || [ "$(${HOME}/utilities/config/CheckConfigValue.sh DATABASEDBaaSINSTALLATIONTYPE:Postgres)" = "1" ] )
	then
		if [ "$(${PHP} ${HOME}/utilities/remote/postgresalive.php ${SERVER_NAME} ${DB_U} ${DB_P} ${DB_N} ${DB_PORT} | ${SED} 's/ //g')" = "ALIVE" ]
		then
			"${ECHO}" "ALIVE"
		fi
	fi
fi
