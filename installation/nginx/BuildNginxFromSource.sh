#!/bin/sh
#: Name:        BuildNginxFromSource.sh
#: Purpose:     This will install and compile nginx from source code. This has the advantage that its
#: Author:      Peter Winter
#: Date:        16/12/2026
#: Version:     1.0
#:
#: Usage:       BuildNginxFromSource.sh [options]
#:              BuildNginxFromSource.sh [-h|--help]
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

export HOME=$("${CAT}" /home/homedir.dat)
BUILDOS="$(${HOME}/utilities/config/ExtractConfigValue.sh 'BUILDOS')"
MOD_SECURITY="$(${HOME}/utilities/config/ExtractConfigValue.sh 'MODSECURITY')"
NO_REVERSE_PROXIES="$(${HOME}/utilities/config/ExtractConfigValue.sh 'NOREVERSEPROXIES')"

cwd=$("${PWD}")
cd /usr/local/src/

nginx_git_branch="$(${HOME}/utilities/config/ExtractBuildStyleValues.sh "NGINX:git-branch" "stripped")"
nginx_sourcecode_url="$(${HOME}/utilities/config/ExtractBuildStyleValues.sh "NGINX:sourcecode_url" "stripped")"

if [ "${nginx_git_branch}" != "" ]
then
	if [ "$(${HOME}/utilities/config/CheckBuildStyle.sh 'NGINX:fork:f5')" = "1" ]
	then
		${HOME}/services/git/CloneRepository.sh "github" "" "nginx" "nginx" "${nginx_git_branch}"
	elif [ "$(${HOME}/utilities/config/CheckBuildStyle.sh 'NGINX:fork:free')" = "1" ]
	then
		${HOME}/services/git/CloneRepository.sh "github" "" "freenginx" "nginx" "${nginx_git_branch}"
	fi
	cd nginx
elif [ "${nginx_sourcecode_url}" != "" ]
then
	if [ "$(${HOME}/utilities/config/CheckBuildStyle.sh 'NGINX:fork:f5')" = "1" ]
	then
		cd /usr/local/src
		"${WGET}" ${nginx_sourcecode_url}
		"${WGET}" ${nginx_sourcecode_url}.asc
		nginx_version="$(${ECHO} ${nginx_sourcecode_url} | ${SED} -e 's/.*\-//g' -e 's/\.tar.*//g')"
		"${WGET}" https://nginx.org/keys/pluknet.key
		"${GPG}" --import /usr/local/src/pluknet.key
		"${GPG}" --verify /usr/local/src/nginx-${nginx_version}.tar.gz.asc /usr/local/src/nginx-${nginx_version}.tar.gz

		if [ "$(${GPG} --verify /usr/local/src/nginx-${nginx_version}.tar.gz.asc /usr/local/src/nginx-${nginx_version}.tar.gz 2>&1 | ${GREP} 'Good signature from')" = "" ]
		then
			exit
		fi

		"${TAR}" zxvf nginx-${nginx_version}.tar.gz
		"${RM}" nginx-${nginx_version}.tar.gz
		cd nginx-${nginx_version}
	elif [ "$(${HOME}/utilities/config/CheckBuildStyle.sh 'NGINX:fork:free')" = "1" ]
	then
		cd /usr/local/src
		"${WGET}" ${nginx_sourcecode_url}
		"${WGET}" ${nginx_sourcecode_url}.asc
		nginx_version="$(${ECHO} ${nginx_sourcecode_url} | ${SED} -e 's/.*\-//g' -e 's/\.tar.*//g')"
		"${WGET}" https://freenginx.org/keys/mdounin.key
		"${GPG}" --import /usr/local/src/mdounin.key
		"${GPG}" --verify /usr/local/src/freenginx-${nginx_version}.tar.gz.asc /usr/local/src/freenginx-${nginx_version}.tar.gz

		if [ "$(${GPG} --verify /usr/local/src/freenginx-${nginx_version}.tar.gz.asc /usr/local/src/freenginx-${nginx_version}.tar.gz 2>&1 | ${GREP} 'Good signature from')" = "" ]
		then
			exit
		fi

		"${TAR}" zxvf freenginx-${nginx_version}.tar.gz
		"${RM}" freenginx-${nginx_version}.tar.gz
		cd freenginx-${nginx_version}
	fi
