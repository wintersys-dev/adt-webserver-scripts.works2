#!/bin/sh
#: Name:        InstallNGINX.sh
#: Purpose:     This script will install the nginx webserver
#: Author:      Peter Winter
#: Date:        16/12/2026
#: Version:     1.0
#:
#: Usage:       InstallNGINX.sh [options]
#:              InstallNGINX.sh [-h|--help]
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

MOD_SECURITY="$(${HOME}/utilities/config/ExtractConfigValue.sh 'MODSECURITY')"
NO_REVERSE_PROXIES="$(${HOME}/utilities/config/ExtractConfigValue.sh 'NOREVERSEPROXIES')"

manager=""
options=""
tail_options=""
if [ "$(${HOME}/utilities/config/ExtractBuildStyleValues.sh "PACKAGEMANAGER" | ${AWK} -F':' '{print $NF}')" = "apt" ]
then
	manager="${APT}"
	options="-o DPkg::Lock::Timeout=-1 -o Dpkg::Use-Pty=0 -qq -y"
	options1="-o DPkg::Lock::Timeout=-1 -o Dpkg::Use-Pty=0 -o Dpkg::Options::=--force-confold -qq -y"
elif [ "$(${HOME}/utilities/config/ExtractBuildStyleValues.sh "PACKAGEMANAGER" | ${AWK} -F':' '{print $NF}')" = "apt-get" ]
then
	manager="${APT_GET}"
	options="-o DPkg::Lock::Timeout=-1 -o Dpkg::Use-Pty=0 -qq -y"
	options1="-o DPkg::Lock::Timeout=-1 -o Dpkg::Use-Pty=0 -o Dpkg::Options::=--force-confold -qq -y"
elif [ "$(${HOME}/utilities/config/ExtractBuildStyleValues.sh "PACKAGEMANAGER" | ${AWK} -F':' '{print $NF}')" = "nala" ]
then
	manager="${HOME}/installation/nala_wrapper.sh"
	tail_options="-y"
elif [ "$(${HOME}/utilities/config/ExtractBuildStyleValues.sh "PACKAGEMANAGER" | ${AWK} -F':' '{print $NF}')" = "aptitude" ]
then
	manager="${HOME}/installation/aptitude_wrapper.sh"
	options="-y -o Dpkg::Options::='--force-confdef' -o Dpkg::Options::='--force-confold'"
fi

${HOME}/installation/PurgeApache.sh

cloud_init="0"
if [ "$(${HOME}/utilities/config/ExtractBuildStyleValues.sh "NGINX" | ${GREP} ':cloud-init')" != "" ]
then
	cloud_init="1"
fi

export DEBIAN_FRONTEND=noninteractive
update_command="${manager} ${options} update "
install_command="${manager} ${options} install "
install_command_confold="${manager} ${options1} install "

