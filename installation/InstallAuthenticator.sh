#!/bin/sh
#: Name:        InstallAuthenticator.sh
#: Purpose:     This script will install the chosen webserver configured as an authenticator
#: Author:      Peter Winter
#: Date:        16/12/2026
#: Version:     1.0
#:
#: Usage:       InstallAuthenticator.sh [options]
#:              InstallAuthenticator.sh [-h|--help]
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

if [ "$(${HOME}/utilities/config/CheckConfigValue.sh WEBSERVERCHOICE:APACHE)" = "1" ]
then
	${HOME}/installation/InstallApache.sh ${BUILDOS}
	${HOME}/webserver/configuration/ConfigureApacheForAuthenticator.sh
fi

if [ "$(${HOME}/utilities/config/CheckConfigValue.sh WEBSERVERCHOICE:NGINX)" = "1" ]
then
	${HOME}/installation/InstallNGINX.sh ${BUILDOS}
	${HOME}/webserver/configuration/ConfigureNginxForAuthenticator.sh
fi

if [ "$(${HOME}/utilities/config/CheckConfigValue.sh WEBSERVERCHOICE:LIGHTTPD)" = "1" ]
then
	${HOME}/installation/InstallLighttpd.sh ${BUILDOS}
	${HOME}/webserver/configuration/ConfigureLighttpdForAuthenticator.sh
fi

"${TOUCH}" ${HOME}/runtime/installedsoftware/InstallAuthenticator.sh
