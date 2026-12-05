#!/bin/sh
#: Name:        InstallPostgresClient.sh
#: Purpose:     This  will install postgres server
#: Author:      Peter Winter
#: Date:        16/12/2026
#: Version:     1.0
#:
#: Usage:       InstallPostgresClient.sh [options]
#:              InstallPostgresClient.sh [-h|--help]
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

manager=""
options=""
tail_options=""
if [ "$(${HOME}/utilities/config/ExtractBuildStyleValues.sh "PACKAGEMANAGER" | ${AWK} -F':' '{print $NF}')" = "apt" ]
then
	manager="${APT}"
	options="-o DPkg::Lock::Timeout=-1 -o Dpkg::Use-Pty=0 -qq -y"
elif [ "$(${HOME}/utilities/config/ExtractBuildStyleValues.sh "PACKAGEMANAGER" | ${AWK} -F':' '{print $NF}')" = "apt-get" ]
then
	manager="${APT_GET}"
	options="-o DPkg::Lock::Timeout=-1 -o Dpkg::Use-Pty=0 -qq -y"
elif [ "$(${HOME}/utilities/config/ExtractBuildStyleValues.sh "PACKAGEMANAGER" | ${AWK} -F':' '{print $NF}')" = "nala" ]
then
	manager="${HOME}/installation/nala_wrapper.sh"
	tail_options="-y"
elif [ "$(${HOME}/utilities/config/ExtractBuildStyleValues.sh "PACKAGEMANAGER" | ${AWK} -F':' '{print $NF}')" = "aptitude" ]
then
	manager="${HOME}/installation/aptitude_wrapper.sh"
	options="-y -o Dpkg::Options::='--force-confdef' -o Dpkg::Options::='--force-confold'"
fi

export DEBIAN_FRONTEND=noninteractive
install_command="${manager} ${options} install "
update_command="${manager} ${options} update "

count="0"
while [ ! -x /usr/bin/psql ] && [ "${count}" -lt "5" ]
do
	if [ "${manager}" != "" ]
	then
		#For postgres if it is already installed on the OS we default to the installed version otherwise we install the user's requested version
		if [ "${BUILDOS}" = "ubuntu" ]
		then
			if [ "`${HOME}/utilities/config/ExtractBuildStyleValues.sh "POSTGRES" | ${AWK} -F':' '{print $NF}'`" != "cloud-init" ]
			then
				postgres_version="`${HOME}/utilities/config/ExtractBuildStyleValues.sh "POSTGRES" | ${AWK} -F':' '{print $NF}'`"
				${install_command} postgresql-common ${tail_options}
				"${YES}" | /usr/share/postgresql-common/pgdg/apt.postgresql.org.sh
				${install_command} postgresql-client-${postgres_version} ${tail_options}
			fi
		fi

		if [ "${BUILDOS}" = "debian" ] && [ ! -f /usr/lib/postgresql ]
		then
			if [ "`${HOME}/utilities/config/ExtractBuildStyleValues.sh "POSTGRES" | ${AWK} -F':' '{print $NF}'`" != "cloud-init" ]
			then
				postgres_version="`${HOME}/utilities/config/ExtractBuildStyleValues.sh "POSTGRES" | ${AWK} -F':' '{print $NF}'`"
				${install_command} postgresql-common ${tail_options}
				"${YES}" | /usr/share/postgresql-common/pgdg/apt.postgresql.org.sh
				${install_command} postgresql-client-${postgres_version} ${tail_options}
			fi
		fi
	fi
	count="`${EXPR} ${count} + 1`"
done

if [ ! -x /usr/bin/psql ] && [ "${count}" = "5" ]
then
	${HOME}/services/email/SendEmail.sh "INSTALLATION ERROR POSTGRES" "I believe that postgres client hasn't installed correctly, please investigate" "ERROR"
else
	"${TOUCH}" ${HOME}/runtime/installedsoftware/InstallPostgresClient.sh
fi
