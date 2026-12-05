#!/bin/sh
#: Name:        InstallWebserver.sh
#: Purpose:     Wintersys Agile Deployment Toolkit script (InstallWebserver.sh).
#: Author:      Peter Winter
#: Date:        16/12/2026
#: Version:     1.0
#:
#: Usage:       InstallWebserver.sh [options]
#:              InstallWebserver.sh [-h|--help]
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

set -x

WEBSERVER_TYPE="$(${HOME}/utilities/config/ExtractConfigValue.sh 'WEBSERVERCHOICE')"
WEBSITE_URL="$(${HOME}/utilities/config/ExtractConfigValue.sh 'WEBSITEURL')"
WEBSITE_NAME="$(${ECHO} ${WEBSITE_URL} | ${AWK} -F'.' '{print $2}')"
SERVER_USER="$(${HOME}/utilities/config/ExtractConfigValue.sh 'SERVERUSER')"

buildos=""

if [ "${1}" != "" ]
then
	buildos="${1}"
fi

if [ "${buildos}" = "" ]
then
	BUILDOS="$(${HOME}/utilities/config/ExtractConfigValue.sh 'BUILDOS')"
else
	BUILDOS="${buildos}"
fi

if [ "${WEBSERVER_TYPE}" = "NGINX" ]
then
	${HOME}/installation/InstallNGINX.sh ${BUILDOS}
	#  while ( [ ! -f ${HOME}/runtime/BESPOKE_APPLICATION_INSTALLED ] )
	#  do
	#          /bin/sleep 1
	#  done
	${HOME}/webserver/configuration/ConfigureNginxForApplication.sh
fi

if [ "${WEBSERVER_TYPE}" = "APACHE" ]
then
	${HOME}/installation/InstallApache.sh ${BUILDOS}
	#  while ( [ ! -f ${HOME}/runtime/BESPOKE_APPLICATION_INSTALLED ] )
	#  do
	#          /bin/sleep 1
	#  done
	${HOME}/webserver/configuration/ConfigureApacheForApplication.sh
fi

if [ "${WEBSERVER_TYPE}" = "LIGHTTPD" ]
then
	${HOME}/installation/InstallLighttpd.sh ${BUILDOS}
	#  while ( [ ! -f ${HOME}/runtime/BESPOKE_APPLICATION_INSTALLED ] )
	#  do
	#          /bin/sleep 1
	#  done
	${HOME}/webserver/configuration/ConfigureLighttpdForApplication.sh

fi

"${TOUCH}" ${HOME}/runtime/installedsoftware/InstallWebserver.sh
