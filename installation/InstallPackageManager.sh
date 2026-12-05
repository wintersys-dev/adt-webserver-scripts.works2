#!/bin/sh
#: Name:        InstallPackageManager.sh
#: Purpose:     This script will perform a software update
#: Author:      Peter Winter
#: Date:        16/12/2026
#: Version:     1.0
#:
#: Usage:       InstallPackageManager.sh [options]
#:              InstallPackageManager.sh [-h|--help]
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

CLOUDHOST="$(${HOME}/utilities/config/ExtractConfigValue.sh 'CLOUDHOST')"

if [ "$(${HOME}/utilities/config/ExtractBuildStyleValues.sh "PACKAGEMANAGER" | ${AWK} -F':' '{print $NF}')" = "apt" ]
then
	if [ "${BUILDOS}" = "ubuntu" ]
	then
		"${YES}" | "${DPKG}" --configure -a
		DEBIAN_FRONTEND=noninteractive "${APT_GET}" -o DPkg::Lock::Timeout=-1 install -y -qq apt-utils
	fi

	if [ "${BUILDOS}" = "debian" ]
	then
		"${YES}" | "${DPKG}" --configure -a
		DEBIAN_FRONTEND=noninteractive "${APT_GET}" -o DPkg::Lock::Timeout=-1 install -y -qq apt-utils
	fi
fi

if [ "$(${HOME}/utilities/config/ExtractBuildStyleValues.sh "PACKAGEMANAGER" | ${AWK} -F':' '{print $NF}')" = "apt-get" ]
then
	if [ "${BUILDOS}" = "ubuntu" ]
	then
		"${YES}" | "${DPKG}" --configure -a
		DEBIAN_FRONTEND=noninteractive "${APT_GET}" -o DPkg::Lock::Timeout=-1 install -y -qq apt-utils
	fi

	if [ "${BUILDOS}" = "debian" ]
	then
		"${YES}" | "${DPKG}" --configure -a
		DEBIAN_FRONTEND=noninteractive "${APT_GET}" -o DPkg::Lock::Timeout=-1 install -y -qq apt-utils
	fi
fi

if [ "$(${HOME}/utilities/config/ExtractBuildStyleValues.sh "PACKAGEMANAGER" | ${AWK} -F':' '{print $NF}')" = "nala" ]
then
	if [ "${BUILDOS}" = "ubuntu" ]
	then
		${HOME}/installation/InstallNala.sh ${BUILDOS}
	fi

	if [ "${BUILDOS}" = "debian" ]
	then
		${HOME}/installation/InstallNala.sh ${BUILDOS}
	fi
fi

if [ "$(${HOME}/utilities/config/ExtractBuildStyleValues.sh "PACKAGEMANAGER" | ${AWK} -F':' '{print $NF}')" = "aptitude" ]
then
	if [ "${BUILDOS}" = "ubuntu" ]
	then
		${HOME}/installation/InstallAptitude.sh ${BUILDOS}
	fi

	if [ "${BUILDOS}" = "debian" ]
	then
		${HOME}/installation/InstallAptitude.sh ${BUILDOS}
	fi
fi
