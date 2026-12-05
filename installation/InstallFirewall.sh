#!/bin/sh
#: Name:        InstallFirewall.sh
#: Purpose:     This script will  install firewall
#: Author:      Peter Winter
#: Date:        16/12/2026
#: Version:     1.0
#:
#: Usage:       InstallFirewall.sh [options]
#:              InstallFirewall.sh [-h|--help]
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
set -x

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

HOME="$(cat /home/homedir.dat)"
[ -r "${HOME}/utilities/config/Environment.sh" ] && . "${HOME}/utilities/config/Environment.sh"

if [ "${1}" = "-h" ] || [ "${1}" = "--help" ]
then
	"${GREP:-grep}" '^#:' "$0" | "${CUT:-cut}" -c 4-
	exit 0
fi

firewall=""
if [ "$(${HOME}/utilities/config/ExtractBuildStyleValues.sh "FIREWALL" | ${AWK} -F':' '{print $2}')" = "ufw" ]
then
	firewall="ufw"
elif [ "$(${HOME}/utilities/config/ExtractBuildStyleValues.sh "FIREWALL" | ${AWK} -F':' '{print $2}')" = "iptables" ]
then
	firewall="iptables"
fi

if [ "${firewall}" = "ufw" ]
then
	${HOME}/installation/InstallUFW.sh ${BUILDOS}
elif [ "${firewall}" = "iptables" ]
then
	${HOME}/installation/InstallIPTables.sh ${BUILDOS}
fi

${HOME}/installation/InstallFail2Ban.sh ${BUILDOS}
