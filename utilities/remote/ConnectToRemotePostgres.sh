#!/bin/sh
#: Name:        ConnectToRemotePostgres.sh
#: Purpose:     Connect to the remote Postgres database and execute a query if
#: Author:      Peter Winter
#: Date:        16/12/2026
#: Version:     1.0
#:
#: Usage:       ConnectToRemotePostgres.sh [options]
#:              ConnectToRemotePostgres.sh [-h|--help]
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

if [ "$(${HOSTNAME} | ${GREP} "\-rp-")" != "" ] || [ "$(${HOSTNAME} | ${GREP} "\-auth-")" != "" ]
then
	"${ECHO}" "Can't connect to database from this machine type"
	exit
fi

num_args="$#"
count="1"
sql_command=""

while [ "${num_args}" != "0" ] && [ "${count}" -le "${num_args}" ]
do
	sql_command="${sql_command} ${1}"
	count="$((count + 1))"
	shift
done

SERVER_USER="$(${HOME}/utilities/config/ExtractConfigValue.sh 'SERVERUSER')"
SERVER_USER_PASSWORD="$(${HOME}/utilities/config/ExtractConfigValue.sh 'SERVERUSERPASSWORD')"
SUDO="${ECHO} ${SERVER_USER_PASSWORD} | ${SUDO} -S "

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

if [ -n "${ADT_DB_NAME}" ]
then
	DB_N="$(${ECHO} "${ADT_DB_NAME}" | ${TR} '[:upper:]' '[:lower:]')"
else
	DB_N="$(${HOME}/utilities/config/ExtractConfigValue.sh 'DBNAME' | "${TR}" '[:upper:]' '[:lower:]')"
fi

if [ "$(${HOME}/utilities/config/CheckConfigValue.sh DATABASEINSTALLATIONTYPE:DBaaS)" = "1" ]
then
	HOST="$(${HOME}/utilities/config/ExtractConfigValue.sh 'DBIDENTIFIER')"
	export PGSSLMODE=verify-full
	export PGSSLROOTCERT="${HOME}/runtime/DBaaS_CERT"
else
	HOST="$(${HOME}/services/datastore/config/wrapper/ListFromDatastore.sh "config" "databaseip/*")"
	HOST2="$(${HOME}/services/datastore/config/wrapper/ListFromDatastore.sh "config" "databasepublicip/*")"
	export PGSSLMODE=require
fi

DB_PORT="$(${HOME}/utilities/config/ExtractConfigValue.sh 'DBPORT')"

if [ "${sql_command}" != "" ]
then
	PGPASSWORD="${DB_P}" "${PSQL}" -t -U ${DB_U} -h ${HOST} -p ${DB_PORT} ${DB_N} -c "${sql_command}"
else
	PGPASSWORD="${DB_P}" "${PSQL}" -U ${DB_U} -h ${HOST} -p ${DB_PORT} ${DB_N}
fi
