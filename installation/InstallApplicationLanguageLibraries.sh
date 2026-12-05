#!/bin/sh
#: Name:        InstallApplicationLanguageLibraries.sh
#: Purpose:     This script will install the php modules needed for the current application type
#: Author:      Peter Winter
#: Date:        16/12/2026
#: Version:     1.0
#:
#: Usage:       InstallApplicationLanguageLibraries.sh [options]
#:              InstallApplicationLanguageLibraries.sh [-h|--help]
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
if [ "$(${HOME}/utilities/config/CheckConfigValue.sh APPLICATIONLANGUAGE:PHP)" = "0" ]
then
	exit
fi

BUILDOS="$(${HOME}/utilities/config/ExtractConfigValue.sh 'BUILDOS')"
BUILDOS_VERSION="$(${HOME}/utilities/config/ExtractConfigValue.sh 'BUILDOSVERSION')"
PHP_VERSION="$(${HOME}/utilities/config/ExtractConfigValue.sh 'PHPVERSION')"
WEBSERVER_TYPE="$(${HOME}/utilities/config/ExtractConfigValue.sh 'WEBSERVERCHOICE')"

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
add_repository_command="${ADD_APT_REPOSITORY} -y "
install_command="${manager} ${options} install "
update_command="${manager} ${options} update "

if [ "${manager}" != "" ]
then
	if [ "${BUILDOS}" = "ubuntu" ]
	then
		if [ "${BUILDOS_VERSION}" = "24.04" ] || [ "${BUILDOS_VERSION}" = "26.04" ]
		then
			if ( [ "${BUILDOS_VERSION}" = "24.04" ] && [ "${PHP_VERSION}" = "8.3" ] ) || ( [ "${BUILDOS_VERSION}" = "26.04" ] && [ "${PHP_VERSION}" = "8.5" ] )
			then
				PHP_VERSION=""
			fi

			php_application_modules="$(${GREP} "^PHP_MODULES:" ${HOME}/runtime/application.dat | ${SED} 's/^PHP_MODULES://g' | "${SED}" 's/:/ /g')"

			for module in ${php_application_modules}
			do
				${install_command} php${PHP_VERSION}-${module} ${tail_options}
			done

			application_libraries="$(${GREP} "^REQUIRED_SOFTWARE_LIBRARIES:" ${HOME}/runtime/application.dat | ${SED} 's/^REQUIRED_SOFTWARE_LIBRARIES://g' | "${SED}" 's/:/ /g')"

			for library in ${application_libraries}
			do
				${install_command} ${library} ${tail_options}
			done
		fi
	fi

	if [ "${BUILDOS}" = "debian" ]
	then
		if [ "${BUILDOS_VERSION}" = "13" ]
		then
			if [ "${BUILDOS_VERSION}" = "13" ] && [ "${PHP_VERSION}" = "8.4" ]
			then
				PHP_VERSION=""
			fi
		fi

		php_application_modules="$(${GREP} "^PHP_MODULES:" ${HOME}/runtime/application.dat | ${SED} 's/^PHP_MODULES://g' | "${SED}" 's/:/ /g')"

		for module in ${php_application_modules}
		do
			${install_command} php${PHP_VERSION}-${module} ${tail_options}
		done

		application_libraries="$(${GREP} "^REQUIRED_SOFTWARE_LIBRARIES:" ${HOME}/runtime/application.dat | ${SED} 's/^REQUIRED_SOFTWARE_LIBRARIES://g' | "${SED}" 's/:/ /g')"

		for library in ${application_libraries}
		do
			${install_command} ${library} ${tail_options}
		done
	fi
fi

"${TOUCH}" ${HOME}/runtime/installedsoftware/InstallApplicationLanguageLibraries.sh
