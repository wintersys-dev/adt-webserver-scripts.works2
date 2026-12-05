#!/bin/sh
#: Name:        InstallVirginApplication.sh
#: Purpose:     This script will download and install a virgin copy of an Application.
#: Author:      Peter Winter
#: Date:        16/12/2026
#: Version:     1.0
#:
#: Usage:       InstallVirginApplication.sh [options]
#:              InstallVirginApplication.sh [-h|--help]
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
APPLICATION="$(${HOME}/utilities/config/ExtractConfigValue.sh 'APPLICATION')"

if [ ! -d ${HOME}/logs/application_installation/${APPLICATION} ]
then
	"${MKDIR}" -p ${HOME}/logs/application_installation/${APPLICATION}
fi

log_file="/${APPLICATION}_installation_out_$(${DATE} | ${SED} 's/ //g')"
err_file="/${APPLICATION}_installation_err_$(${DATE} | ${SED} 's/ //g')"

"${ECHO}" "Log file is at: ${HOME}/logs/application_installation//${APPLICATION}/${log_file}"
"${ECHO}" "Error file is at: ${HOME}/logs/application_installation//${APPLICATION}/${err_file}"

exec 1>>${HOME}/logs/application_installation/${APPLICATION}/${log_file}
exec 2>>${HOME}/logs/application_installation/${APPLICATION}/${err_file}

if [ -d ${HOME}/application/installation/cms/${APPLICATION} ]
then
	${HOME}/application/installation/cms/${APPLICATION}/InstallVirginApplication.sh
elif [ -d ${HOME}/application/installation/3rd-party/${APPLICATION} ]
then
	${HOME}/application/installation/3rd-party/${APPLICATION}/InstallVirginApplication.sh
fi

#for applicationdir in $(/bin/ls -d ${HOME}/application/configuration/*/ | /bin/sed 's;/$;;g' | /usr/bin/awk -F'/' '{print $NF}')
#do
#        if ( [ "${APPLICATION}" = "${applicationdir}" ] )
#        then
#                ${HOME}/application/installation/${APPLICATION}/InstallVirginApplication.sh
#                break
#        fi
#done