count="0"
while ( [ ! -f /usr/sbin/nginx ] || [ "${cloud_init}" = "1" ] ) && [ "${count}" -lt "5" ]
do
	if [ "${manager}" != "" ]
	then
		if [ "${BUILDOS}" = "ubuntu" ]
		then
			if [ "$(${HOSTNAME} | ${GREP} '\-auth-')" != "" ]
			then
				eval ${install_command} apache2-utils ${tail_options}
			fi

			if [ "$(${HOME}/utilities/config/CheckBuildStyle.sh 'NGINX:source')" = "1" ]
			then
				if [ ! -f /etc/nginx/BUILT_FROM_SOURCE ]
				then
					software_package_list="$(${HOME}/utilities/config/ExtractBuildStyleValues.sh "NGINX:software-packages" "stripped")"
					if [ "${software_package_list}" != "" ]
					then
						eval ${install_command} ${software_package_list} ${tail_options}
					fi
					if [ "${MOD_SECURITY}" = "1" ]
					then
						if ( [ "${NO_REVERSE_PROXIES}" = "0" ] || ( [ "${NO_REVERSE_PROXIES}" != "0" ] && [ "$(${HOSTNAME} | ${GREP} '\-rp-')" != "" ] ) ) || [ "$("${HOSTNAME}" | "${GREP}" 'auth-')" != "" ]
						then
							${install_command} g++ apt-utils autoconf automake build-essential libcurl4-openssl-dev libgeoip-dev liblmdb-dev libpcre2-dev libtool libxml2-dev libyajl-dev pkgconf zlib1g-dev ${tail_options}
							${HOME}/installation/modsecurity/ConfigureModSecurityForNginx.sh
						fi
					fi
					${HOME}/installation/nginx/BuildNginxFromSource.sh "Ubuntu"
				fi

				#Make sure nginx avaiable as a service and enable and start it
				if [ ! -f /lib/systemd/services/nginx.service ]
				then
					"${CP}" ${HOME}/installation/nginx/nginx.service /lib/systemd/services/nginx.service
					${HOME}/utilities/processing/RunServiceCommand.sh nginx restart
				fi
			elif [ "$(${HOME}/utilities/config/CheckBuildStyle.sh 'NGINX:repo:os')" = "1" ]
			then
				eval ${install_command} nginx ${tail_options}
			elif [ "$(${HOME}/utilities/config/CheckBuildStyle.sh 'NGINX:repo:official')" = "1" ]
			then
				eval ${install_command} curl gnupg2 ca-certificates lsb-release ubuntu-keyring ${tail_options}

				if [ ! -d ${HOME}/.gnupg ]
				then
					"${MKDIR}" -p ${HOME}/.gnupg
				fi
				"${CHMOD}" 700 ${HOME}/.gnupg

				"${CURL}" https://nginx.org/keys/nginx_signing.key | "${GPG}" --dearmor | "${TEE}" /usr/share/keyrings/nginx-archive-keyring.gpg >/dev/null

				if [ "$(${GPG} --dry-run --quiet --no-keyring --import --import-options import-show /usr/share/keyrings/nginx-archive-keyring.gpg | ${EGREP} "8540A6F18833A80E9C1653A42FD21310B49F6B46|573BFD6B3D8FBC641079A6ABABF5BD827BD9BF62|9E9BE90EACBCDE69FE9B204CBCDCD8A38D88A2B3" | ${WC} -l)" = "3" ]
				then
					echo "here3"
					if [ "$(${HOME}/utilities/config/CheckBuildStyle.sh 'NGINX:mainline')" = "1" ]
					then
						"${ECHO}" "deb [signed-by=/usr/share/keyrings/nginx-archive-keyring.gpg] https://nginx.org/packages/mainline/ubuntu $(lsb_release -cs) nginx" | "${TEE}" /etc/apt/sources.list.d/nginx.list
					else
						"${ECHO}" "deb [signed-by=/usr/share/keyrings/nginx-archive-keyring.gpg] https://nginx.org/packages/ubuntu $(lsb_release -cs) nginx" | "${TEE}" /etc/apt/sources.list.d/nginx.list
					fi
					"${ECHO}" -e "Package: *\nPin: origin nginx.org\nPin: release o=nginx\nPin-Priority: 900\n" | "${TEE}" /etc/apt/preferences.d/99nginx
					eval ${update_command}
					eval ${install_command_confold} nginx ${tail_options}
				fi
				${HOME}/utilities/processing/RunServiceCommand.sh "unmask" "nginx"
			fi
			if [ "$(${HOME}/utilities/config/CheckBuildStyle.sh 'NGINX:repo:official')" = "1" ] ||  [ "$(${HOME}/utilities/config/CheckBuildStyle.sh 'NGINX:repo:os')" = "1" ] || [ "$(${HOME}/utilities/config/ExtractBuildStyleValues.sh "NGINX" | "${AWK}" -F':' '{print $NF}')" = "cloud-init" ]
			then

				if [ "$(${HOSTNAME} | ${GREP} 'auth-')" != "" ]
				then
					modules_list=""
				elif [ "$(${HOSTNAME} | ${GREP} '\-rp-')" != "" ]
				then
					modules_list=""
				elif [ "$(${HOSTNAME} | ${GREP} '^ws-')" != "" ]
				then
					modules_list="$(${HOME}/utilities/config/ExtractBuildStyleValues.sh "NGINX:modules-list" "stripped")"
				fi

				if [ "${modules_list}" != "" ]
				then
					eval ${install_command} ${modules_list} ${tail_options}
				fi
				"${TOUCH}" /etc/nginx/BUILT_FROM_REPO
			fi

		fi

		if [ "${BUILDOS}" = "debian" ]
		then
			if [ "$(${HOSTNAME} | ${GREP} '\-auth-')" != "" ]
			then
				eval ${install_command} apache2-utils ${tail_options}
			fi

			if [ "$(${HOME}/utilities/config/CheckBuildStyle.sh 'NGINX:source')" = "1" ]
			then
				if [ ! -f /etc/nginx/BUILT_FROM_SOURCE ]
				then
					software_package_list="$(${HOME}/utilities/config/ExtractBuildStyleValues.sh "NGINX:software-packages" "stripped")"
					if [ "${software_package_list}" != "" ]
					then
						eval ${install_command} ${software_package_list} ${tail_options}
					fi

					if [ "${MOD_SECURITY}" = "1" ]
					then
						if ( [ "${NO_REVERSE_PROXIES}" = "0" ] || ( [ "${NO_REVERSE_PROXIES}" != "0" ] && [ "$(${HOSTNAME} | ${GREP} '\-rp-')" != "" ] ) ) || [ "$("${HOSTNAME}" | "${GREP}" 'auth-')" != "" ]
						then
							${install_command} g++ apt-utils autoconf automake build-essential libcurl4-openssl-dev libgeoip-dev liblmdb-dev libpcre2-dev libtool libxml2-dev libyajl-dev pkgconf zlib1g-dev ${tail_options}
							${HOME}/installation/modsecurity/ConfigureModSecurityForNginx.sh
						fi
					fi
					${HOME}/installation/nginx/BuildNginxFromSource.sh "Debian"
				fi
				#Make sure nginx avaiable as a service and enable and start it
				if [ ! -f /lib/systemd/services/nginx.service ]
				then
					"${CP}" ${HOME}/installation/nginx/nginx.service /lib/systemd/services/nginx.service
					${HOME}/utilities/processing/RunServiceCommand.sh nginx restart
				fi
			elif [ "$(${HOME}/utilities/config/CheckBuildStyle.sh 'NGINX:repo:os')" = "1" ]
			then
				eval ${install_command} nginx ${tail_options}
			elif [ "$(${HOME}/utilities/config/CheckBuildStyle.sh 'NGINX:repo:official')" = "1" ]
			then
				eval ${install_command} curl gnupg2 ca-certificates lsb-release debian-archive-keyring ${tail_options}
				"${MKDIR}" /root/.gnupg && "${CHMOD}" 700 /root/.gnupg
				"${MKDIR}" ${HOME}/.gnupg && "${CHMOD}" 700 ${HOME}/.gnupg

				if [ ! -d ${HOME}/.gnupg ]
				then
					"${MKDIR}" -p ${HOME}/.gnupg
				fi
				"${CHMOD}" 700 ${HOME}/.gnup

				"${CURL}" https://nginx.org/keys/nginx_signing.key | "${GPG}" --dearmor | "${TEE}" /usr/share/keyrings/nginx-archive-keyring.gpg >/dev/null
				if [ "$(${GPG} --dry-run --quiet --no-keyring --import --import-options import-show /usr/share/keyrings/nginx-archive-keyring.gpg | ${EGREP} "8540A6F18833A80E9C1653A42FD21310B49F6B46|573BFD6B3D8FBC641079A6ABABF5BD827BD9BF62|9E9BE90EACBCDE69FE9B204CBCDCD8A38D88A2B3" | ${WC} -l)" = "3" ]
				then
					if [ "$(${HOME}/utilities/config/CheckBuildStyle.sh 'NGINX:mainline')" = "1" ]
					then
						"${ECHO}" "deb [signed-by=/usr/share/keyrings/nginx-archive-keyring.gpg] https://nginx.org/packages/mainline/debian $(lsb_release -cs) nginx" | "${TEE}" /etc/apt/sources.list.d/nginx.list
					else
						"${ECHO}" "deb [signed-by=/usr/share/keyrings/nginx-archive-keyring.gpg] https://nginx.org/packages/debian $(lsb_release -cs) nginx" | "${TEE}" /etc/apt/sources.list.d/nginx.list
					fi
					"${ECHO}" -e "Package: *\nPin: origin nginx.org\nPin: release o=nginx\nPin-Priority: 900\n" | "${TEE}" /etc/apt/preferences.d/99nginx
					eval ${update_command}
					eval ${install_command_confold} nginx ${tail_options}
				fi
				if [ "$(${HOME}/utilities/config/CheckBuildStyle.sh 'NGINX:repo:official')" = "1" ] ||  [ "$(${HOME}/utilities/config/CheckBuildStyle.sh 'NGINX:repo:os')" = "1" ] || [ "$(${HOME}/utilities/config/ExtractBuildStyleValues.sh "NGINX" | "${AWK}" -F':' '{print $NF}')" = "cloud-init" ]
				then

					if [ "$(${HOSTNAME} | ${GREP} 'auth-')" != "" ]
					then
						modules_list=""
					elif [ "$(${HOSTNAME} | ${GREP} '\-rp-')" != "" ]
					then
						modules_list=""
					elif [ "$(${HOSTNAME} | ${GREP} '^ws-')" != "" ]
					then
						modules_list="$(${HOME}/utilities/config/ExtractBuildStyleValues.sh "NGINX:modules-list" "stripped")"
					fi

					if [ "${modules_list}" != "" ]
					then
						eval ${install_command} ${modules_list} ${tail_options}
					fi
					${HOME}/utilities/processing/RunServiceCommand.sh "unmask" "nginx"
					"${TOUCH}" /etc/nginx/BUILT_FROM_REPO
				fi
			fi
		fi
	fi
	count="$((count + 1))"
done

if [ ! -x /usr/sbin/nginx ] && [ "${count}" = "5" ]
then
	${HOME}/services/email/SendEmail.sh "INSTALLATION ERROR NGINX" "I believe that nginx hasn't installed correctly, please investigate" "ERROR"
else
	"${TOUCH}" ${HOME}/runtime/installedsoftware/InstallNGINX.sh
fi
