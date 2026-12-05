#!/bin/sh
#: Name:        RestartWebserver.sh
#: Purpose:     Wintersys Agile Deployment Toolkit script (RestartWebserver.sh).
#: Author:      Peter Winter
#: Date:        16/12/2026
#: Version:     1.0
#:
#: Usage:       RestartWebserver.sh [options]
#:              RestartWebserver.sh [-h|--help]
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

if [ "$(${HOSTNAME} | ${GREP} "\-auth-")" != "" ]
then
	WEBSITE_URL="$(${HOME}/utilities/config/ExtractConfigValue.sh 'AUTHSERVERURL')"
else
	WEBSITE_URL="$(${HOME}/utilities/config/ExtractConfigValue.sh 'WEBSITEURL')"
fi

#Prevent ourselves even trying to restart of we are not secure
if [ ! -f ${HOME}/ssl/live/${WEBSITE_URL}/fullchain.pem ] || [ ! -f ${HOME}/ssl/live/${WEBSITE_URL}/privkey.pem ]
then
	exit
fi

WEBSERVER_CHOICE="$(${HOME}/utilities/config/ExtractConfigValue.sh 'WEBSERVERCHOICE')"
PHP_VERSION="$(${HOME}/utilities/config/ExtractConfigValue.sh 'PHPVERSION')"

if [ "${WEBSERVER_CHOICE}" = "NGINX" ]
then
	${HOME}/utilities/processing/RunServiceCommand.sh php${PHP_VERSION}-fpm stop
	${HOME}/utilities/processing/RunServiceCommand.sh php${PHP_VERSION}-fpm start
	${HOME}/utilities/processing/RunServiceCommand.sh "nginx" "stop"
	${HOME}/utilities/processing/RunServiceCommand.sh "nginx" "start"
fi
if [ "${WEBSERVER_CHOICE}" = "APACHE" ]
then
	${HOME}/utilities/processing/RunServiceCommand.sh php${PHP_VERSION}-fpm stop
	${HOME}/utilities/processing/RunServiceCommand.sh php${PHP_VERSION}-fpm start
	${HOME}/utilities/processing/RunServiceCommand.sh "apache2" "stop"
	${HOME}/utilities/processing/RunServiceCommand.sh "apache2" "start"
fi
if [ "${WEBSERVER_CHOICE}" = "LIGHTTPD" ]
then
	${HOME}/utilities/processing/RunServiceCommand.sh php${PHP_VERSION}-fpm stop
	${HOME}/utilities/processing/RunServiceCommand.sh php${PHP_VERSION}-fpm start
	${HOME}/utilities/processing/RunServiceCommand.sh "lighttpd" "stop"
	${HOME}/utilities/processing/RunServiceCommand.sh "lighttpd" "start"
fi

HOME="$(cat /home/homedir.dat)"

# If PHP is runing then we know that PHP must be installed so record this in case we missed it during installation
if [ "$(${PS} -ef | ${GREP} php | ${GREP} -v grep)" = "" ]
then
	"${TOUCH}" ${HOME}/runtime/installedsoftware/InstallApplicationLanguage.sh
fi
