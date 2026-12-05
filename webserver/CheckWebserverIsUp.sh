#!/bin/sh
#: Name:        CheckWebserverIsUp.sh
#: Purpose:     Check if the webserver is running and if it isn't try and start it
#: Author:      Peter Winter
#: Date:        16/12/2026
#: Version:     1.0
#:
#: Usage:       CheckWebserverIsUp.sh [options]
#:              CheckWebserverIsUp.sh [-h|--help]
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

if [ ! -f ${HOME}/runtime/WEBSERVER_READY ]
then
	exit
fi

if [ "$(${HOSTNAME} | ${GREP} "\-auth-")" != "" ]
then
	WEBSITE_URL="$(${HOME}/utilities/config/ExtractConfigValue.sh 'AUTHSERVERURL')"
else
	WEBSITE_URL="$(${HOME}/utilities/config/ExtractConfigValue.sh 'WEBSITEURL')"
fi

PHP_VERSION="$(${HOME}/utilities/config/ExtractConfigValue.sh 'PHPVERSION')"
APPLICATION_LANGUAGE="$(${HOME}/utilities/config/ExtractConfigValue.sh 'APPLICATIONLANGUAGE')"

online="1"
probe_file="adt-probe.html"

# We don't want to be up if we are not secure
if [ ! -f ${HOME}/ssl/live/${WEBSITE_URL}/fullchain.pem ] || [ ! -f ${HOME}/ssl/live/${WEBSITE_URL}/privkey.pem ]
then
	online="0"
fi

if [ "${APPLICATION_LANGUAGE}" = "PHP" ]
then
	probe_file="adt-probe.php"
	if [ "`${CURL} --insecure https://localhost:443/${probe_file} 2>/dev/null | ${GREP} 'ALIVE'`" = "" ]
	then
		${HOME}/utilities/processing/RunServiceCommand.sh php${PHP_VERSION}-fpm restart
		if [ "`${CURL} --insecure https://localhost:443/${probe_file} 2>/dev/null  | ${GREP} 'ALIVE'`" != "ALIVE" ]
		then
			online="0"
		else
			online="2"
		fi
	fi
fi

if [ "`${CURL} --insecure https://localhost:443/${probe_file} 2>/dev/null  | ${GREP} 'ALIVE'`" = "" ] && [ "${online}" = "0" ]
then
	${HOME}/webserver/RestartWebserver.sh
	if [ "`${CURL} --insecure https://localhost:443/${probe_file} 2>/dev/null  | ${GREP} 'ALIVE'`" != "ALIVE" ]
	then
		online="0"
	else
		online="2"
	fi
fi

if [ ! -d ${HOME}/runtime/webserver_status_audit ]
then
	"${MKDIR}" -p ${HOME}/runtime/webserver_status_audit
fi

if [ "${online}" = "0" ]
then
	"${ECHO}" "`${HOSTNAME}` is offline at `${DATE}`" >> ${HOME}/runtime/webserver_status_audit/webserver_status.log
fi

if [ "${online}" = "2" ]
then
	"${ECHO}" "`${HOSTNAME}` is online at `${DATE}`" >> ${HOME}/runtime/webserver_status_audit/webserver_status.log
fi

if [ "${online}" = "1" ] && [ ! -f ${HOME}/runtime/BEEN_ONLINE ]
then
	if [ "`${HOME}/services/datastore/config/wrapper/ListFromDatastore.sh "config" "INSTALLED_SUCCESSFULLY"`" = "INSTALLED_SUCCESSFULLY" ]
	then
		private_ip="`${HOME}/utilities/processing/GetIP.sh`"
		${HOME}/services/datastore/config/wrapper/PutToDatastore.sh "config" "${private_ip}" "beenonline" "local" "no"
		if [ "`${HOME}/services/datastore/config/wrapper/ListFromDatastore.sh "config" "beenonline/*" | ${GREP} ${private_ip}`" != "" ]
		then
			"${TOUCH}" ${HOME}/runtime/BEEN_ONLINE
		fi
	fi
fi
