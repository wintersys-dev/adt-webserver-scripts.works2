#!/bin/sh
#: Name:        InstallLighttpd.sh
#: Purpose:     This script will install the lighttpd webserver
#: Author:      Peter Winter
#: Date:        16/12/2026
#: Version:     1.0
#:
#: Usage:       InstallLighttpd.sh [options]
#:              InstallLighttpd.sh [-h|--help]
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
update_command="${manager} ${options} update"
install_command="${manager} ${options} install"

${HOME}/installation/PurgeApache.sh

cloud_init="0"
if [ "$(${HOME}/utilities/config/ExtractBuildStyleValues.sh "LIGHTTPD" | ${GREP} ':cloud-init')" != "" ]
then
	cloud_init="1"
fi

count="0"
while ( [ ! -f /usr/sbin/lighttpd ] || [ "${cloud_init}" = "1" ] )&& [ "${count}" -lt "5" ]
do
	if [ "${manager}" != "" ]
	then
		if [ "${BUILDOS}" = "ubuntu" ]
		then
			if [ "$(${HOSTNAME} | ${GREP} '\-auth-')" != "" ]
			then
				eval ${install_command} apache2-utils ${tail_options}
			fi
			if [ "$(${HOME}/utilities/config/CheckBuildStyle.sh 'LIGHTTPD:source')" = "1" ]
			then
				if [ ! -f /etc/lighttpd/BUILT_FROM_SOURCE ]
				then
					eval ${update_command}
					software_package_list="$(${HOME}/utilities/config/ExtractBuildStyleValues.sh "LIGHTTPD:software-packages" "stripped")"
					if [ "${software_package_list}" != "" ]
					then
						eval ${install_command} ${software_package_list} ${tail_options}
					fi
					${HOME}/installation/lighttpd/BuildLighttpdFromSource.sh
				fi
			elif [ "$(${HOME}/utilities/config/CheckBuildStyle.sh 'LIGHTTPD:repo')" = "1" ]
			then
				eval ${install_command} lighttpd ${tail_options}
			fi
			if [ "$(${HOME}/utilities/config/CheckBuildStyle.sh 'LIGHTTPD:cloud-init')" = "1" ] || [ "$(${HOME}/utilities/config/CheckBuildStyle.sh 'LIGHTTPD:repo')" = "1" ]
			then
				if [ "$(${HOSTNAME} | ${GREP} 'auth-')" != "" ]
				then
					modules_list="mod_fastcgi"
				elif [ "$(${HOSTNAME} | ${GREP} '\-rp-')" != "" ]
				then
					modules_list="mod_openssl mod_accesslog mod_deflate mod_setenv mod_access mod_expire mod_compress mod_redirect mod_rewrite mod_proxy mod_auth mod_authn_file"
				elif [ "$(${HOSTNAME} | ${GREP} '^ws-')" != "" ]
				then
					modules_list="$(${HOME}/utilities/config/ExtractBuildStyleValues.sh "LIGHTTPD:modules-list" "stripped")"
				fi
				if [ "${modules_list}" != "" ]
				then
					"${ECHO}" "server.modules = (" > /etc/lighttpd/modules.conf
					for module in ${modules_list}
					do
						"${ECHO}" '"'${module}'",' >> /etc/lighttpd/modules.conf
					done
					"${TRUNCATE}" -s -2 /etc/lighttpd/modules.conf
					"${ECHO}" "" >> /etc/lighttpd/modules.conf
					"${ECHO}" ")" >> /etc/lighttpd/modules.conf
				else
					"${ECHO}" "" > /etc/lighttpd/modules.conf
				fi
				"${TOUCH}" /etc/lighttpd/BUILT_FROM_REPO
			fi
		fi

		if [ "${BUILDOS}" = "debian" ]
		then
			if [ "$(${HOSTNAME} | ${GREP} '\-auth-')" != "" ]
			then
				eval ${install_command} apache2-utils ${tail_options}
			fi
			if [ "$(${HOME}/utilities/config/CheckBuildStyle.sh 'LIGHTTPD:source')" = "1" ]
			then
				if [ ! -f /etc/lighttpd/BUILT_FROM_SOURCE ]
				then
					eval ${update_command}
					software_package_list="$(${HOME}/utilities/config/ExtractBuildStyleValues.sh "LIGHTTPD:software-packages" "stripped")"
					if [ "${software_package_list}" != "" ]
					then
						eval ${install_command} ${software_package_list} ${tail_options}
					fi
					${HOME}/installation/lighttpd/BuildLighttpdFromSource.sh
				fi
			elif [ "$(${HOME}/utilities/config/CheckBuildStyle.sh 'LIGHTTPD:repo')" = "1" ]
			then
				eval ${install_command} lighttpd ${tail_options}
			fi
			if [ "$(${HOME}/utilities/config/CheckBuildStyle.sh 'LIGHTTPD:cloud-init')" = "1" ] || [ "$(${HOME}/utilities/config/CheckBuildStyle.sh 'LIGHTTPD:repo')" = "1" ]
			then
				if [ "$(${HOSTNAME} | ${GREP} 'auth-')" != "" ]
				then
					modules_list="mod_fastcgi"
				elif [ "$(${HOSTNAME} | ${GREP} '\-rp-')" != "" ]
				then
					modules_list="mod_openssl mod_accesslog mod_deflate mod_setenv mod_access mod_expire mod_compress mod_redirect mod_rewrite mod_proxy mod_auth mod_authn_file"
				elif [ "$(${HOSTNAME} | ${GREP} '^ws-')" != "" ]
				then
					modules_list="$(${HOME}/utilities/config/ExtractBuildStyleValues.sh "LIGHTTPD:modules-list" "stripped")"
				fi

				if [ "${modules_list}" != "" ]
				then
					"${ECHO}" "server.modules = (" > /etc/lighttpd/modules.conf
					for module in ${modules_list}
					do
						"${ECHO}" '"'${module}'",' >> /etc/lighttpd/modules.conf
					done

					"${TRUNCATE}" -s -2 /etc/lighttpd/modules.conf
					"${ECHO}" "" >> /etc/lighttpd/modules.conf
					"${ECHO}" ")" >> /etc/lighttpd/modules.conf
				else
					"${ECHO}" "" > /etc/lighttpd/modules.conf
				fi
				"${TOUCH}" /etc/lighttpd/BUILT_FROM_REPO
			fi
		fi
	fi
	count="$((count + 1))"
done

if [ ! -f /usr/sbin/lighttpd ] && [ "${count}" = "5" ]
then
	${HOME}/services/email/SendEmail.sh "INSTALLATION ERROR LIGHTTPD" "I believe that lighttpd hasn't installed correctly, please investigate" "ERROR"
else
	"${TOUCH}" ${HOME}/runtime/installedsoftware/InstallLighttpd.sh
fi
