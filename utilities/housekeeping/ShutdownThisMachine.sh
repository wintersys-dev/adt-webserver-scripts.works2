#!/bin/sh
#: Name:        ShutdownThisMachine.sh
#: Purpose:     Wintersys Agile Deployment Toolkit script (ShutdownThisMachine.sh).
#: Author:      Peter Winter
#: Date:        16/12/2026
#: Version:     1.0
#:
#: Usage:       ShutdownThisMachine.sh [options]
#:              ShutdownThisMachine.sh [-h|--help]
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
HOME="$(cat /home/homedir.dat)"
[ -r "${HOME}/utilities/config/Environment.sh" ] && . "${HOME}/utilities/config/Environment.sh"

if [ "${1}" = "-h" ] || [ "${1}" = "--help" ]
then
	"${GREP:-grep}" '^#:' "$0" | "${CUT:-cut}" -c 4-
	exit 0
fi

"${TOUCH}" ${HOME}/runtime/SHUTDOWN-INITIATED

"${ECHO}" ""
"${ECHO}" "###########################################################################################"
"${ECHO}" "Shutting down a machine with IP ADDRESS: $(${HOME}/utilities/processing/GetPublicIP.sh)"
"${ECHO}" "###########################################################################################"
"${ECHO}" ""

if [ "$(${HOSTNAME} | ${GREP} '^ws-')" != "" ]
then
	"${SLEEP}" "$(${SHUF} -i1-30 -n1)"

	if [ "$(${HOME}/services/datastore/config/wrapper/ListFromDatastore.sh "config" "BACKUP_RUNNING")" = "" ]
	then
		${HOME}/services/datastore/config/wrapper/PutToDatastore.sh "config" "BACKUP_RUNNING" "root" "local" "yes"
	fi
fi

MULTI_REGION="$(${HOME}/utilities/config/ExtractConfigValue.sh 'MULTIREGION')"
WEBSITE_URL="$(${HOME}/utilities/config/ExtractConfigValue.sh 'WEBSITEURL')"

if [ "${MULTI_REGION}" = "1" ]
then
	public_ip="$(${HOME}/utilities/processing/GetPublicIP.sh)"
	multi_region_bucket="$(${ECHO} ${WEBSITE_URL} | ${SED} 's/\./-/g')-multi-region"
	${HOME}/services/datastore/operations/DeleteFromDatastore.sh "multi-region" "dbaas_ips/${public_ip}" "distributed"
fi

cleanup()
{
	${HOME}/services/datastore/config/wrapper/DeleteFromDatastore.sh "config" "BACKUP_RUNNING" "local" >/dev/null 2>&1 || true
}
trap cleanup EXIT INT TERM HUP QUIT

"${HOME}/services/datastore/config/wrapper/PutToDatastore.sh" "config" "BACKUP_RUNNING" "root" "local" "no"

if [ "$(${HOSTNAME} | ${GREP} '^ws-')" != "" ]
then
	"${ECHO}" "Please wait whilst I perform a backup of your application"
	${HOME}/application/backup/Backup.sh "shutdown"
fi

# Put any shutdown processing that you need here

if [ "${1}" = "halt" ]
then
	"${SHUTDOWN}" -h now
elif [ "${1}" = "reboot" ]
then
	"${SHUTDOWN}" -r now
fi