fi

if [ ! -f /etc/nginx/modules.conf ]
then
	"${TOUCH}" /etc/nginx/modules.conf
else
	"${CP}" /dev/null /etc/nginx/modules.conf
fi

mod_security_module=""
if ( [ "${MOD_SECURITY}" = "1" ] && [ "${NO_REVERSE_PROXIES}" = "0" ] && [ "$(${HOSTNAME} | ${GREP} '^ws-')" != "" ] ) || ( [ "${MOD_SECURITY}" = "1" ] && ( [ "${NO_REVERSE_PROXIES}" = "1" ] && [ "$("${HOSTNAME}" | "${GREP}" '\-rp-')" != "" ] ) || ( [ "${MOD_SECURITY}" = "1" ] && [ "$("${HOSTNAME}" | "${GREP}" '\-auth-')" != "" ] ) )
then
	mod_security_module="--add-module=/opt/ModSecurity-nginx"
fi

#Get the list of any custom modules that we want to compile with, if there are none, perform a default build
static_nginx_modules="$(${HOME}/utilities/config/ExtractBuildStyleValues.sh "NGINX:static-modules-list" "stripped" | ${SED} -e 's/:/ /g' -e 's/source//g' -e 's/static-modules-list//g' -e 's/^ //')"

if [ "${static_nginx_modules}" != "" ]
then
	with_static_modules=""
	for module in ${static_nginx_modules}
	do
		with_static_modules=${with_static_modules}" --with-${module}_module"
	done
	options=" --prefix=/var/www/html --sbin-path=${NGINX} --conf-path=/etc/nginx/nginx.conf --http-log-path=/var/log/nginx/access.log --error-log-path=/var/log/nginx/error.log --modules-path=/etc/nginx/modules  --pid-path=/etc/nginx/nginx.pid --lock-path=/etc/nginx/nginx.lock --user=www-data --group=www-data --http-log-path=/var/log/nginx/access.log ${with_static_modules}"
else
	options=" --prefix=/var/www/html --sbin-path=${NGINX} --conf-path=/etc/nginx/nginx.conf --http-log-path=/var/log/nginx/access.log --error-log-path=/var/log/nginx/error.log --modules-path=/etc/nginx/modules  --pid-path=/etc/nginx/nginx.pid --lock-path=/etc/nginx/nginx.lock --user=www-data --group=www-data --with-threads --with-file-aio --with-http_ssl_module --with-http_v2_module --with-http_realip_module --with-http_addition_module --with-http_sub_module --with-http_mp4_module --with-http_gzip_static_module --with-http_auth_request_module --with-http_secure_link_module --with-http_slice_module --with-http_stub_status_module --http-log-path=/var/log/nginx/access.log --with-stream --with-stream_ssl_module --with-stream_realip_module --with-compat --with-pcre-jit"
fi

if [ -f /usr/local/src/nginx/auto/configure ]
then
	./auto/configure ${options} ${mod_security_module}
else
	./configure ${options} ${mod_security_module}
fi

"${MAKE}" -j4
"${MAKE}" install

#Make nginx avaiable as a service and enable and start it
if [ -f ${HOME}/installation/nginx/nginx.service ]
then
	"${CP}" ${HOME}/installation/nginx/nginx.service /lib/systemd/system/nginx.service
	"${CHMOD}" 644 /lib/systemd/system/nginx.service
fi

ls -l /var/www/html > /tmp/ls

${HOME}/utilities/processing/RunServiceCommand.sh nginx enable
${HOME}/utilities/processing/RunServiceCommand.sh nginx start

cd ..
#Cleanup
"${RM}" -r nginx-${nginx_latest_version}

cd ${cwd}

"${TOUCH}" /etc/nginx/BUILT_FROM_SOURCE
"${TOUCH}" ${HOME}/runtime/installedsoftware/InstallNGINX.sh
