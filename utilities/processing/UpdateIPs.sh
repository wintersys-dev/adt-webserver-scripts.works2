#!/bin/sh
#: Name:        UpdateIPs.sh
#: Purpose:     If the webserver is up, write the IP of the webserver to the shared file system
#: Author:      Peter Winter
#: Date:        16/12/2026
#: Version:     1.0
#:
#: Usage:       UpdateIPs.sh [options]
#:              UpdateIPs.sh [-h|--help]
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

WEBSITE_URL="$(${HOME}/utilities/config/ExtractConfigValue.sh 'WEBSITEURL')"
MULTI_REGION="$(${HOME}/utilities/config/ExtractConfigValue.sh 'MULTIREGION')"

ip="$(${HOME}/utilities/processing/GetIP.sh)"
public_ip="$(${HOME}/utilities/processing/GetPublicIP.sh)"

if [ -f ${HOME}/runtime/SHUTDOWN-INITIATED ]
then
	${HOME}/services/datastore/config/wrapper/DeleteFromDatastore.sh "config"  "webserverpublicips/${public_ip}" "local"
	${HOME}/services/datastore/config/wrapper/DeleteFromDatastore.sh "config"  "webserverips/${ip}" "local"
	exit
fi

if [ "${ip}" = "" ] || [ "${public_ip}" = "" ]
then
	exit
fi

if [ "$(${HOSTNAME} | ${GREP} '\-rp-')" != "" ]
then
	${HOME}/services/datastore/config/wrapper/PutToDatastore.sh "config" "${ip}" "reverseproxyips/" "local" "no"
	${HOME}/services/datastore/config/wrapper/PutToDatastore.sh "config" "${public_ip}" "reverseproxypublicips/" "local" "no"
elif [ "$(${HOSTNAME} | ${GREP} '^ws-')" != "" ]
then
	${HOME}/services/datastore/config/wrapper/PutToDatastore.sh "config" "${ip}" "webserverips/" "local" "no"
	${HOME}/services/datastore/config/wrapper/PutToDatastore.sh "config" "${public_ip}" "webserverpublicips/" "local" "no"
elif [ "$(${HOSTNAME} | ${GREP} '\-auth-')" != "" ]
then
	${HOME}/services/datastore/config/wrapper/PutToDatastore.sh "config" "${ip}" "authenticatorip/" "local" "no"
	${HOME}/services/datastore/config/wrapper/PutToDatastore.sh "config" "${public_ip}" "authenticatorpublicip/" "local" "no"
fi

if [ "${MULTI_REGION}" = "1" ] && [ ! -f ${HOME}/runtime/SHUTDOWN-INITIATED ]
then
	multi_region_bucket="$(${ECHO} ${WEBSITE_URL} | ${SED} 's/\./-/g')-multi-region"
	${HOME}/services/datastore/operations/PutToDatastore.sh "multi-region" "${public_ip}" "dbaas_ips" "distributed" "no"
fi

if [ "$(${HOSTNAME} | ${GREP} '^ws-')" != "" ]
then
	webserver_ips="$(${HOME}/services/datastore/config/wrapper/ListFromDatastore.sh "config" "webserverips/*" | ${SED} "s/${ip}//g" | ${SED} 's/  / /g')"

	if [ ! -d ${HOME}/runtime/otherwebserverips ]
	then
		"${MKDIR}" ${HOME}/runtime/otherwebserverips
	fi

	existing_webserver_ips="$(${FIND} ${HOME}/runtime/otherwebserverips -type f)"

	for webserver_ip in $("${ECHO}" ${webserver_ips} | "${SED}" "s/${ip}//g")
	do
		if [ ! -f ${HOME}/runtime/otherwebserverips/${webserver_ip} ]
		then
			"${TOUCH}" ${HOME}/runtime/otherwebserverips/${webserver_ip}
		fi
	done

	if [ -f ${HOME}/runtime/otherwebserverips/${ip} ]
	then
		"${RM}" ${HOME}/runtime/otherwebserverips/${ip}
	fi

	for webserver_ip in ${existing_webserver_ips}
	do
		if [ "$(${ECHO} ${webserver_ips} | ${GREP} ${webserver_ip})" = "" ]
		then
			if [ -f ${HOME}/runtime/otherwebserverips/${webserver_ip} ]
			then
				"${RM}" ${HOME}/runtime/otherwebserverips/${webserver_ip}
			fi
		fi
	done
fi
