#!/bin/sh
#: Name:        InstallApache.sh
#: Purpose:     This script will install the apache webserver
#: Author:      Peter Winter
#: Date:        16/12/2026
#: Version:     1.0
#:
#: Usage:       InstallApache.sh [options]
#:              InstallApache.sh [-h|--help]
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

PHP_VERSION="$(${HOME}/utilities/config/ExtractConfigValue.sh 'PHPVERSION')"
MOD_SECURITY="$(${HOME}/utilities/config/ExtractConfigValue.sh 'MODSECURITY')"
NO_REVERSE_PROXIES="$(${HOME}/utilities/config/ExtractConfigValue.sh 'NOREVERSEPROXIES')"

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

cloud_init="0"
if [ "$(${HOME}/utilities/config/ExtractBuildStyleValues.sh "APACHE" | ${GREP} ':cloud-init')" = "" ]
then
	${HOME}/installation/PurgeApache.sh
else
	cloud_init="1"
fi

count="0"
while ( [ ! -f /usr/sbin/apache2 ] || [ "${cloud_init}" = "1" ] ) && [ "${count}" -lt "5" ]
do
	if [ "${manager}" != "" ]
	then
		if [ "${BUILDOS}" = "ubuntu" ]
		then
			if [ "$(${HOSTNAME} | ${GREP} '\-auth-')" != "" ]
			then
				eval ${install_command} apache2-utils ${tail_options}
			fi
			if [ "$(${HOME}/utilities/config/CheckBuildStyle.sh 'APACHE:source')" = "1" ]
			then
				if [ ! -f /etc/apache2/BUILT_FROM_SOURCE ]
				then
					software_package_list="$(${HOME}/utilities/config/ExtractBuildStyleValues.sh "APACHE:software-packages" "stripped")"
					if [ "${software_package_list}" != "" ]
					then
						eval ${install_command} ${software_package_list} ${tail_options}
					fi
					${HOME}/installation/apache/BuildApacheFromSource.sh  "Ubuntu"
				fi
			elif [ "$(${HOME}/utilities/config/CheckBuildStyle.sh 'APACHE:repo')" = "1" ]
			then
				eval ${install_command} apache2 ${tail_options}
			fi
			if [ "$(${HOME}/utilities/config/CheckBuildStyle.sh 'APACHE:repo')" = "1" ] || [ "$(${HOME}/utilities/config/CheckBuildStyle.sh 'APACHE:cloud-init')" = "1" ]
			then
				if [ "$(${HOSTNAME} | ${GREP} 'auth-')" != "" ]
				then
					modules_list="mpm_event ssl headers proxy_fcgi"
				elif [ "$(${HOSTNAME} | ${GREP} '\-rp-')" != "" ]
				then
					modules_list="proxy proxy_http headers ssl proxy_balancer lbmethod_byrequests slotmem_shm authz_core rewrite remoteip"
				elif [ "$(${HOSTNAME} | ${GREP} '^ws-')" != "" ]
				then
					modules_list="$(${HOME}/utilities/config/ExtractBuildStyleValues.sh "APACHE:modules-list" "stripped")"
				fi
				if [ "${modules_list}" != "" ]
				then
					for module in ${modules_list}
					do
						if [ "$(${ECHO} ${module} | ${GREP} 'mpm_')" != "" ]
						then
							"${A2DISMOD}" mpm_prefork
						fi
						"${A2ENMOD}" ${module}
						"${A2ENCONF}" ${module}
					done
				fi
				"${TOUCH}" /etc/apache2/BUILT_FROM_REPO
			fi

			if [ "${MOD_SECURITY}" = "1" ]
			then
				if ( [ "${NO_REVERSE_PROXIES}" = "0" ] || ( [ "${NO_REVERSE_PROXIES}" != "0" ] && [ "$(${HOSTNAME} | ${GREP} '\-rp-')" != "" ] ) ) || [ "$("${HOSTNAME}" | "${GREP}" '\-auth-')" != "" ]
				then
					${install_command} libapache2-mod-security2 ${tail_options}
					${HOME}/installation/modsecurity/ConfigureModSecurityForApache.sh
				fi
			fi
		fi

		if [ "${BUILDOS}" = "debian" ]
		then
			if [ "$(${HOSTNAME} | ${GREP} '\-auth-')" != "" ]
			then
				eval ${install_command} apache2-utils ${tail_options}
			fi

			if [ "$(${HOME}/utilities/config/CheckBuildStyle.sh 'APACHE:source')" = "1" ]
			then
				if [ ! -f /etc/apache2/BUILT_FROM_SOURCE ]
				then
					${HOME}/installation/PurgeApache.sh
					software_package_list="$(${HOME}/utilities/config/ExtractBuildStyleValues.sh "APACHE:software-packages" "stripped")"
					if [ "${software_package_list}" != "" ]
					then
						eval ${install_command} ${software_package_list} ${tail_options}
					fi
					${HOME}/installation/apache/BuildApacheFromSource.sh  "Debian"
				fi
			elif [ "$(${HOME}/utilities/config/CheckBuildStyle.sh 'APACHE:repo')" = "1" ]
			then
				eval ${install_command} apache2 ${tail_options}
			fi
			if [ "$(${HOME}/utilities/config/CheckBuildStyle.sh 'APACHE:repo')" = "1" ] || [ "$(${HOME}/utilities/config/CheckBuildStyle.sh 'APACHE:cloud-init')" = "1" ]
			then
				if [ "$(${HOSTNAME} | ${GREP} 'auth-')" != "" ]
				then
					modules_list="mpm_event ssl headers proxy_fcgi"
				elif [ "$(${HOSTNAME} | ${GREP} '\-rp-')" != "" ]
				then
					modules_list="proxy proxy_http headers ssl proxy_balancer lbmethod_byrequests slotmem_shm authz_core rewrite remoteip"
				elif [ "$(${HOSTNAME} | ${GREP} '^ws-')" != "" ]
				then
					modules_list="$(${HOME}/utilities/config/ExtractBuildStyleValues.sh "APACHE:modules-list" "stripped")"
				fi
				if [ "${modules_list}" != "" ]
				then
					for module in ${modules_list}
					do
						if [ "$(${ECHO} ${module} | ${GREP} 'mpm_')" != "" ]
						then
							"${A2DISMOD}" mpm_prefork
						fi
						"${A2ENMOD}" ${module}
						"${A2ENCONF}" ${module}
					done
				fi
				"${TOUCH}" /etc/apache2/BUILT_FROM_REPO
			fi

			if [ "${MOD_SECURITY}" = "1" ]
			then
				if ( [ "${NO_REVERSE_PROXIES}" = "0" ] || ( [ "${NO_REVERSE_PROXIES}" != "0" ] && [ "$(${HOSTNAME} | ${GREP} '\-rp-')" != "" ] ) ) || [ "$("${HOSTNAME}" | "${GREP}" 'auth-')" != "" ]
				then
					${install_command} libapache2-mod-security2 ${tail_options}
					${HOME}/installation/modsecurity/ConfigureModSecurityForApache.sh
				fi
			fi
		fi
	fi
	count="$((count + 1))"
done

if ( [ ! -x /usr/sbin/apache2 ] && [ ! -x /usr/local/apache2/bin/httpd ] ) && [ "${count}" = "5" ]
then
	${HOME}/services/email/SendEmail.sh "INSTALLATION ERROR APACHE" "I believe that apache hasn't installed correctly, please investigate" "ERROR"
else
	"${TOUCH}" ${HOME}/runtime/installedsoftware/InstallApache.sh
fi
