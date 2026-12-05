#!/bin/sh
#: Name:        InstallGoofyFS.sh
#: Purpose:     This will install Goofys
#: Author:      Peter Winter
#: Date:        16/12/2026
#: Version:     1.0
#:
#: Usage:       InstallGoofyFS.sh [options]
#:              InstallGoofyFS.sh [-h|--help]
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

cwd="$(${PWD})"

count="0"
while [ ! -f /usr/bin/goofys ] && [ "${count}" -lt "5" ]
do
	if [ "${BUILDOS}" = "ubuntu" ]
	then
		${HOME}/installation/InstallLibFuse2.sh ${BUILDOS}
		if [ "$(${HOME}/utilities/config/CheckBuildStyle.sh 'DATASTOREMOUNTTOOL:goof:binary')" = "1" ]
		then
			"${WGET}" -O "${GOOFYS}" https://github.com/kahing/goofys/releases/latest/download/goofys
			"${CHMOD}" 755 "${GOOFYS}"
		fi

		if [ "$(${HOME}/utilities/config/CheckBuildStyle.sh 'DATASTOREMOUNTTOOL:goof:source')" = "1" ]
		then
			#	${HOME}/installation/InstallGo.sh ${BUILDOS}
			cd /opt
			${HOME}/services/git/CloneRepository.sh "kahing" "master" "/opt" "github" "goofys"
			cd goofys
			"${GIT}" submodule init
			"${GIT}" submodule update
			"${GO}" install
			"${CP}" ${HOME}/go/bin/goofys /usr/bin
			cd ..
			"${RM}" -r goofys
			cd ${cwd}
		fi
	fi

	if [ "${BUILDOS}" = "debian" ]
	then
		${HOME}/installation/InstallLibFuse2.sh ${BUILDOS}
		if [ "$(${HOME}/utilities/config/CheckBuildStyle.sh 'DATASTOREMOUNTTOOL:goof:binary')" = "1" ]
		then
			"${WGET}" -O "${GOOFYS}" https://github.com/kahing/goofys/releases/latest/download/goofys
			"${CHMOD}" 755 "${GOOFYS}"
		fi
		if [ "$(${HOME}/utilities/config/CheckBuildStyle.sh 'DATASTOREMOUNTTOOL:goof:source')" = "1" ]
		then
			#	${HOME}/installation/InstallGo.sh ${BUILDOS}
			cd /opt
			${HOME}/services/git/CloneRepository.sh "kahing" "master" "/opt" "github" "goofys"
			cd goofys
			"${GIT}" submodule init
			"${GIT}" submodule update
			"${GO}" install
			"${CP}" ${HOME}/go/bin/goofys /usr/bin
			cd ..
			"${RM}" -r goofys
			cd ${cwd}
		fi
	fi
	count="$((count + 1))"
done

if [ ! -x /usr/bin/goofys ] && [ "${count}" = "5" ]
then
	${HOME}/services/email/SendEmail.sh "INSTALLATION ERROR GOOFYS" "I believe that goofys hasn't installed correctly, please investigate" "ERROR"
else
	"${TOUCH}" ${HOME}/runtime/installedsoftware/InstallGoofyFS.sh
fi
